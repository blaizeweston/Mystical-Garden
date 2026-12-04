"""What teamwork is worth: hand-written squad tactics against the scripted brain and a trained net on the same fights.

Plays the connected benchmark's fights (benchmark_connected_episodes.json, seed BENCHMARK_SEED, its 8 blocks) through
ai/coordination_probe.gd with each tactic (ai/squad_tactics_brain.gd), then writes report.md and summary.json:
- scripted, and control (its GDScript copy, whose fights must equal the scripted brain's);
- focus, gather, surround: the scripted copy with a squad rule;
- net and net_focus: the checkpoint as the game samples it, alone and with the squad's focus as its target.
Every edge is per fight on the same fights, with two standard errors, against scripted and against the net.

  python coordination_probe.py --checkpoint <ckpt.pt> [--run-dir <folder>] [--episodes 600] [--processes <n>]
                               [--tactics scripted,control,...] [--benchmark <folder>] [--out <folder>]
  python coordination_probe.py --summarise <folder>

--benchmark names one of benchmark.py's connected results folders for the same checkpoint. Its scripted and game-sampled
fights must then equal this probe's, which shows the probe plays the benchmark's fights.
Running again with the same --out finishes the jobs not yet done. Only the checkpoint is read; results go to --out
(default: evaluations/coordination/<time> next to the run folder). Measurements only: nothing here touches training.
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

import numpy as np

import benchmark as B
import defend_probe as P
import evaluate as E
import safe_files as S
from mob_schema import MobSchema
from train import default_run_dir, load_settings

TACTICS = ["scripted", "control", "focus", "gather", "surround", "net", "net_focus"]
# What two runs of the same fight must agree on. Reward values are left out: they depend on the squad share, not the fight.
SAME = ["mode", "floor", "party", "mobs", "outcome", "seconds", "mobs_killed", "downs", "damage_to_party", "damage_to_mobs",
        "dodged", "awake_behaviours", "idle_behaviours", "first_sight", "first_within_3m", "time"]


def jobs_for(tactics: list[str], policy: Path, mix: float, episodes: int, out: Path, settings: dict) -> list[tuple[str, list[str]]]:
    godot = settings.get("godot", "")
    if not godot or not Path(godot).exists():
        raise SystemExit(f"Godot was not found at '{godot}'. Set \"godot\" in training.local.json.")
    jobs = []
    for tactic in tactics:
        for block in range(E.BLOCKS):
            count = episodes // E.BLOCKS + (1 if block < episodes % E.BLOCKS else 0)
            result = out / "results" / f"{tactic}_b{block}.jsonl"
            if count == 0 or result.exists():
                continue
            jobs.append((result.stem, [
                godot, "--headless", "--path", str(E.PROJECT), "--script", "res://ai/coordination_probe.gd", "--",
                "--policy", str(policy), "--seed", str(B.BENCHMARK_SEED * 1000 + block), "--episodes", str(count),
                "--out", str(result), "--tactic", tactic, "--squad-mix", f"{mix:.4f}", "--episodes-file", str(B.CONNECTED_MIX)]))
    return jobs


def load(out: Path, tactics: list[str]) -> dict[str, list[dict]]:
    results = {}
    for tactic in tactics:
        rows = []
        for block in range(E.BLOCKS):
            file = out / "results" / f"{tactic}_b{block}.jsonl"
            if file.exists():
                rows += P.read_lines(file)
        if rows:
            results[tactic] = rows
    return results


def mismatches(rows: list[dict], others: list[dict]) -> tuple[int, int, str]:
    """How many fights both played, how many differ, and what differs in the first that does."""
    known = {(e["seed"], e["index"]): e for e in others}
    shared = bad = 0
    first = ""
    for e in rows:
        other = known.get((e["seed"], e["index"]))
        if other is None:
            continue
        shared += 1
        differs = [key for key in SAME if e.get(key) != other.get(key)]
        if differs:
            bad += 1
            first = first or f"seed {e['seed']} fight {e['index']}: {', '.join(differs)}"
    return shared, bad, first


def check(name: str, rows: list[dict], others: list[dict]) -> dict:
    shared, bad, first = mismatches(rows, others)
    return {"check": name, "fights": shared, "differ": bad, "first": first, "passed": shared > 0 and bad == 0}


def checks(results: dict, benchmark: Path | None) -> list[dict]:
    found = []
    if "scripted" in results and "control" in results:
        found.append(check("the control plays exactly as the scripted brain", results["control"], results["scripted"]))
    if benchmark is not None:
        for tactic, contestant in (("scripted", "c00"), ("net", "c02")):
            if tactic in results:
                rows = [e for file in sorted((benchmark / "results").glob(f"{contestant}_b?.jsonl")) for e in P.read_lines(file)]
                found.append(check(f"{tactic} plays exactly as in the benchmark {benchmark.name}", results[tactic], rows))
    return found


def mean(values: list[float]) -> float | None:
    return float(np.mean(values)) if values else None


def describe(rows: list[dict]) -> dict:
    """What happened in a set of fights, beyond the benchmark's headline measures."""
    metrics = [E.episode_metrics(e) for e in rows]
    squads = [e["squad"] for e in rows]
    samples = sum(s["concentration_samples"] for s in squads)
    counts: dict[str, int] = {}
    for s in squads:
        for key, value in s.get("counts", {}).items():
            counts[key] = counts.get(key, 0) + int(value)
    knew = counts.get("knew_focus", 0)
    return B.measure(rows) | {
        "mobs_killed": mean([m["mobs_killed_share"] for m in metrics]), "downs": mean([float(e["downs"]) for e in rows]),
        "seconds": mean([m["seconds"] for m in metrics]),
        # Only over fights with a down, so a brain that downs more players is measured on more fights.
        "first_down": mean([s["first_down"] for s in squads if s["first_down"] >= 0]),
        "concentration": sum(s["concentration"] * s["concentration_samples"] for s in squads if s["concentration_samples"]) / samples if samples else None,
        "counts": counts, "on_focus": counts["on_focus"] / knew if knew else None}


def number(value: float | None, kind: str = "num") -> str:
    return "-" if value is None else E.fmt(value, kind)


def build_report(results: dict, found: list[dict], meta: dict) -> tuple[str, dict]:
    labels = list(results)
    bases = [b for b in ("scripted", "net") if b in results]
    summary = {"meta": meta, "checks": found, "contested": {}, "all": {}, "skill": {}}
    lines = ["# Coordination probe", "", f"{meta['episodes']} connected benchmark fights, seed {B.BENCHMARK_SEED}; net: {meta['net']}.",
             "Edges are per fight on the same fights, with two standard errors.", "", "## Checks", ""]
    for c in found:
        lines.append(f"- {'PASS' if c['passed'] else 'FAIL'}: {c['check']} ({c['fights']} fights, {c['differ']} differ" + (f"; {c['first']}" if c["first"] else "") + ")")
    if not found:
        lines.append("- none run")
    for key, title, keep in (("contested", "Contested fights (2-5 mobs per player)", B.contested), ("all", "All fights", lambda e: True)):
        outcome_rows, edge_rows = [], []
        for label in labels:
            d = describe([e for e in results[label] if keep(e)])
            d["vs"] = {base: B.paired_subset(results[label], results[base], keep) for base in bases if base != label}
            summary[key][label] = d
            outcome_rows.append([label, str(d["fights"])] + [number(d[k], "pct") for k in ("party_hp_lost", "wipe", "cleared", "timeout", "mobs_killed")]
                                + [number(d[k]) for k in ("downs", "first_down", "seconds")] + [number(d["concentration"], "pct"), number(d["on_focus"], "pct")])
            edge_rows.append([label] + [E.fmt_difference(d["vs"].get(base, {}).get(measure), "pct") for base in bases for measure in ("party_hp_lost", "wipe")])
        lines += ["", f"## {title}", ""]
        lines += E.table(["Brain", "Fights", "Party health lost", "Wiped", "Cleared", "Timeout", "Mobs killed", "Downs", "First down (s)", "Length (s)",
                          "Mobs on one player", "On the focus"], outcome_rows)
        lines += [""] + E.table(["Brain"] + [f"{m} vs {base}" for base in bases for m in ("Health lost", "Wipes")], edge_rows)
    lines += ["", "## Contested fights by party skill: health lost against scripted" if "scripted" in results else "", ""]
    if "scripted" in results:
        groups = B.STRATA["Party skill"]
        rows = []
        for label in labels:
            if label == "scripted":
                continue
            pairs = {name: B.paired_subset(results[label], results["scripted"], lambda e, test=test: B.contested(e) and test(e)) for name, test in groups}
            summary["skill"][label] = pairs
            rows.append([label] + [E.fmt_difference(pairs[name].get("party_hp_lost"), "pct") for name, _test in groups])
        lines += E.table(["Brain"] + [name for name, _test in groups], rows)
    lines += ["", "Mobs on one player: the mean share of targeting mobs on the most targeted player, while two or more players stand. "
              "On the focus: free attacking decisions by mobs that knew the focus that went to it."]
    return "\n".join(lines) + "\n", summary


def summarise(out: Path) -> int:
    """Writes and prints the report. Returns how many checks failed."""
    meta = json.loads((out / "meta.json").read_text(encoding="utf-8"))
    results = load(out, meta["tactics"])
    benchmark = Path(meta["benchmark"]) if meta.get("benchmark") else None
    found = checks(results, benchmark)
    text, summary = build_report(results, found, meta)
    S.atomic_write_bytes(out / "report.md", text.encode("utf-8"))
    S.atomic_write_json(out / "summary.json", summary)
    print(text)
    print(f"Saved {out / 'report.md'}")
    return sum(1 for c in found if not c["passed"])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--run-dir", type=Path)
    parser.add_argument("--checkpoint", type=Path)
    parser.add_argument("--random", action="store_true", help="a uniform random policy in place of a checkpoint (for testing)")
    parser.add_argument("--episodes", type=int, default=B.BENCHMARK_EPISODES)
    parser.add_argument("--processes", type=int, default=0, help="Godot processes at once (default: most threads, or a quarter while training runs)")
    parser.add_argument("--tactics", default=",".join(TACTICS))
    parser.add_argument("--benchmark", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--summarise", type=Path)
    args = parser.parse_args()
    if args.summarise:
        return 1 if summarise(args.summarise) else 0
    tactics = [name.strip() for name in args.tactics.split(",") if name.strip()]
    if not tactics or any(name not in TACTICS for name in tactics):
        raise SystemExit(f"--tactics takes {', '.join(TACTICS)}.")
    settings = load_settings()
    args.run_dir = args.run_dir or default_run_dir(settings)
    B.set_processes(args)
    out = (args.out or args.run_dir.parent / "evaluations" / "coordination" / time.strftime("%Y%m%d-%H%M%S")).resolve()
    out.mkdir(parents=True, exist_ok=True)
    schema = MobSchema()
    if args.checkpoint:
        chosen = E.prepare([args.checkpoint], schema, out)
        if not chosen:
            raise SystemExit(f"Could not use {args.checkpoint}.")
        net = chosen[0]
    elif args.random:
        net = E.random_brain(schema, out)
    else:
        raise SystemExit("Name a --checkpoint (or --random for a test).")
    S.atomic_write_json(out / "meta.json", {"tactics": tactics, "episodes": args.episodes, "net": net.label, "checkpoint": str(args.checkpoint or ""),
                                            "benchmark": str(args.benchmark.resolve()) if args.benchmark else ""})
    P.run(jobs_for(tactics, net.policy_file, E.squad_mix(net.samples, settings), args.episodes, out, settings), args.processes, out)
    return 1 if summarise(out) else 0


if __name__ == "__main__":
    sys.exit(main())
