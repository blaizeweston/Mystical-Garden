"""How much better a mob could do than its policy at single moments, from a finished choice test's results.

choice_test.py's "return lost against the best option" picks the best option on half of the replays. With few replays
luck picks it, so that number is far below the real gap. This reads the same results and brackets the gap:
- low: the best option chosen on all replays but one and judged on the one left out (each in turn). Choosing on finite
  replays still misses the true best at times, so the real gap is at least this on average;
- high: the option with the highest average over all replays, judged on those same replays. Luck flatters it, so the real
  gap is at most this on average;
- the gap by how many replays chose the option. While it still climbs, more replays would find more.
The policy's side is the average of the options weighted by its probabilities. The same is given for the options the policy
really uses (probability 5% or more), and how much return differs between options for reasons other than luck, measured
from pairs of separate replays, so luck does not count.

  python headroom.py <choice test folder> [<another> ...] [--out <file.json>]

The real best option at a moment is chosen knowing how that exact fight goes on, which no mob can see, so a policy can
reach only part of the gap. Reading only.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

import numpy as np

USED = 0.05
SPLITS = 40
PICKS = (1, 2, 4, 8, 12)


def matrix(result: dict) -> tuple[np.ndarray, np.ndarray] | None:
    """Returns by option and replay, and the policy's probabilities. None unless two options share three replays."""
    options = result.get("options") or {}
    keys = sorted(options, key=int)
    if len(keys) < 2:
        return None
    count = min(len(options[k]["returns"]) for k in keys)
    if count < 3:
        return None
    p = np.array([options[k]["probability"] for k in keys], dtype=float)
    if p.sum() <= 0:
        return None
    return np.array([options[k]["returns"][:count] for k in keys], dtype=float), p / p.sum()


def gain(g: np.ndarray, p: np.ndarray, pick: np.ndarray, judge: np.ndarray) -> float:
    """What the option that did best on the pick replays earns over the policy's average on the judge replays."""
    judged = g[:, judge].mean(1)
    return float(judged[int(np.argmax(g[:, pick].mean(1)))] - p @ judged)


def low_high(g: np.ndarray, p: np.ndarray) -> tuple[float, float]:
    replays = np.arange(g.shape[1])
    low = float(np.mean([gain(g, p, replays[replays != out], np.array([out])) for out in replays]))
    return low, gain(g, p, replays, replays)


def real_variance(g: np.ndarray, p: np.ndarray) -> float:
    """The options' variance under p without luck: the mean product of two different replays' deviations."""
    deviations = g - p @ g
    n = g.shape[1]
    return float(p @ ((deviations.sum(1) ** 2 - (deviations ** 2).sum(1)) / (n * (n - 1))))


def mean_error(values: list[float]) -> tuple[float, float]:
    """The mean over moments and two standard errors."""
    if len(values) < 2:
        return (float(values[0]) if values else float("nan")), float("nan")
    return float(np.mean(values)), float(2.0 * np.std(values, ddof=1) / math.sqrt(len(values)))


def analyse(results: list[dict]) -> dict:
    rng = np.random.default_rng(0)
    found = [m for m in map(matrix, results) if m is not None]
    if not found:
        raise SystemExit("No moment has two options with three shared replays.")
    replays = min(g.shape[1] for g, _p in found)
    rows: dict[str, list[float]] = {name: [] for name in ("low", "high", "used_low", "used_high", "policy_return", "used_options")}
    curve: dict[int, list[float]] = {k: [] for k in PICKS if k < replays}
    variance = {"equal": [], "policy": [], "luck": []}
    for g, p in found:
        low, high = low_high(g, p)
        rows["low"].append(low)
        rows["high"].append(high)
        rows["policy_return"].append(float(p @ g.mean(1)))
        used = p >= USED
        rows["used_options"].append(float(used.sum()))
        if used.sum() >= 2:
            low, high = low_high(g[used], p[used] / p[used].sum())
            rows["used_low"].append(low)
            rows["used_high"].append(high)
        for k in curve:
            orders = [rng.permutation(g.shape[1]) for _ in range(SPLITS)]
            curve[k].append(float(np.mean([gain(g, p, order[:k], order[k:]) for order in orders])))
        variance["equal"].append(real_variance(g, np.full(len(p), 1.0 / len(p))))
        variance["policy"].append(real_variance(g, p))
        variance["luck"].append(float(g.var(1, ddof=1).mean()))
    spread = {name: math.sqrt(max(0.0, float(np.mean(values)))) for name, values in variance.items()}
    return {"moments": len(found), "skipped": len(results) - len(found), "replays": replays, "used_moments": len(rows["used_low"]),
            **{name: mean_error(values) for name, values in rows.items()},
            "by_picks": {k: mean_error(values) for k, values in curve.items()}, "spread": spread}


def show(pair: tuple[float, float]) -> str:
    return f"{pair[0]:+.3f} ± {pair[1]:.3f}"


def report(name: str, s: dict) -> str:
    lines = [f"## {name}", "", f"{s['moments']} moments ({s['skipped']} skipped), at least {s['replays']} replays per option. ± is two standard errors.", "",
             "| What | Return per mob life |", "|---|---|",
             f"| The policy's average at these moments | {show(s['policy_return'])} |",
             f"| Gap to the best option, low | {show(s['low'])} |",
             f"| Gap to the best option, high | {show(s['high'])} |",
             f"| Gap among the options the policy uses, low ({s['used_moments']} moments) | {show(s['used_low'])} |",
             f"| Gap among the options the policy uses, high | {show(s['used_high'])} |",
             f"| Options the policy uses (5% or more) | {s['used_options'][0]:.1f} |",
             f"| Spread between options without luck, options equal | {s['spread']['equal']:.3f} |",
             f"| Spread between options without luck, weighted by the policy | {s['spread']['policy']:.3f} |",
             f"| Spread from luck | {s['spread']['luck']:.3f} |", "", "| Replays that chose the option | Gap |", "|---|---|"]
    lines += [f"| {k} | {show(pair)} |" for k, pair in s["by_picks"].items()]
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", type=Path, nargs="+")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    summaries = {}
    for folder in args.folders:
        files = sorted((folder / "results").glob("m*.json"))
        if not files:
            raise SystemExit(f"No moments in {folder / 'results'}.")
        summaries[folder.name] = analyse([json.loads(f.read_text(encoding="utf-8")) for f in files])
        print(report(folder.name, summaries[folder.name]))
    if args.out:
        args.out.write_text(json.dumps(summaries, indent=1), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
