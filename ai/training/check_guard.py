"""Checks the training health guard (health_guard.py) and the dashboard's banner on made-up runs in a temporary folder:
what it finds, what it leaves alone, its limits, its healthy copies and its rollback through a real trainer."""

from __future__ import annotations

import json
import os
import sys
import tempfile
import time
from pathlib import Path

import torch

import dashboard as D
import health_guard as G
import safe_files as S
import train as T
from mob_schema import MobSchema

failures: list[str] = []
TARGET = 0.003
CFG = {**G.DEFAULTS, "mode": "act"}


def check(condition: bool, label: str) -> None:
    print(("PASS " if condition else "FAIL ") + label)
    if not condition:
        failures.append(label)


def rows(count: int, end: float, first: int = 1, **changed) -> list[dict]:
    """Healthy updates 21 s apart ending at `end`, like run 2's, as the dashboard reads them."""
    made = []
    for i in range(count):
        row = {"version": first + i, "updates": first + i, "samples": (first + i) * 528000, "rows": 528000, "_t": end - 21.0 * (count - 1 - i), "_gap": 21.0,
               "_new": 528000, "trunk_alive": 0.99, "trunk_a_alive": 1.0, "obs_sensitivity": 3.2, "approx_kl": 0.0031, "replay_gap": 0.0,
               "explained_variance": 0.87, "rejected_shards": 0, "episodes": 500, "outcomes": {}}
        made.append(row)
    for name, value in changed.items():
        for row in made[-G.RECENT:]:
            row[name] = value
    return made


def facts(now: float, history: list[dict], **changed) -> G.Facts:
    base = dict(now=now, trainer_alive=True, workers_alive=20, workers_expected=20, started=now - 36000.0, last_update=history[-1]["_t"] if history else 0.0,
                rows=history, trainer={"state": "training"}, free_gb=300.0, target_kl=TARGET)
    return G.Facts(**{**base, **changed})


def kinds(found: list[G.Finding]) -> dict[str, str]:
    return {f.kind: f.action for f in found}


def test_findings() -> None:
    now = 1_800_000_000.0
    well = rows(1000, now)
    check(G.judge(facts(now, well), CFG) == [], "a healthy run has no findings")
    check(G.judge(facts(now, [], started=now - 600.0), CFG) == [], "a run that has just started has no findings")
    check(kinds(G.judge(facts(now, rows(1000, now - 1000.0)), CFG)) == {"stalled": "restart"}, "no update for over 15 minutes is a stall")
    check(kinds(G.judge(facts(now, rows(1000, now - 1000.0), trainer={"state": "waiting", "rejected_shards": 60}), CFG)) == {"unusable_rollouts": "rollback"},
          "a stall in which every rollout is thrown away is rolled back")
    check(G.judge(facts(now, rows(1000, now - 1000.0), started=now - 300.0), CFG) == [], "a run started 5 minutes ago after a pause is not stalled")
    slow = rows(300, now - 1000.0)
    for row in slow:
        row["_gap"] = 240.0
    check(G.judge(facts(now, slow), CFG) == [], "on a computer that needs 4 minutes per update, 17 quiet minutes are no stall")
    dead = facts(now, well, trainer_alive=False, trainer_error="OutOfMemoryError: CUDA out of memory")
    found = G.judge(dead, CFG)
    check(kinds(found) == {"trainer_dead": "restart"} and "out of memory" in found[0].text, "a dead trainer is restarted, with its last error as the reason")
    check(kinds(G.judge(facts(now, well, trainer_alive=False, trainer={"state": "broken", "discarded_updates": 3}), CFG)) == {"invalid_numbers": "rollback"},
          "a trainer that gave up on invalid numbers is rolled back")
    check(kinds(G.judge(facts(now, well, workers_alive=16), CFG)) == {"workers_dead": "alert"}, "4 of 20 workers gone is an alert")
    check(kinds(G.judge(facts(now, well, workers_alive=14), CFG)) == {"workers_dead": "restart"}, "6 of 20 workers gone is a restart")
    check(kinds(G.judge(facts(now, well, trainer={"state": "training", "discarded_updates": 1}), CFG)) == {"discarded": "alert"}, "one discarded update is an alert")
    check(kinds(G.judge(facts(now, well, free_gb=8.0), CFG)) == {"disk": "alert"}, "low disk space is an alert")
    expected = [({"trunk_alive": 0.4}, {"dead_units": "rollback"}, "a trunk layer under half active"),
                ({"trunk_a_alive": 0.0}, {"dead_units": "rollback"}, "a dead first trunk layer"),
                ({"trunk_alive": 0.6}, {"dead_units": "alert"}, "a trunk layer at 60%"),
                ({"trunk_alive": 0.75}, {}, "run 2's lowest, 75%"),
                ({"obs_sensitivity": 0.2}, {"blind": "rollback"}, "a policy that stops reacting to what mobs see"),
                ({"obs_sensitivity": 1.5}, {}, "a reaction at half its best"),
                ({"approx_kl": 0.02}, {"big_updates": "rollback"}, "updates 7 times too large"),
                ({"approx_kl": 0.0084}, {}, "updates at run 2's highest"),
                ({"replay_gap": 0.01}, {"replay_gap": "alert"}, "the game and the trainer disagreeing"),
                ({"replay_gap": -1}, {}, "a replay gap that was not measured"),
                ({"explained_variance": 0.1}, {"critic": "alert"}, "a critic that explains 10%")]
    for changed, wanted, label in expected:
        found = kinds(G.judge(facts(now, rows(1000, now, **changed)), CFG))
        check(found == wanted, f"{label}: {wanted or 'no finding'}" + ("" if found == wanted else f" (got {found})"))
    odd = rows(1000, now)
    for row in odd[-5:]:
        row.update(trunk_alive=0.0, approx_kl=1.2, obs_sensitivity=0.0)
    check(G.judge(facts(now, odd), CFG) == [], "a few odd readings do not act")
    early = rows(60, now, obs_sensitivity=0.02, explained_variance=0.0, trunk_alive=0.59)
    check(G.judge(facts(now, early), CFG) == [] and G.healthy(early, TARGET), "a new run's low reaction and critic, and its dip in active units, are normal")
    check(kinds(G.judge(facts(now, rows(60, now, trunk_alive=0.4)), CFG)) == {"dead_units": "alert"}, "a new run at 40% active units is an alert")
    check(kinds(G.judge(facts(now, rows(60, now, trunk_alive=0.1)), CFG)) == {"dead_units": "rollback"}, "a new run whose network has died is rolled back")
    check(not G.healthy(rows(1000, now, trunk_alive=0.55), TARGET) and G.healthy(rows(1000, now, trunk_alive=0.7), TARGET), "a settled run keeps no copy at 55% active units")
    throttled = rows(3000, now - 4000.0) + rows(95, now, first=3001)
    for row in throttled[3000:]:
        row["_gap"] = 42.0
    check("slow" not in kinds(G.judge(facts(now, throttled), CFG)), "half the usual speed is not yet slow")
    hour = 3600.0
    slowed = rows(3000, now - hour)
    for i in range(70):
        slowed.append({**slowed[-1], "version": 3001 + i, "updates": 3001 + i, "_t": now - hour + 51.0 * (i + 1), "_gap": 51.0})
    check(kinds(G.judge(facts(now, slowed), CFG)) == {"slow": "alert"}, "an hour at 41% of the usual speed is an alert")
    bad = rows(1000, now)
    for i, row in enumerate(bad[-100:]):
        row["rejected_shards"] = i // 10
    check(kinds(G.judge(facts(now, bad), CFG)) == {"rejected": "alert"}, "several damaged rollout files in an hour are an alert")


def test_benchmarks() -> None:
    def entries(*means: float) -> list[dict]:
        return [{"version": i, "edge": {"contested": {"party_hp_lost": {"mean": m / 100, "error": 0.034}}}} for i, m in enumerate(means)]

    check(G.falling_benchmark(entries(18.6, 16.3, 17.7, 19.8, 20.2, 19.4, 19.9)) == [], "run 2's real connected benchmarks are not falling")
    check(kinds(G.falling_benchmark(entries(18.6, 20.2, 12.0, 11.0))) == {"benchmark": "alert"}, "two benchmarks clearly below the best are an alert")
    check(G.falling_benchmark(entries(18.6, 20.2, 19.0, 11.0)) == [], "one low benchmark is not")
    check(G.falling_benchmark([]) == [] and G.falling_benchmark([{"edge": {}}] * 5) == [], "missing benchmarks are no finding")


def test_limits() -> None:
    now = 1_800_000_000.0
    stalled = [G.Finding("stalled", "restart", "Stalled.")]
    broken = stalled + [G.Finding("big_updates", "rollback", "Broken."), G.Finding("disk", "alert", "Disk.")]
    past = lambda action, hours, done=True: {"t": now - hours * 3600.0, "action": action, "done": done}  # noqa: E731
    check(G.decide([G.Finding("disk", "alert", "Disk.")], [], now, CFG)[0] == "none", "an alert alone takes no action")
    check(G.decide(stalled, [], now, CFG)[0] == "restart" and G.decide(broken, [], now, CFG) == ("rollback", "Broken."), "the worst finding decides")
    check(G.decide(stalled, [past("restart", h) for h in (1, 2, 5)], now, CFG)[0] == "stop", "a fourth restart in 6 hours stops training instead")
    check(G.decide(stalled, [past("restart", h) for h in (1, 2, 7)], now, CFG)[0] == "restart", "older restarts do not count")
    check(G.decide(broken, [past("rollback", 20)], now, CFG)[0] == "stop", "a second rollback in a day stops training instead")
    check(G.decide(broken, [past("rollback", 25), past("rollback", 1, done=False)], now, CFG)[0] == "rollback", "actions only noted in watch mode do not count")


def write_metrics(run: Path, history: list[dict]) -> None:
    lines = [json.dumps({k: v for k, v in row.items() if not k.startswith("_")} | {"time": time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(row["_t"]))})
             for row in history]
    path = run / "logs" / "metrics.jsonl"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    os.utime(path, (history[-1]["_t"], history[-1]["_t"]))


def test_run(schema: MobSchema, folder: Path) -> None:
    """A whole run folder: watch mode, healthy copies, then a rollback that a real trainer resumes from."""
    settings = T.load_settings()
    overrides = {"device": "cpu", "benchmark_milestones": False}
    run = folder / "run"
    trainer = T.Trainer(run, settings, overrides, log=lambda text: None)
    now = time.time()
    trainer.version, trainer.updates = 500, 500
    with torch.no_grad():
        trainer.policy.heads.bias[0] = 0.25
    trainer.checkpoint()
    write_metrics(run, rows(500, now))
    act = {**settings, "guard": {**settings["guard"], "mode": "act"}}
    watch = {**settings, "guard": {**settings["guard"], "mode": "watch"}}
    look = lambda how, at, alive=True, confirmed=False: G.check(run, how, alive, 20, 20, now - 9000.0, at, confirmed)  # noqa: E731
    answer = look(watch, now)
    good = sorted(p.name for p in (run / "guard" / "good").glob("ckpt_*.pt"))
    check(answer["action"] == "none" and answer["findings"] == [] and good == ["ckpt_0000500.pt"], "a healthy run's checkpoint is copied aside")
    trainer.version, trainer.updates = 501, 501
    trainer.checkpoint()
    look(watch, now + 600.0)
    check(len(list((run / "guard" / "good").glob("ckpt_*.pt"))) == 1, "the next copy waits an hour")

    # The network goes bad: 30 updates with a dead trunk, and checkpoints of it.
    later = now + 4000.0
    history = rows(500, now) + rows(30, later, first=501)
    for row in history[-30:]:
        row["trunk_alive"] = 0.1
    write_metrics(run, history)
    for version in (520, 530):
        trainer.version, trainer.updates = version, version
        with torch.no_grad():
            trainer.policy.heads.bias[0] = -9.0
        trainer.checkpoint()
    first = look(watch, later)
    second = look(watch, later + 180.0, confirmed=True)
    third = look(watch, later + 900.0)
    record = G.Record(run)
    check(first["action"] == "rollback" and second["action"] == "none" and third["action"] == "none", "in watch mode the action is asked for once and never given")
    check([(a["action"], a["done"]) for a in record.actions] == [("rollback", False)], "what it would have done is noted once")
    check(len(list((run / "guard" / "good").glob("ckpt_*.pt"))) == 1, "no copy is made while something is wrong")
    check(look(act, later + 1000.0)["action"] == "rollback" and look(act, later + 1200.0, confirmed=True)["action"] == "rollback", "in act mode the rollback is given")

    published = trainer.version
    S.atomic_write_json(run / "policy" / "manifest.json", {**S.read_json(run / "policy" / "manifest.json"), "version": published})
    record = G.Record(run)
    chosen, evidence = G.roll_back(run, record, G.read_rows(run / "logs" / "metrics.jsonl"), schema.hash_hex, TARGET, "test")
    left = sorted(p.name for p in (run / "checkpoints").glob("ckpt_*.pt"))
    moved = sorted(p.name for p in evidence.glob("ckpt_*.pt"))
    check(chosen.name == "ckpt_0000500.pt" and left == ["ckpt_0000500.pt"] and moved == ["ckpt_0000501.pt", "ckpt_0000520.pt", "ckpt_0000530.pt"],
          "a rollback puts the healthy copy back and moves the newer checkpoints aside")
    check((evidence / "metrics_tail.jsonl").exists(), "it keeps the updates that led to it")
    rolled_at = time.time() + 5000.0
    record.act("rollback", "Test.", rolled_at, done=True)
    record.save(rolled_at)
    check(look(act, rolled_at + 60.0)["findings"] == ["stalled"],
          "the updates a rollback undid are not judged again before the next one (only the stall of this made-up run is)")
    resumed = T.Trainer(run, settings, overrides, log=lambda text: None)
    check(float(resumed.policy.heads.bias[0].detach()) == 0.25 and resumed.version == published + 1 == resumed.accept_from,
          "the trainer resumes the healthy network as a newer policy and ignores the bad one's rollouts")

    # Nothing to go back to: damaged copies and no milestone.
    for path in (run / "guard" / "good").glob("ckpt_*.pt"):
        path.write_bytes(path.read_bytes()[:500])
    before = sorted(p.name for p in (run / "checkpoints").glob("*"))
    check(G.roll_back(run, record, [], schema.hash_hex, TARGET, "none") is None and before == sorted(p.name for p in (run / "checkpoints").glob("*"))
          and not (run / "guard" / "rollback_none").exists(), "with no healthy checkpoint nothing is touched")
    S.save_checkpoint(run / "checkpoints" / "milestones", {**resumed.state(), "version": 400}, 400, 0)
    with torch.no_grad():
        resumed.policy.heads.bias[0] = float("nan")
    S.save_checkpoint(run / "checkpoints" / "milestones", {**resumed.state(), "version": 450}, 450, 0)
    picked = G.choose_good(run, record, [], schema.hash_hex, TARGET)
    check(picked is not None and picked.name == "ckpt_0000400.pt", "a milestone stands in for lost copies, but never one holding a NaN")


def test_banner() -> None:
    now = 1_800_000_000.0
    state = {"t": now - 300.0, "mode": "act", "findings": [], "actions": []}
    check(D.guard_banner(None, True, now - 9000.0, now) == [] and D.guard_banner(state, True, now - 9000.0, now) == [], "no banner when all is well")
    finding = {"kind": "disk", "action": "alert", "text": "Disk.", "since": now - 600.0}
    lines = D.guard_banner({**state, "findings": [finding, {**finding, "action": "restart", "text": "Stalled."}]}, True, now - 9000.0, now)
    check([(line["level"], line["text"]) for line in lines] == [("bad", "Stalled."), ("warn", "Disk.")], "the banner shows what is wrong, worst first")
    check(D.guard_banner({**state, "findings": [finding]}, True, now - 60.0, now) == [], "findings from before the last start are not shown")
    stop = {"t": now - 200000.0, "action": "stop", "why": "Again.", "done": True}
    check(D.guard_banner({**state, "actions": [stop]}, False, now - 300000.0, now)[0]["level"] == "bad", "a stop by the guard stays on the banner until training is started")
    check(D.guard_banner({**state, "actions": [stop]}, True, now - 5000.0, now) == [], "and leaves it once training is")
    check(D.guard_banner({**state, "actions": [stop]}, False, 0.0, now, last_update=now - 7200.0) == [], "also in the daily pause after that")
    check("has not looked" in D.guard_banner({**state, "t": now - 9000.0}, True, now - 99999.0, now)[0]["text"], "a guard that has gone quiet is on the banner")
    check(D.guard_banner({**state, "t": now - 22000.0}, True, now - 300.0, now) == [], "but not in the first minutes after the daily pause")
    event = {"kind": "restart", "version": 5, "t": now, "title": "Restarted", "detail": "Training paused for 20 minutes."}
    restart = {"t": now - 100.0, "action": "restart", "why": "It <stalled>.", "done": True}
    named = D.guard_events([event], [restart])[0]
    check(named["title"].startswith("Health guard") and "It &lt;stalled&gt;. Training paused" in named["detail"], "a restart on the charts names the guard's reason")
    check(D.guard_events([event], [{**restart, "done": False}]) == [event] and D.guard_events([event], [{**restart, "t": now - 9000.0}]) == [event],
          "a restart the guard did not make stays as it was")
    started = D.process_start({"started": "2026-12-02T17:41:50.1234567-05:00"})
    check(abs(started - 1796251310.0) < 1.0, f"the start time PowerShell writes is read ({started:.0f})")


def main() -> int:
    schema = MobSchema()
    test_findings()
    test_benchmarks()
    test_limits()
    test_banner()
    with tempfile.TemporaryDirectory() as temporary:
        test_run(schema, Path(temporary))
    configured = G.guard_settings(T.load_settings())
    check(set(configured) == set(G.DEFAULTS) and configured["mode"] in ("act", "watch", "off"), "training.json's guard settings are the ones the guard knows")
    print("PASSED" if not failures else f"FAILED: {len(failures)} check(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
