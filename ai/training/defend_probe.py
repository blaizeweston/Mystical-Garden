"""What mobs do while they defend an ally, and what the reward pays them for it (ai/defend_probe.gd).

Plays the connected benchmark's fights (benchmark_connected_episodes.json, seed BENCHMARK_SEED, the first episodes
of each of its 8 blocks) with a checkpoint and the scripted brain, then writes report.md and summary.json:
- where mob time goes, with defend_ally split by the ally it guards (a support, another mob, nobody);
- where defenders stand: metres to the ally and to the nearest player, and how often between the ally and the
  player nearest it;
- how often the guarded support is under threat: attacked within the guard window, a player's target, or a
  player within 8 m;
- guard windows answered by an attack;
- reward per mob-second by bucket: own, squad share, kept whole;
- the loophole: squad share a mob earned only because guarding a support counts as contributing, and how much
  each fix (guarding counts only under one threat) would remove;
- supports: health lost per second and deaths, guarded or not, with a player near or not (descriptive only).

  python defend_probe.py --checkpoint <ckpt.pt> [--run-dir <folder>] [--episodes 300] [--processes 4]
                         [--out <folder>] [--no-scripted]
  python defend_probe.py --compare 6 [--checkpoint <ckpt.pt>] [--out <folder>]
  python defend_probe.py --summarise <folder>

--compare n plays n fights twice per brain, with and without the probe, and checks the fight reports match
(outcome, time, damage, reward counts and values, behaviours chosen), which shows the probe only observes.
Only the run folder's checkpoints are read; results go to --out (default: evaluations/defend_probe/<time> next
to the run folder). Measurements only: nothing here feeds a reward or touches training.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
import time
from pathlib import Path

import benchmark as B
import evaluate as E
from mob_schema import MobSchema
from train import default_run_dir, load_settings

BLOCKS = 8
COMPARED = ["outcome", "seconds", "mobs_killed", "downs", "damage_to_party", "damage_to_mobs", "dodged", "reward_counts",
            "reward_values", "awake_behaviours", "idle_behaviours", "first_sight", "first_within_3m", "time"]


def jobs_for(contestants, args, out: Path, settings: dict, plain: bool = False) -> list[tuple[str, list[str]]]:
    godot = settings.get("godot", "")
    if not godot or not Path(godot).exists():
        raise SystemExit(f"Godot was not found at '{godot}'. Set \"godot\" in training.local.json.")
    per_block = [args.episodes // BLOCKS + (1 if b < args.episodes % BLOCKS else 0) for b in range(BLOCKS)]
    jobs = []
    for index, contestant in enumerate(contestants):
        mix = E.squad_mix(contestant.samples, settings)
        for block, count in enumerate(per_block):
            if count == 0:
                continue
            name = f"c{index:02d}_b{block}" + ("_plain" if plain else "")
            result = out / "results" / f"{name}.jsonl"
            if result.exists():
                continue
            command = [godot, "--headless", "--path", str(E.PROJECT), "--script", "res://ai/defend_probe.gd", "--",
                       "--policy", str(contestant.policy_file), "--seed", str(B.BENCHMARK_SEED * 1000 + block),
                       "--episodes", str(count), "--out", str(result), "--squad-mix", f"{mix:.4f}",
                       "--episodes-file", str(B.CONNECTED_MIX)]
            if contestant.scripted:
                command.append("--scripted")
            if plain:
                command.append("--plain")
            jobs.append((name, command))
    return jobs


def run(jobs: list[tuple[str, list[str]]], processes: int, out: Path) -> None:
    (out / "results").mkdir(parents=True, exist_ok=True)
    (out / "logs").mkdir(parents=True, exist_ok=True)
    total = len(jobs)
    if total == 0:
        return
    print(f"{total} jobs, {processes} at a time.")
    running = []
    done = failed = 0
    began = time.monotonic()
    while jobs or running:
        while jobs and len(running) < processes:
            name, command = jobs.pop(0)
            log = (out / "logs" / f"{name}.log").open("w", encoding="utf-8")
            process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, cwd=str(E.PROJECT))
            try:
                import psutil  # noqa: PLC0415 - optional: keeps the probe below training's priority when present
                psutil.Process(process.pid).nice(psutil.BELOW_NORMAL_PRIORITY_CLASS)
            except Exception:  # noqa: BLE001
                pass
            running.append((name, process, time.monotonic(), log))
        time.sleep(0.5)
        for entry in list(running):
            name, process, started, log = entry
            code = process.poll()
            if code is None and time.monotonic() - started > E.JOB_TIMEOUT_SECONDS:
                process.kill()
                code = -1
            if code is None:
                continue
            log.close()
            running.remove(entry)
            done += 1
            if code != 0:
                failed += 1
                print(f"  {name} failed (exit {code}); see logs/{name}.log")
            elapsed = time.monotonic() - began
            print(f"  {done}/{total} jobs done, {elapsed / 60:.1f} min")
    if failed:
        raise SystemExit(f"{failed} job(s) failed. Fix the cause and run again with the same --out to finish the rest.")


def read_lines(path: Path) -> list[dict]:
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def compare(contestants, out: Path) -> int:
    """Checks each brain's probed reports equal its plain ones. Returns the number of mismatched fights."""
    bad = 0
    for index, contestant in enumerate(contestants):
        for plain_file in sorted((out / "results").glob(f"c{index:02d}_b*_plain.jsonl")):
            probed = read_lines(plain_file.with_name(plain_file.name.replace("_plain", "")))
            plain = read_lines(plain_file)
            for a, b in zip(plain, probed, strict=True):
                diff = [key for key in COMPARED if a.get(key) != b.get(key)]
                if diff:
                    bad += 1
                    print(f"  {contestant.label} {plain_file.stem} fight {a['index']}: differs in {', '.join(diff)}")
            print(f"  {contestant.label} {plain_file.stem}: {len(plain)} fights compared")
    print("The probe only observes: every report matches." if bad == 0 else f"{bad} fight(s) differ.")
    return bad


# Summary -----------------------------------------------------------------------------------------------------

def add_into(total: dict, table: dict) -> None:
    for bucket, row in table.items():
        into = total.setdefault(bucket, {})
        for field, value in row.items():
            into[field] = into.get(field, 0.0) + float(value)


def aggregate(lines: list[dict]) -> dict:
    tables = {name: {} for name in ["time", "money", "loophole", "defend", "windows", "supports", "kinds", "reasons", "allies"]}
    outcomes = {}
    for line in lines:
        outcomes[line["outcome"]] = outcomes.get(line["outcome"], 0) + 1
        for name, table in line.get("probe", {}).items():
            add_into(tables[name], table)
    tables["fights"] = len(lines)
    tables["outcomes"] = outcomes
    return tables


def ratio(a: float, b: float) -> float | None:
    return a / b if b else None


def brain_summary(tables: dict) -> dict:
    time_by = {bucket: row.get("seconds", 0.0) for bucket, row in tables["time"].items()}
    total_time = sum(time_by.values())
    defend_time = sum(v for k, v in time_by.items() if k.startswith("defend_ally"))
    buckets = {}
    for bucket, seconds in sorted(time_by.items(), key=lambda item: -item[1]):
        money = tables["money"].get(bucket, {})
        own = money.get("own_gain", 0.0) + money.get("own_loss", 0.0)
        share = money.get("share_gain", 0.0) + money.get("share_loss", 0.0)
        kept = money.get("kept_gain", 0.0) + money.get("kept_loss", 0.0)
        hole = tables["loophole"].get(bucket, {})
        buckets[bucket] = {
            "time_share": ratio(seconds, total_time), "mob_seconds": seconds,
            "own_per_s": ratio(own, seconds), "share_gain_per_s": ratio(money.get("share_gain", 0.0), seconds),
            "share_loss_per_s": ratio(money.get("share_loss", 0.0), seconds), "kept_per_s": ratio(kept, seconds),
            "net_per_s": ratio(own + share + kept, seconds),
            "loophole_per_s": ratio(hole.get("share", 0.0), seconds),
            "loophole_of_share_gain": ratio(hole.get("share", 0.0), money.get("share_gain", 0.0)),
        }
    defend = {}
    for bucket, row in tables["defend"].items():
        samples = row.get("samples", 0.0)
        defend[bucket] = {
            "samples": samples, "ally_metres": ratio(row.get("ally_metres", 0.0), samples),
            "player_metres": ratio(row.get("player_metres", 0.0), row.get("player_samples", 0.0)),
            "between": ratio(row.get("between", 0.0), samples),
            **{f"threat_{t}": ratio(row.get(f"threat_{t}", 0.0), samples) for t in ["attacked", "targeted", "near"]},
            **{field: ratio(row.get(field, 0.0), samples) for field in ["health", "hurt", "sees", "ally_retreating", "unthreatened", "idle_healthy"]},
        }
        ally_rows = tables["allies"].get(bucket, {})
        guarded = sum(ally_rows.values())
        defend[bucket]["ally_behaviours"] = {name: ratio(count, guarded) for name, count in sorted(ally_rows.items(), key=lambda item: -item[1])}
    kinds = {bucket: {kind: ratio(value, time_by.get(bucket, 0.0)) for kind, value in sorted(row.items(), key=lambda item: -abs(item[1]))}
             for bucket, row in tables["kinds"].items()}
    reasons = {}
    for bucket, row in tables["reasons"].items():
        total = sum(row.values())
        reasons[bucket] = {reason: ratio(value, total) for reason, value in row.items()}
    windows = {bucket: {"windows": row.get("answered", 0.0) + row.get("unanswered", 0.0),
                        "answered": ratio(row.get("answered", 0.0), row.get("answered", 0.0) + row.get("unanswered", 0.0))}
               for bucket, row in tables["windows"].items()}
    hole_total = {}
    for row in tables["loophole"].values():
        for field, value in row.items():
            hole_total[field] = hole_total.get(field, 0.0) + value
    share_gain_total = sum(row.get("share_gain", 0.0) for row in tables["money"].values())
    loophole = {"share": hole_total.get("share", 0.0), "of_all_share_gain": ratio(hole_total.get("share", 0.0), share_gain_total),
                **{f"fix_{t}_removes": ratio(hole_total.get(f"lost_{t}", 0.0), hole_total.get("share", 0.0)) for t in ["attacked", "targeted", "near"]}}
    supports = {state: {"seconds": row.get("seconds", 0.0), "hp_lost_per_s": ratio(row.get("hp_lost", 0.0), row.get("seconds", 0.0)),
                        "deaths_per_min": ratio(row.get("deaths", 0.0) * 60.0, row.get("seconds", 0.0))}
                for state, row in tables["supports"].items()}
    return {"fights": tables["fights"], "outcomes": tables["outcomes"], "mob_seconds": total_time,
            "defend_share": ratio(defend_time, total_time), "buckets": buckets, "defend": defend, "windows": windows,
            "loophole": loophole, "supports": supports, "kinds_per_s": kinds, "share_reasons": reasons}


def pct(value) -> str:
    return "-" if value is None else f"{value * 100:.1f}%"


def num(value, digits: int = 4) -> str:
    return "-" if value is None else f"{value:.{digits}f}"


def report(labels: list[str], summaries: list[dict]) -> str:
    lines = ["# defend_ally probe", "", "Connected benchmark fights (seed %d). Measurements only." % B.BENCHMARK_SEED, ""]
    for label, s in zip(labels, summaries):
        lines += [f"## {label}", "", f"{s['fights']} fights ({', '.join(f'{k} {v}' for k, v in sorted(s['outcomes'].items()))}); "
                  f"{s['mob_seconds'] / 3600:.1f} mob-hours; defend_ally {pct(s['defend_share'])} of mob time.", ""]
        lines += ["| Bucket | Time | Own/s | Share gained/s | Share lost/s | Kept/s | Net/s | Loophole/s | Loophole of share gained |",
                  "|---|---|---|---|---|---|---|---|---|"]
        for bucket, b in s["buckets"].items():
            if (b["time_share"] or 0) < 0.005 and not bucket.startswith("defend_ally"):
                continue
            lines.append(f"| {bucket} | {pct(b['time_share'])} | {num(b['own_per_s'])} | {num(b['share_gain_per_s'])} | {num(b['share_loss_per_s'])} | "
                         f"{num(b['kept_per_s'])} | {num(b['net_per_s'])} | {num(b['loophole_per_s'])} | {pct(b['loophole_of_share_gain'])} |")
        lines += ["", "| Defending | Samples | m to ally | m to nearest player | Between | Ally attacked | Ally targeted | Player within 8 m of ally |",
                  "|---|---|---|---|---|---|---|---|"]
        for bucket, d in sorted(s["defend"].items()):
            lines.append(f"| {bucket} | {d['samples']:.0f} | {num(d['ally_metres'], 1)} | {num(d['player_metres'], 1)} | {pct(d['between'])} | "
                         f"{pct(d['threat_attacked'])} | {pct(d['threat_targeted'])} | {pct(d['threat_near'])} |")
        lines += ["", "| Guard windows | Windows | Answered |", "|---|---|---|"]
        for bucket, w in sorted(s["windows"].items()):
            lines.append(f"| {bucket} | {w['windows']:.0f} | {pct(w['answered'])} |")
        h = s["loophole"]
        lines += ["", f"Loophole: {h['share']:.2f} reward in all, {pct(h['of_all_share_gain'])} of all squad share gained. "
                  f"Of it, counting guarding only while the support is attacked removes {pct(h['fix_attacked_removes'])}, "
                  f"only while targeted {pct(h['fix_targeted_removes'])}, only with a player within 8 m {pct(h['fix_near_removes'])}.", ""]
        lines += ["| Supports | Mob-seconds | Health bars lost/s | Deaths/min |", "|---|---|---|---|"]
        for state, row in sorted(s["supports"].items()):
            lines.append(f"| {state} | {row['seconds']:.0f} | {num(row['hp_lost_per_s'])} | {num(row['deaths_per_min'])} |")
        lines += ["", "| Defender | Health | Hurt | Sees a player | Ally retreating | Ally under no threat | Of all: healthy, idle, ally safe | Ally's behaviours |",
                  "|---|---|---|---|---|---|---|---|"]
        for bucket, d in sorted(s["defend"].items()):
            top = ", ".join(f"{name} {pct(share)}" for name, share in list(d["ally_behaviours"].items())[:4])
            lines.append(f"| {bucket} | {pct(d['health'])} | {pct(d['hurt'])} | {pct(d['sees'])} | {pct(d['ally_retreating'])} | "
                         f"{pct(d['unthreatened'])} | {pct(d['idle_healthy'])} | {top} |")
        lines += ["", "| Why squad share was paid | Contributed | Hurt | Only the guard |", "|---|---|---|---|"]
        for bucket, r in sorted(s["share_reasons"].items()):
            if bucket in s["buckets"] and ((s["buckets"][bucket]["time_share"] or 0) >= 0.005 or bucket.startswith("defend_ally")):
                lines.append(f"| {bucket} | {pct(r.get('contributed'))} | {pct(r.get('hurt'))} | {pct(r.get('guard'))} |")
        lines += ["", "Reward by kind per mob-second (largest six; share_ marks squad shares):", ""]
        for bucket in ["defend_ally:other", "defend_ally:support", "block_enemy", "take_cover", "ability_1", "approach"]:
            row = s["kinds_per_s"].get(bucket)
            if row:
                lines.append(f"- {bucket}: " + ", ".join(f"{kind} {num(value)}" for kind, value in list(row.items())[:6]))
        lines.append("")
    return "\n".join(lines)


def summarise(out: Path) -> None:
    meta = json.loads((out / "brains.json").read_text(encoding="utf-8"))
    labels, summaries = [], []
    for index, label in enumerate(meta["labels"]):
        lines = []
        for file in sorted((out / "results").glob(f"c{index:02d}_b?.jsonl")):
            lines += read_lines(file)
        if not lines:
            continue
        labels.append(label)
        summaries.append(brain_summary(aggregate(lines)))
    text = report(labels, summaries)
    (out / "report.md").write_text(text, encoding="utf-8")
    (out / "summary.json").write_text(json.dumps(dict(zip(labels, summaries)), indent=1), encoding="utf-8")
    print(text)
    print(f"Written to {out}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--run-dir", type=Path)
    parser.add_argument("--checkpoint", type=Path)
    parser.add_argument("--episodes", type=int, default=300)
    parser.add_argument("--processes", type=int, default=4)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--no-scripted", action="store_true")
    parser.add_argument("--compare", type=int, default=0, help="plays this many fights with and without the probe and compares")
    parser.add_argument("--random", action="store_true", help="uses a uniform random policy in place of a checkpoint (for testing)")
    parser.add_argument("--summarise", type=Path)
    args = parser.parse_args()
    if args.summarise:
        summarise(args.summarise)
        return 0
    settings = load_settings()
    run_dir = args.run_dir or default_run_dir(settings)
    out = args.out or run_dir.parent / "evaluations" / "defend_probe" / time.strftime("%Y%m%d-%H%M%S")
    out.mkdir(parents=True, exist_ok=True)
    schema = MobSchema()
    if args.checkpoint:
        contestants = E.prepare([args.checkpoint], schema, out)
        if not contestants:
            raise SystemExit(f"Could not use {args.checkpoint}.")
    elif args.random:
        contestants = [E.random_brain(schema, out)]
    else:
        raise SystemExit("Name a --checkpoint (or --random for a test).")
    if not args.no_scripted:
        # The scripted brain still needs a policy file that fits the schema; it never decides with it.
        contestants.append(E.Contestant(E.SCRIPTED, contestants[0].policy_file))
    labels = [c.label for c in contestants]
    (out / "brains.json").write_text(json.dumps({"labels": labels, "checkpoint": str(args.checkpoint or ""),
                                                  "episodes": args.compare or args.episodes}), encoding="utf-8")
    if args.compare:
        args.episodes = args.compare
        jobs = jobs_for(contestants, args, out, settings) + jobs_for(contestants, args, out, settings, plain=True)
        run(jobs, args.processes, out)
        return 1 if compare(contestants, out) else 0
    run(jobs_for(contestants, args, out, settings), args.processes, out)
    summarise(out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
