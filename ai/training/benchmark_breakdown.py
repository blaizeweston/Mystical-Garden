"""Breaks a benchmark run down: where a brain beats or trails the scripted brain on the same fights, and what
changed between two brains on those fights.

    python benchmark_breakdown.py <run folder> [<earlier run folder>] [--json <out>]

A run folder is one of benchmark.py's results folders (for example benchmark_connected/20261128-142725), holding
results/c00_* (the scripted brain), results/c01_* (the brain at temperature 1) and results/c02_* (the brain as the
game samples it). With an earlier run folder from the same mix (another milestone), it also measures what changed
between the two brains on the same fights.

It reports, for the brain against the scripted brain on the same fights:
- the per-fight edge (party health removed, wipes) by kind of fight: mode, party size, mobs per player, party skill,
  light, floor, elite groups, with two standard errors, and each kind's share of the total edge;
- how outcomes move fight by fight (scripted outcome -> brain outcome);
- the fights the brain loses by most, and what they have in common;
- behaviour shares while aware of the party, time spent near the party, first sight and first contact, fight length,
  mobs killed, and reward by kind.
Reading only: nothing here changes a run.
"""

from __future__ import annotations

import argparse
import json
import math
from collections import Counter, defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTRACT = HERE.parent.parent / "mob_sim" / "mob_contract.json"
SCRIPTED, BRAIN, GAME = "c00", "c01", "c02"
OUTCOMES = ("wipe", "cleared", "timeout")


def behaviour_names() -> list[str]:
    return [str(entry["name"]) for entry in json.loads(CONTRACT.read_text(encoding="utf-8"))["behaviours"]]


def load(folder: Path, prefix: str) -> dict[tuple, dict]:
    fights = {}
    for path in sorted((folder / "results").glob(f"{prefix}_b*.jsonl")):
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.strip():
                row = json.loads(line)
                if "outcome" in row:
                    fights[(row["seed"], row["index"])] = row
    return fights


def hp_lost(e: dict) -> float:
    """Party health removed, as evaluate.episode_metrics and the benchmark measure it."""
    return float(e["damage_to_party"]) / max(1.0, float(e.get("party_hp", 0.0)) or 1.0)


def ratio(e: dict) -> float:
    return int(e["mobs"]) / max(1, int(e["party"]))


KINDS = {
    "mode": lambda e: e["mode"],
    "party": lambda e: f"{e['party']} players",
    "mobs per player": lambda e: "under 2" if ratio(e) < 2 else "2-5" if ratio(e) <= 5 else "over 5",
    "party skill": lambda e: "low" if e["difficulty"] < 0.4 else "middle" if e["difficulty"] <= 0.6 else "high",
    "light": lambda e: "dark" if float(e.get("light", 1.0)) < 0.25 else "lit",
    "floor": lambda e: f"floor {int(e['floor']):02d}",
    "elite": lambda e: "elite" if e.get("elite") else "plain",
    "contested": lambda e: "contested" if 2 <= ratio(e) <= 5 else "lopsided",
}


def mean_error(values: list[float]) -> tuple[float, float]:
    if len(values) < 2:
        return (values[0] if values else float("nan"), float("nan"))
    m = sum(values) / len(values)
    var = sum((v - m) ** 2 for v in values) / (len(values) - 1)
    return m, 2.0 * math.sqrt(var / len(values))


def r(value: float, digits: int = 3) -> float:
    return round(value, digits) if value == value else value


def paired(brain: dict, base: dict) -> list[tuple[dict, dict]]:
    return [(brain[key], base[key]) for key in sorted(brain) if key in base]


def edges(pairs: list[tuple[dict, dict]]) -> dict:
    total_hp = sum(hp_lost(a) - hp_lost(b) for a, b in pairs)
    result = {}
    for kind, key in KINDS.items():
        groups = defaultdict(list)
        for a, b in pairs:
            groups[key(a)].append((a, b))
        rows = {}
        for name in sorted(groups):
            group = groups[name]
            hp = [hp_lost(a) - hp_lost(b) for a, b in group]
            wipe = [float(a["outcome"] == "wipe") - float(b["outcome"] == "wipe") for a, b in group]
            m_hp, e_hp = mean_error(hp)
            m_w, e_w = mean_error(wipe)
            rows[name] = {"fights": len(group), "hp_edge": r(m_hp), "hp_error": r(e_hp), "wipe_edge": r(m_w), "wipe_error": r(e_w),
                          "share_of_total_edge": r(sum(hp) / total_hp if total_hp else float("nan")),
                          "scripted_hp_lost": r(sum(hp_lost(b) for _, b in group) / len(group)),
                          "scripted_wipe": r(sum(b["outcome"] == "wipe" for _, b in group) / len(group))}
        result[kind] = rows
    return result


def transitions(pairs: list[tuple[dict, dict]]) -> dict:
    counts = Counter((b["outcome"], a["outcome"]) for a, b in pairs)
    return {f"{before} -> {after}": n for (before, after), n in sorted(counts.items(), key=lambda item: -item[1])}


def profile(fights: list[dict], names: list[str]) -> dict:
    """What mobs did over these fights."""
    n = max(1, len(fights))
    awake = [0.0] * len(names)
    for e in fights:
        for index, count in enumerate(e.get("awake_behaviours", [])):
            if index < len(awake):
                awake[index] += count
    total = sum(awake) or 1.0
    time = Counter()
    rewards = Counter()
    for e in fights:
        for key, value in e.get("time", {}).items():
            time[key] += value
        for key, value in e.get("reward_values", {}).items():
            rewards[key] += value
    mob_seconds = time.pop("mob_seconds", 0.0) or 1.0
    median = lambda values: sorted(values)[len(values) // 2] if values else float("nan")
    return {
        "fights": len(fights),
        "outcomes": {o: r(sum(e["outcome"] == o for e in fights) / n) for o in OUTCOMES},
        "hp_lost": r(sum(hp_lost(e) for e in fights) / n),
        "seconds_median": r(median([float(e["seconds"]) for e in fights]), 1),
        "first_sight_median": r(median([float(e["first_sight"]) for e in fights if float(e.get("first_sight", -1)) >= 0]), 1),
        "first_within_3m_median": r(median([float(e["first_within_3m"]) for e in fights if float(e.get("first_within_3m", -1)) >= 0]), 1),
        "mobs_killed_share": r(sum(int(e["mobs_killed"]) for e in fights) / max(1, sum(int(e["mobs"]) for e in fights))),
        "downs_per_fight": r(sum(int(e.get("downs", 0)) for e in fights) / n, 2),
        "time_share": {key: r(value / mob_seconds) for key, value in sorted(time.items())},
        "awake_behaviours": {names[i]: r(awake[i] / total) for i in sorted(range(len(names)), key=lambda i: -awake[i]) if awake[i] / total >= 0.005},
        "reward_per_fight": {key: r(value / n, 3) for key, value in sorted(rewards.items(), key=lambda item: -abs(item[1]))},
    }


def worst(pairs: list[tuple[dict, dict]], share: float = 0.15) -> dict:
    """The fights the brain trails the scripted brain by most, against the rest."""
    ranked = sorted(pairs, key=lambda pair: hp_lost(pair[0]) - hp_lost(pair[1]))
    cut = max(1, int(share * len(ranked)))
    low = ranked[:cut]
    rest = ranked[cut:]
    describe = lambda group: {kind: dict(Counter(key(a) for a, _ in group).most_common()) for kind, key in KINDS.items() if kind != "floor"}
    return {"fights": len(low), "hp_edge_mean": r(sum(hp_lost(a) - hp_lost(b) for a, b in low) / len(low)),
            "losing_kinds": describe(low), "other_kinds": describe(rest),
            "outcomes": transitions(low)}


def compare(later: dict, earlier: dict, base: dict) -> dict:
    """What changed between two brains on the same fights."""
    keys = [k for k in sorted(later) if k in earlier and k in base]
    hp = [hp_lost(later[k]) - hp_lost(earlier[k]) for k in keys]
    same = sum(later[k]["outcome"] == earlier[k]["outcome"] for k in keys)
    m, e = mean_error(hp)
    by_kind = {}
    for kind, key in KINDS.items():
        groups = defaultdict(list)
        for k in keys:
            groups[key(later[k])].append(hp_lost(later[k]) - hp_lost(earlier[k]))
        by_kind[kind] = {name: {"fights": len(v), "hp_change": r(mean_error(v)[0]), "error": r(mean_error(v)[1])} for name, v in sorted(groups.items())}
    return {"fights": len(keys), "hp_change": r(m), "hp_error": r(e), "same_outcome": r(same / max(1, len(keys))),
            "outcomes": transitions([(later[k], earlier[k]) for k in keys]), "by_kind": by_kind}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("run", type=Path)
    parser.add_argument("earlier", type=Path, nargs="?")
    parser.add_argument("--json", type=Path, default=None)
    args = parser.parse_args()
    names = behaviour_names()
    base, brain, game = load(args.run, SCRIPTED), load(args.run, BRAIN), load(args.run, GAME)
    if not base or not brain:
        raise SystemExit(f"No scripted or brain results in {args.run / 'results'}.")
    pairs = paired(brain, base)
    contested = [(a, b) for a, b in pairs if 2 <= ratio(a) <= 5]
    result = {
        "run": str(args.run), "fights": len(pairs),
        "edges": edges(pairs),
        "transitions": {"all": transitions(pairs), "contested": transitions(contested)},
        "worst_contested": worst(contested),
        "profile": {"scripted": profile([b for _, b in contested], names), "brain": profile([a for a, _ in contested], names),
                    "game": profile([game[k] for k in sorted(game) if 2 <= ratio(game[k]) <= 5], names)},
    }
    if args.earlier:
        earlier = load(args.earlier, BRAIN)
        result["change_from_earlier"] = {"earlier": str(args.earlier), "all": compare(brain, earlier, base),
                                         "contested_profile_earlier": profile([earlier[k] for k in sorted(earlier) if 2 <= ratio(earlier[k]) <= 5], names)}
    text = json.dumps(result, indent=1)
    if args.json:
        args.json.write_text(text, encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()
