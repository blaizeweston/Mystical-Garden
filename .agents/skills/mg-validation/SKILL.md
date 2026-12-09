---
name: mg-validation
description: Plan, run, or review Mystical Garden verification for a change, failure, co-op scenario, or release. Use for fixture selection, regression coverage, diagnostic verdicts, and packaged acceptance.
---

# Mystical Garden validation

Work from the affected behavior and the actual diff. Read [the validation workflow](../../../docs/VALIDATION_WORKFLOW.md) and [the mechanics map](../../../docs/MECHANICS_TEST_MAP.md). The existing validator, multiplayer fixtures, and release gates are authoritative. [Setcode's verification reference](references/setcode-verification.md) explains what different checks prove. Its MIT license is [here](references/setcode-MIT.txt). Use the project commands below in place of its generic examples.

## Select and run the gates

- Preview the real scope with `./tools/validate_release.ps1 -Mode Connected -PlanOnly`. Use `-ChangedFiles` only for a hypothetical preview. For scoped changes, inspect the owning methods, regions, and declared consumers in [tools/test_map.json](../../../tools/test_map.json). Include dynamic calls and compatibility paths that a literal scan misses. Preserve the shared signature and RPC contracts. Regenerate the mechanics map via `tools/test_workflow.py document` when registry ownership changes.
- Use `./tools/validate_release.ps1 -Mode Focused` for eligible unit checks, then `-Mode Connected` for the affected integration and multiplayer routes before an ordinary export. Full is reserved for a major release or explicit user request. Use `-Engine <path>` in an isolated worktree when the checkout is away from the pinned engine. A single targeted run via [validation_execution.py](../../../tools/validation_execution.py) provides fixture evidence only.
- Exercise the changed behavior through its normal entry points. Cover obsolete saves, host and guest roles, retries, recovery, or timing boundaries when the change affects them. Use the registered `standard`, `terrain`, or `affinity` fixture environment. Keep saves disposable and keep validation inputs stable while a run is active.
- For an authorized staged export, use [release_latest.ps1](../../../tools/release_latest.ps1) with `-VerifyOnly` and the highest numbered existing EXE as needed. The release gate requires current evidence for all registered source suites, the affected packaged fixtures, packaged startup/catalog/exclusion checks, and the real connection smoke. Candidate persistence acceptance still requires fresh per-peer packaged results where configured. Follow [the playtest pipeline](../../../docs/PLAYTEST_RELEASE_PIPELINE.md) for explicitly versioned builds.

## Interpret evidence

Use the validator's verdict for every required process. The [executor](../../../tools/validation_execution.py) requires the expected zero exit, a matching structured completion result for the run/fixture/peer, and the recognized completion marker. Script, parse, and fixture assertion failures are fatal. An expected engine error is an exact, count-checked declaration for an intentional negative case. Additional errors, missing expected errors, and missing or stale results fail. Preserve assertions, completion markers, error detection, expected diagnostic policy, and evidence fingerprints. Fix the behavior or its genuine setup cause. Never weaken acceptance to make a fixture pass or relabel old results.

Report each relevant check as **passed**, **failed**, **unexecuted**, or **blocked**. Identify reused evidence separately from new execution and give the reason for failures, omissions, or blockers. A plan preview, parser run, or boot smoke provides only its own evidence. For visuals or player interaction, record the rendered and interactive checks separately.

## Reference provenance

[setcodes/gamedev-skills](https://github.com/setcodes/gamedev-skills/blob/096c224aa498a789fa99d476583029fcb9f538e1/skills/godot-gamedev/references/verification.md), commit `096c224aa498a789fa99d476583029fcb9f538e1`, `skills/godot-gamedev/references/verification.md`, MIT. The reference is copied verbatim. This skill applies the distinctions to the existing Mystical Garden validator.
