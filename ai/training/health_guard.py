"""The training health guard: finds stalls and failing training, and says whether to restart or roll back.

training_schedule.ps1 runs it on every regular check in training hours (by default every 15 minutes) and does the
stopping and starting; this script decides, keeps the record and puts an older checkpoint back. It judges only how the
training itself is doing, never wipes or damage, whose levels change with the game's content.

  check     Judges the run, keeps a copy of a healthy checkpoint and prints one line of JSON with the action:
            none, restart, rollback or stop (the limits on repeated actions are used up).
  rollback  With training stopped, puts the newest healthy copy back as the checkpoint to resume from. What it
            replaces is moved to guard/rollback_<time>, not deleted.
  record    Notes an action training_schedule.ps1 took.
  replay    Judges a finished metrics.jsonl as the guard would have, check by check, and lists every finding. Reading only.

  python health_guard.py check --run-dir <folder> --trainer <0|1> --workers <alive> --expected <started> [--started <time>] [--confirmed]
  python health_guard.py replay <metrics.jsonl> [--pause 08:00-14:00]

Settings are training.json's "guard" section. mode: "act" does what it decides, "watch" only records what it would have
done, "off" does nothing. What is wrong and what was done is in <run folder>/guard: state.json (the dashboard's
banner), guard.log, and good (the healthy copies). The guard never changes a reward, a training setting, HOLD or the
daily pause.
"""

from __future__ import annotations

import argparse
import json
import math
import shutil
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path
from statistics import median

import dashboard as D
import safe_files as S

HERE = Path(__file__).resolve().parent

DEFAULTS = {"mode": "watch", "stall_minutes": 15, "restarts_per_6h": 3, "rollbacks_per_day": 1, "confirm_seconds": 180,
            "min_free_gb": 20, "good_every_minutes": 60, "keep_good": 24}
## The newest updates that are judged together, so one odd reading never acts (about 7 minutes of run 2).
RECENT = 20
## Early in a run the critic has learned little and the policy hardly reacts, so those two are judged from here on, and
## the share of active units by its stricter limits.
SETTLED_UPDATES = 400
## The last part of metrics.jsonl that is read: about two days of updates.
TAIL_BYTES = 8 * 1024 * 1024

# Each limit with what healthy training reads (run 2, 2,050 updates from scratch; run 1 where it logged it).
## Share of a trunk layer's units that ever fire: the limits to roll back, to alert, and to keep a healthy copy. Once
## settled run 2 was never under 0.95; run 1's dead layer read 0.
ALIVE_LIMITS = (0.5, 0.65, 0.6)
## The same while a run is new: the share dips by itself (run 2 to 0.75, a small drill run to 0.59) and comes back.
ALIVE_LIMITS_EARLY = (0.2, 0.5, 0.5)
## How far the choices move with the observation, against its best of the last day. 0 means a blind policy.
REACTS_ROLLBACK, REACTS_GOOD = 0.1, 0.5
## The policy's change per update, in target_kl. Run 2's highest single update was 2.8, and 1.5 after update 400.
KL_ROLLBACK, KL_GOOD = 5.0, 2.5
## How far Godot's and PyTorch's log-probabilities differ for the same policy. Healthy runs read 0 to 0.000002.
REPLAY_GAP_ALERT = 0.001
## Run 2's critic explained 0.84 or more once settled.
EXPLAINED_ALERT = 0.3
REJECTED_ALERT = 5
## In a stall, this many rejected rollout files mean the network is the trouble, not the trainer.
UNUSABLE_SHARDS = 20
SLOW_SHARE = 0.5
## A stall is also at least this many times the run's usual time between updates, for slower computers.
STALL_GAPS = 10.0

LEVELS = {"alert": 0, "restart": 1, "rollback": 2, "stop": 3}


@dataclass
class Finding:
    kind: str
    action: str  # alert, restart or rollback
    text: str


@dataclass
class Facts:
    """What is known about the run at one moment. Times are seconds since 1970."""

    now: float
    trainer_alive: bool = True
    workers_alive: int = 0
    workers_expected: int = 0
    started: float = 0.0
    last_update: float = 0.0
    rows: list[dict] = field(default_factory=list)
    trainer: dict = field(default_factory=dict)
    trainer_error: str = ""
    free_gb: float | None = None
    target_kl: float = 0.0
    benchmarks: list[dict] = field(default_factory=list)


def guard_settings(settings: dict) -> dict:
    return {**DEFAULTS, **settings.get("guard", {})}


# Judging ---------------------------------------------------------------------------------------------------


def values(rows: list[dict], name: str) -> list[float]:
    return [float(r[name]) for r in rows if isinstance(r.get(name), (int, float))]


def alive_limits(row: dict) -> tuple[float, float, float]:
    return ALIVE_LIMITS if int(row.get("updates", 0)) >= SETTLED_UPDATES else ALIVE_LIMITS_EARLY


def middle(rows: list[dict], name: str) -> float | None:
    """The median over the rows, or None unless most of them have the value."""
    found = values(rows, name)
    return median(found) if len(found) > len(rows) / 2 else None


def best_reaction(rows: list[dict]) -> float | None:
    """The highest level the policy's reaction to its observations held for RECENT updates in the last day."""
    if not rows:
        return None
    day = values([r for r in rows if r["_t"] > rows[-1]["_t"] - 86400.0], "obs_sensitivity")
    blocks = [median(day[i:i + RECENT]) for i in range(0, len(day) - RECENT + 1, RECENT)]
    return max(blocks) if blocks else None


def learning(rows: list[dict], target_kl: float) -> list[Finding]:
    """Whether the newest updates show a network that is breaking. Empty until there are enough of them."""
    recent = rows[-RECENT:]
    if len(recent) < RECENT:
        return []
    found = []
    settled = int(recent[-1].get("updates", 0)) >= SETTLED_UPDATES
    alive = [(v, name) for v, name in ((middle(recent, "trunk_alive"), "last"), (middle(recent, "trunk_a_alive"), "first")) if v is not None]
    if alive:
        share, layer = min(alive)
        rollback, alert, _good = alive_limits(recent[-1])
        if share < alert:
            found.append(Finding("dead_units", "rollback" if share < rollback else "alert",
                                 f"Only {share:.0%} of the network's {layer} trunk layer is active (healthy: {alert:.0%} or more)."))
    reacts, best = middle(recent, "obs_sensitivity"), best_reaction(rows)
    if settled and reacts is not None and best is not None and reacts < REACTS_ROLLBACK * best:
        found.append(Finding("blind", "rollback", f"The mobs' choices react to what they see {reacts / best:.0%} as much as at their best in the last day."))
    kl = middle(recent, "approx_kl")
    if kl is not None and target_kl > 0.0 and kl > KL_ROLLBACK * target_kl:
        found.append(Finding("big_updates", "rollback", f"Updates change the policy {kl / target_kl:.1f} times as much as intended."))
    gap = values([r for r in recent if float(r.get("replay_gap") or 0.0) >= 0.0], "replay_gap")
    if len(gap) >= 3 and median(gap) > REPLAY_GAP_ALERT:
        found.append(Finding("replay_gap", "alert", f"The game and the trainer compute different choices for the same network (gap {median(gap):.4f})."))
    explained = middle(recent, "explained_variance")
    if settled and explained is not None and explained < EXPLAINED_ALERT:
        found.append(Finding("critic", "alert", f"The critic explains only {explained:.0%} of what mobs go on to earn (healthy: above {EXPLAINED_ALERT:.0%})."))
    return found


def healthy(rows: list[dict], target_kl: float) -> bool:
    """Whether a checkpoint made after these updates is fit to go back to: stricter than having no finding, so a copy
    made while the network was already sliding is not kept as a good one."""
    recent = rows[-RECENT:]
    if len(recent) < RECENT:
        return False
    alive = [v for v in (middle(recent, "trunk_alive"), middle(recent, "trunk_a_alive")) if v is not None]
    if alive and min(alive) < alive_limits(recent[-1])[2]:
        return False
    reacts, best = middle(recent, "obs_sensitivity"), best_reaction(rows)
    if int(recent[-1].get("updates", 0)) >= SETTLED_UPDATES and reacts is not None and best is not None and reacts < REACTS_GOOD * best:
        return False
    kl = middle(recent, "approx_kl")
    return kl is None or target_kl <= 0.0 or kl <= KL_GOOD * target_kl


def stall_seconds(rows: list[dict], cfg: dict) -> float:
    gaps = [r["_gap"] for r in rows[-200:] if r.get("_gap", 0.0) > 0.0]
    return max(float(cfg["stall_minutes"]) * 60.0, STALL_GAPS * median(gaps) if gaps else 0.0)


def liveness(facts: Facts, cfg: dict) -> list[Finding]:
    """Whether the processes are there and updates are being made."""
    if not facts.trainer_alive:
        if facts.trainer.get("state") == "broken":
            return [Finding("invalid_numbers", "rollback", "The trainer met invalid numbers in several updates in a row and gave up.")]
        return [Finding("trainer_dead", "restart", "The trainer has stopped by itself" + (f": {facts.trainer_error}" if facts.trainer_error else "."))]
    found = []
    quiet = facts.now - max(facts.last_update, facts.started)
    if quiet > stall_seconds(facts.rows, cfg):
        thrown = int(facts.trainer.get("rejected_shards", 0) or 0)
        if thrown >= UNUSABLE_SHARDS:
            # A network whose weights have blown up plays invalid numbers, so no rollout of it can be trained on.
            found.append(Finding("unusable_rollouts", "rollback", f"No update for {quiet / 60:.0f} minutes: the trainer had to throw away {thrown} rollout files."))
        else:
            found.append(Finding("stalled", "restart", f"No update for {quiet / 60:.0f} minutes, though the trainer is running."))
    missing = facts.workers_expected - facts.workers_alive
    if missing > 0:
        found.append(Finding("workers_dead", "restart" if missing * 4 > facts.workers_expected else "alert",
                             f"{missing} of {facts.workers_expected} workers have stopped by themselves."))
    return found


def pace(rows: list[dict]) -> list[Finding]:
    """Whether the last hour of training was far slower than the day before it."""
    if not rows:
        return []
    end = rows[-1]["_t"]
    hour = [r for r in rows if r["_t"] > end - 3600.0]
    before = [r for r in rows if end - 90000.0 < r["_t"] <= end - 3600.0]
    if len(hour) < RECENT or len(before) < 5 * RECENT or hour[0]["_t"] > end - 2400.0:
        return []
    now, usual = D.speed(hour), D.speed(before)
    if not now or not usual or now >= SLOW_SHARE * usual:
        return []
    return [Finding("slow", "alert", f"Training runs at {now / usual:.0%} of its usual speed ({now:,.0f} decisions per second).")]


def rejected(rows: list[dict]) -> list[Finding]:
    """Shards rejected in the last hour. The count starts again with each trainer."""
    recent = [r for r in rows if r["_t"] > rows[-1]["_t"] - 3600.0] if rows else []
    counts = [int(r.get("rejected_shards", 0)) for r in recent]
    total = sum(b - a if b >= a else b for a, b in zip(counts, counts[1:]))
    return [Finding("rejected", "alert", f"{total} damaged rollout files were thrown away in the last hour.")] if total >= REJECTED_ALERT else []


def falling_benchmark(entries: list[dict]) -> list[Finding]:
    """Whether the last two benchmarks are both clearly below the best before them. It only alerts: going back to an
    older network repeated the same slide in run 1, since the rewards behind it were still there."""
    edges = []
    for entry in entries:
        edge = ((entry.get("edge") or {}).get("contested") or {}).get("party_hp_lost")
        if edge and isinstance(edge.get("mean"), (int, float)) and isinstance(edge.get("error"), (int, float)):
            edges.append((float(edge["mean"]), float(edge["error"]), entry.get("version")))
    if len(edges) < 3:
        return []
    best = max(edges[:-2])
    if all(mean < best[0] - math.hypot(error, best[1]) for mean, error, _version in edges[-2:]):
        return [Finding("benchmark", "alert", f"The last two benchmarks are clearly below the best: {100 * edges[-2][0]:+.1f} and "
                        f"{100 * edges[-1][0]:+.1f} points against {100 * best[0]:+.1f} at policy {best[2]}.")]
    return []


def judge(facts: Facts, cfg: dict) -> list[Finding]:
    found = liveness(facts, cfg) + learning(facts.rows, facts.target_kl) + pace(facts.rows) + rejected(facts.rows) + falling_benchmark(facts.benchmarks)
    discarded = int(facts.trainer.get("discarded_updates", 0) or 0)
    if discarded > 0 and facts.trainer_alive:
        found.append(Finding("discarded", "alert", f"{discarded} update{'s' if discarded != 1 else ''} met invalid numbers and "
                             f"{'were' if discarded != 1 else 'was'} discarded since the trainer started."))
    if facts.free_gb is not None and facts.free_gb < float(cfg["min_free_gb"]):
        found.append(Finding("disk", "alert", f"Only {facts.free_gb:.0f} GB of disk space is left."))
    return found


def decide(found: list[Finding], actions: list[dict], now: float, cfg: dict) -> tuple[str, str]:
    """The action the findings call for and why, after the limits on repeated actions."""
    worst = max((f for f in found if f.action != "alert"), key=lambda f: LEVELS[f.action], default=None)
    if worst is None:
        return "none", ""
    done = [a for a in actions if a.get("done")]
    if worst.action == "restart" and sum(a["action"] == "restart" and now - a["t"] < 6 * 3600.0 for a in done) >= int(cfg["restarts_per_6h"]):
        return "stop", f"{worst.text} It was already restarted {cfg['restarts_per_6h']} times in the last 6 hours."
    if worst.action == "rollback" and sum(a["action"] == "rollback" and now - a["t"] < 86400.0 for a in done) >= int(cfg["rollbacks_per_day"]):
        return "stop", f"{worst.text} It was already rolled back in the last 24 hours."
    return worst.action, worst.text


# The run folder --------------------------------------------------------------------------------------------


def read_rows(path: Path) -> list[dict]:
    """The newest updates, without those lost to a resume from an older checkpoint."""
    metrics = D.Metrics(path)
    if path.exists():
        metrics.offset = max(0, path.stat().st_size - TAIL_BYTES)
    return metrics.refresh()[0]


def last_error(run_dir: Path) -> str:
    """The last line the newest trainer wrote to its error log, where Python puts the reason it died."""
    logs = sorted((run_dir / "logs").glob("trainer-*.err"), key=lambda p: p.stat().st_mtime)
    if not logs:
        return ""
    lines = [line.strip() for line in logs[-1].read_text(encoding="utf-8", errors="replace").splitlines() if line.strip()]
    return lines[-1][:200] if lines else ""


def gather(run_dir: Path, settings: dict, trainer_alive: bool, workers_alive: int, workers_expected: int, started: float, now: float) -> Facts:
    path = run_dir / "logs" / "metrics.jsonl"
    return Facts(now=now, trainer_alive=trainer_alive, workers_alive=workers_alive, workers_expected=workers_expected, started=started,
                 # The file's own time, not the clock time in its last line, which repeats an hour in autumn.
                 last_update=path.stat().st_mtime if path.exists() else 0.0, rows=read_rows(path),
                 trainer=S.read_json(run_dir / "trainer.json") or {}, trainer_error="" if trainer_alive else last_error(run_dir),
                 free_gb=shutil.disk_usage(run_dir).free / 1e9, target_kl=float(settings["trainer"].get("target_kl", 0.0)),
                 benchmarks=D.benchmarks(run_dir, "benchmark_connected", keep=100))


class Record:
    """guard/state.json and guard/guard.log."""

    def __init__(self, run_dir: Path) -> None:
        self.folder = run_dir / "guard"
        self.good = self.folder / "good"
        self.folder.mkdir(parents=True, exist_ok=True)
        state = S.read_json(self.folder / "state.json") or {}
        self.findings: list[dict] = state.get("findings", [])
        self.actions: list[dict] = state.get("actions", [])
        self.good_at = float(state.get("good_at", 0.0))
        self.mode = str(state.get("mode", ""))

    def log(self, text: str) -> None:
        S.append_line(self.folder / "guard.log", time.strftime("%Y-%m-%d %H:%M:%S ") + text)

    def note(self, found: list[Finding], now: float) -> None:
        """Takes the new findings, logging only what is new, has become worse or has passed."""
        known = {f["kind"]: f for f in self.findings}
        for f in found:
            if f.kind not in known or known[f.kind]["action"] != f.action:
                self.log(f"{'PROBLEM' if f.action != 'alert' else 'ALERT'} {f.kind}: {f.text}")
        for kind in known.keys() - {f.kind for f in found}:
            self.log(f"Passed: {kind}.")
        self.findings = [{"kind": f.kind, "action": f.action, "text": f.text, "since": known.get(f.kind, {}).get("since", now)} for f in found]

    def act(self, action: str, why: str, now: float, done: bool) -> None:
        self.log(f"{'DONE' if done else 'WOULD'} {action}: {why}")
        self.actions = (self.actions + [{"t": now, "action": action, "why": why, "done": done}])[-50:]

    def save(self, now: float) -> None:
        S.atomic_write_json(self.folder / "state.json", {"t": now, "time": time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(now)), "mode": self.mode,
                                                         "findings": self.findings, "actions": self.actions, "good_at": self.good_at})


# Checkpoints -----------------------------------------------------------------------------------------------


def usable(path: Path, schema_hash: str) -> bool:
    """Whether a checkpoint passes its checksum, fits this schema and holds no invalid numbers."""
    import io

    import torch
    data = S.verified_bytes(path)
    if data is None:
        return False
    try:
        state = torch.load(io.BytesIO(data), map_location="cpu", weights_only=True)
        return state.get("schema_hash") == schema_hash and all(bool(torch.isfinite(t).all()) for part in ("policy", "critic") for t in state[part].values())
    except Exception:  # noqa: BLE001 - a checkpoint that does not load is not usable
        return False


def checkpoints(folder: Path) -> list[Path]:
    """Newest first."""
    return sorted((p for p in folder.glob("ckpt_*.pt") if S.checkpoint_version(p) >= 0), key=S.checkpoint_version, reverse=True)


def copy_checkpoint(source: Path, folder: Path) -> Path:
    """Copies a checkpoint, then its checksum, so a copy cut short never passes."""
    target = folder / source.name
    S.atomic_write_bytes(target, source.read_bytes())
    S.atomic_write_bytes(target.with_name(target.name + ".sha256"), source.with_name(source.name + ".sha256").read_bytes())
    return target


def up_to(rows: list[dict], version: int) -> list[dict]:
    return [r for r in rows if int(r.get("version", 0)) <= version]


def keep_good(run_dir: Path, record: Record, facts: Facts, schema_hash: str, cfg: dict) -> Path | None:
    """Copies the newest checkpoint to guard/good when an hour has passed and the updates before it were healthy."""
    if facts.now - record.good_at < float(cfg["good_every_minutes"]) * 60.0:
        return None
    for path in checkpoints(run_dir / "checkpoints")[:1]:
        version = S.checkpoint_version(path)
        if (record.good / path.name).exists() or not healthy(up_to(facts.rows, version), facts.target_kl) or not usable(path, schema_hash):
            return None
        kept = copy_checkpoint(path, record.good)
        record.good_at = facts.now
        for old in checkpoints(record.good)[int(cfg["keep_good"]):]:
            old.unlink(missing_ok=True)
            old.with_name(old.name + ".sha256").unlink(missing_ok=True)
        return kept
    return None


def choose_good(run_dir: Path, record: Record, rows: list[dict], schema_hash: str, target_kl: float) -> Path | None:
    """The newest healthy copy, else the newest milestone the updates before it do not speak against."""
    for path in checkpoints(record.good):
        if usable(path, schema_hash):
            return path
    for path in checkpoints(run_dir / "checkpoints" / "milestones"):
        before = up_to(rows, S.checkpoint_version(path))
        if (len(before) < RECENT or healthy(before, target_kl)) and usable(path, schema_hash):
            return path
    return None


def roll_back(run_dir: Path, record: Record, rows: list[dict], schema_hash: str, target_kl: float, stamp: str) -> tuple[Path, Path] | None:
    """Makes the chosen healthy checkpoint the one to resume from and moves the newer ones aside. Returns it and the
    folder holding what it replaced, or None when there is nothing to go back to (then nothing changed).

    The trainer sees that the published policy is newer than the checkpoint, so it ignores rollouts the replaced
    policies played (train.py accept_from)."""
    chosen = choose_good(run_dir, record, rows, schema_hash, target_kl)
    if chosen is None:
        return None
    folder = run_dir / "checkpoints"
    evidence = record.folder / f"rollback_{stamp}"
    evidence.mkdir(parents=True, exist_ok=True)
    version = S.checkpoint_version(chosen)
    copy_checkpoint(chosen, folder)
    # latest.json first: from here on a resume takes the healthy checkpoint even if the power fails before the rest.
    data = (folder / chosen.name).read_bytes()
    S.atomic_write_json(folder / "latest.json", {"file": chosen.name, "version": version, "sha256": S.sha256_hex(data)})
    for path in checkpoints(folder):
        if S.checkpoint_version(path) > version:
            for part in (path, path.with_name(path.name + ".sha256")):
                if part.exists():
                    S.replace(part, evidence / part.name)
    metrics = run_dir / "logs" / "metrics.jsonl"
    if metrics.exists():
        (evidence / "metrics_tail.jsonl").write_bytes(b"\n".join(metrics.read_bytes()[-TAIL_BYTES:].splitlines()[-500:]) + b"\n")
    for log in sorted((run_dir / "logs").glob("trainer-*.*"), key=lambda p: p.stat().st_mtime)[-2:]:
        shutil.copy2(log, evidence / log.name)
    if (run_dir / "trainer.json").exists():
        shutil.copy2(run_dir / "trainer.json", evidence / "trainer.json")
    return chosen, evidence


# Commands --------------------------------------------------------------------------------------------------


def schema_hash() -> str:
    from mob_schema import MobSchema
    return MobSchema().hash_hex


def check(run_dir: Path, settings: dict, trainer_alive: bool, workers_alive: int, workers_expected: int, started: float, now: float,
          confirmed: bool = False) -> dict:
    """One check: the findings recorded, a healthy checkpoint kept, and the action for training_schedule.ps1, which
    waits a few minutes and checks again (confirmed) before acting. In watch mode a confirmed action is only noted."""
    cfg = guard_settings(settings)
    record = Record(run_dir)
    record.mode = str(cfg["mode"])
    facts = gather(run_dir, settings, trainer_alive, workers_alive, workers_expected, started, now)
    # Until the first update after a rollback, the newest updates on record are the ones it undid.
    if facts.rows and any(a["done"] and a["action"] == "rollback" and a["t"] > facts.last_update for a in record.actions):
        facts.rows = []
    found = judge(facts, cfg)
    record.note(found, now)
    action, why = decide(found, record.actions, now, cfg)
    if cfg["mode"] != "act" and action != "none":
        since = min(f["since"] for f in record.findings if f["action"] != "alert")
        noted = any(not a["done"] and a["action"] == action and a["t"] >= since for a in record.actions)
        if confirmed and not noted:
            record.act(action, why, now, done=False)
        if confirmed or noted:
            action = "none"
    if not any(f.action != "alert" for f in found):
        kept = keep_good(run_dir, record, facts, schema_hash(), cfg)
        if kept is not None:
            record.log(f"Kept a healthy copy of {kept.name}.")
    record.save(now)
    return {"action": action, "why": why, "findings": [f.kind for f in found], "mode": cfg["mode"], "confirm_seconds": cfg["confirm_seconds"]}


def replay(path: Path, settings: dict, pause: str) -> int:
    """Walks a finished metrics.jsonl in 15-minute steps and prints what the guard would have found, taking no account of
    processes or disk. Hours inside --pause and the gaps of computers that were off are only told apart by --pause."""
    cfg = guard_settings(settings)
    target = float(settings["trainer"].get("target_kl", 0.0))
    metrics = D.Metrics(path)
    metrics.refresh()
    rows = metrics.rows
    if not rows:
        print("No updates.")
        return 1
    start, end = ([int(c[:2]) * 60 + int(c[3:]) for c in pause.split("-")] if pause else (0, 0))

    def paused(t: float) -> bool:
        clock = time.localtime(t)
        return start <= clock.tm_hour * 60 + clock.tm_min < end

    active: set[tuple[str, str]] = set()
    checks = good = 0
    seen = 0
    resumed = rows[0]["_t"]
    was_paused = False
    now = rows[0]["_t"]
    while now <= rows[-1]["_t"]:
        while seen < len(rows) and rows[seen]["_t"] <= now:
            seen += 1
        if paused(now):
            was_paused = True
        else:
            if was_paused:
                resumed, was_paused = now, False
            window = rows[max(0, seen - 6000):seen]
            facts = Facts(now=now, last_update=window[-1]["_t"], started=resumed, rows=window, target_kl=target)
            found = judge(facts, cfg)
            checks += 1
            good += healthy(window, target)
            current = {(f.kind, f.action) for f in found}
            for f in found:
                if (f.kind, f.action) not in active:
                    print(f"{time.strftime('%Y-%m-%d %H:%M', time.localtime(now))} policy {window[-1].get('version')}: {f.action} {f.kind}: {f.text}")
            active = current
        now += 900.0
    print(f"{checks} checks over {len(rows)} updates; {good} would have passed as healthy enough to keep a copy.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("check", "rollback", "record"):
        sub = commands.add_parser(name)
        sub.add_argument("--run-dir", type=Path, required=True)
        if name == "check":
            sub.add_argument("--trainer", type=int, required=True)
            sub.add_argument("--workers", type=int, required=True)
            sub.add_argument("--expected", type=int, required=True)
            sub.add_argument("--confirmed", action="store_true", help="the second look, after which the action is taken")
            sub.add_argument("--started", type=float, default=0.0, help="when these processes started, in seconds since 1970")
        if name == "record":
            sub.add_argument("--action", required=True, choices=("restart", "stop"))
            sub.add_argument("--why", default="")
        if name == "rollback":
            sub.add_argument("--why", default="")
    sub = commands.add_parser("replay")
    sub.add_argument("metrics", type=Path)
    sub.add_argument("--pause", default="")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    settings = S.load_training_settings(HERE)
    now = time.time()
    if args.command == "replay":
        return replay(args.metrics, settings, args.pause)
    if args.command == "check":
        print(json.dumps(check(args.run_dir, settings, bool(args.trainer), args.workers, args.expected, args.started, now, args.confirmed)))
        return 0
    record = Record(args.run_dir)
    if args.command == "record":
        record.act(args.action, args.why, now, done=True)
        record.save(now)
        return 0
    from train import pid_alive
    holder = S.read_json(args.run_dir / "trainer.lock") or {}
    if pid_alive(int(holder.get("pid", 0))):
        print("The trainer is still running.")
        return 1
    done = roll_back(args.run_dir, record, read_rows(args.run_dir / "logs" / "metrics.jsonl"), schema_hash(),
                     float(settings["trainer"].get("target_kl", 0.0)), time.strftime("%Y%m%d-%H%M%S"))
    if done is None:
        record.log("There is no healthy checkpoint to roll back to.")
        print("There is no healthy checkpoint to roll back to.")
        return 2
    chosen, evidence = done
    record.act("rollback", f"{args.why} Went back to policy {S.checkpoint_version(chosen)}; what it replaced is in guard\\{evidence.name}.".strip(), now, done=True)
    record.save(now)
    print(f"Rolled back to {chosen.name}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
