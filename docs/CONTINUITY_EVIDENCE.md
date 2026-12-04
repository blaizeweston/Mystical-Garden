# Continuity evidence index — 2026-12-01

**2026-12-04 isolated enemy redesign:** [final nineteen-base roster, collaborator ancestry, run IDs and source hashes](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md#confirmed-life-reanimation-and-gravegraft-ordinary-admission). This is a focused source, native/reference, rendered solo and local ordinary multiplayer checkpoint on the isolated branch, not the main/release baseline below. Raw strict logs remain in the enemy worktree's `.godot/validation/runs/`; rendered captures use its recorded sibling capture directory names. The previous limitations remain explicit in the implementation checkpoint.

**Subsequent focused checkpoints:** [Garden/flora acceptance](GARDEN_FLORA_ACCEPTANCE.md) classifies the retained failures, records every attempt and verifies corrected fixtures against unchanged gameplay. [Texture import review and approved exact-input acceptance](TEXTURE_IMPORT_REVIEW.md) records the matched source-render comparison and integrated 101/3 policy, including eight passing source fixtures. The older 11/12 result below remains an accurate historical verdict for its original inputs.

This index is an index of exact tested inputs and results, not a cache or release verdict. Raw logs live in the existing development workspace's `Evidence/Validation/continuity-20261201/` (sibling of the **primary main checkout**; find it with `git worktree list --porcelain`); the isolated runner's originals are in its `.godot/validation/runs/continuity-20261201-110107/`. If the evidence directory is missing on another machine, do not treat this index as a passing result: obtain the recorded logs or rerun with verified inputs.

## Baseline and preservation

- Starting local main `a92f32680acfe0b34a729b2f7db9d736fadafb2e`, 343 unstaged tracked status entries and no staged additions/deletions. The canonical content diff was 106 paths: 104 import-setting files and two formatting-only edits (`assets/characters/weapon_actions.json` indentation and `combat_effects.gd` trailing newlines), remaining status entries newline differences. All 343 pending file SHA-256 values recorded in `baseline.json` and verified against a separate byte-for-byte backup (Codex workspace `MysticalGarden_Continuity_20261201/pending-main-backup/`). No pending files were included in the repair.
- Import review: all 104 substantive settings change compression mode 0→2, VRAM compression and S3TC/BPTC import behavior, and 3D detection; 33 normal-map files also set normal/roughness options. These affect texture/render and build identity; leave them uncommitted for independent visual/performance review, not incidental cleanup. Godot's clean worktree import generated only line-ending status differences, no canonical import edits.
- Registry: 315 active suites (215 unit, 74 pair, 24 party, 1 solo, 1 smoke); two ignored fixtures remain explicitly documented. No fixture retired by this repair.
- Initial source and dirty-main planner reproduced `Missing scoped method in assets/terrain_m02/experimental/experiment_garden.gd: configure`. `committed-scope-audit.txt` and `working-scope-audit.txt` preserve the original failure and unmatched scopes. `hg02__generate_habitat_3` removed the live method header; Altar's `guarded_garden_actions_1` normalization also replaced its signature. [Scope reconciliation](VALIDATION_SCOPE_RECONCILIATION.md) lists all retired/transferred records, including reasons and live consumers.
- Repair checkpoint `22a3990db0401dad7e22202f5a75c591371976db` (tested parent plus precisely the planner/registry edits, no gameplay or asset changes). The new overlap regression checks body vs signature vs unrelated selection and fails on a missing declaration. Planner/tooling self-tests: 116 passed in `planner-self-tests-authorized.txt`. Initial restricted run: 115 passed, one Windows hard-link permission error, recorded in `planner-self-tests.txt`; normal-permission retry passed. No assertion suppressed. Godot import passed, `import-console.log` and `import-engine.log`.

## Official validation previews

Exact command: `tools/validate_release.ps1 -Engine <Godot 4.7.2 console> -Mode Focused -PlanOnly -ChangedFiles 'assets/terrain_m02/experimental/experiment_garden.gd::#configure'`; same for Connected. Both are genuine official entry-point previews, not execution. Isolated worktree has no prior reusable baseline; the counts are selections, not passes.

| Input | Focused | Connected | Evidence |
|---|---:|---:|---|
| Garden configure body token | 141 | 232 | `official-focused.json`, `official-connected.json`; blocked false, no escalation |
| Combined configure, Stage draw_state, WeaponContact melee, CombatEffects sync, Altar contract | 208 | 308 | `focused-plan.json`, `connected-plan.json`; blocked false |
| Actual isolated checkout without a reusable cache | — | 315 | `actual-connected-plan.json`; blocked false, not executed |

Compound preview exact tokens: `assets/terrain_m02/experimental/experiment_garden.gd::#configure`, `stage.gd::#draw_state`, `weapon_contact.gd::#melee`, `combat_effects.gd::#sync`, `altar_service.gd`. Repaired ownership uses actual method and declaration domains; broad shared dependencies remain genuine. The initial evidence-recorder attempt generated plans, then hit a JSON serialization error before executing a fixture; `verification.log` preserves it, with corrected recorder `verify.py` and `verification-retry.log`. Neither production source nor assertions were changed.

## Focused source campaign

Predeclared 12 representative owner/interaction fixtures; not the entire 308/315 suite set. Run group `continuity-20261201-110107` on the isolated candidate. Its recorded Git field is the dirty parent `a92f32680acfe0b34a729b2f7db9d736fadafb2e`: the tests ran with the actual repaired tooling/registry before committing them. Runtime raw map SHA-256 `c4996eebb81d1c8dd6f75452c01572d4675f9df78b4d0cf7e78f21b8286baf0e`, engine signature `c24389413de9a4a42d40f7aef290a06710a983d46dae32854861cbce9a110003`, registry file SHA-256 `23c42a8e6e7e29defbdfbec02ba0166531f5c6b5fcc7fa1d808c6f9298cea5fe`, key schema 2 establish the actual inputs (subsequently committed as the repair checkpoint). `fixture-inputs.json` retains raw per-file hashes, exact key input names, run IDs, peer exits and log hashes. Each fixture folder retains the actual generated driver, peer logs, structured result and verdict. The official executor verified positive results; no cache was seeded. Fresh-session read independently recomputed all 66 linked log/result/verdict hashes; all matched.

| Suite | Result | Exact run ID | Suite key | Exit codes |
|---|---|---|---|---|
| experimental_terrain | PASS | `7ee3296a7b1041e4bf90d37475838af6` | `d685de73cf22d238be474755b1a1afbe2d8b267e61f56dbe467af0c48aa4e679` | [0] |
| garden_layout_persistence | PASS | `fa933958fc624f3b98fffb629eec86a0` | `742011f7d7514f8a62a898ad636a353d5158185fb485866359eff0e2e59f46f9` | [0] |
| garden_canopy | PASS | `bc174ccd7abd4100b7aff8e3ff10b6c4` | `fce8d30ab982abbd6a75f7f6d422cb8e982f10d35bf22dcbfe7acb19cdd97cbc` | [0] |
| garden_view_ports | PASS | `60e26f2bc2b945bfb57d7c2807282ff9` | `2fcd34fef3b285d831282ac43ead2cdf485f3523d749b68016e7b3f72647ba3e` | [0] |
| weapon_attack_queue | PASS | `3e37e17a5d0949408fbfd23cfc3fd06f` | `1745276df084c4af0c8c2b7644015cbba2cfc753be7864b3c3e98997c62ce37d` | [0] |
| outgoing_hits | PASS | `ffe0b9e79ed2474a93c3e0a15d07bd72` | `1a8a89ffdf42e857956e43bfc62cf4918825c84ad86d457615e36ff8baaf63db` | [0] |
| combat_effects | PASS | `7ab226e099d344cfa45248440c9d4c1b` | `c138eb04bc81341555833e5a986f1a102cdd0f0c664b74512536767e80b5954a` | [0] |
| world_presentation | PASS | `86b48fa9a06544f2abf3897f686f5382` | `55587cda40a12c8c0ad343cbc66f5eb663d7e2da2d1de30f97488a7522f03e68` | [0] |
| guarded_garden_actions | PASS | `84d8c1fe05c54daf92b898069dc8250c` | `e387e38cc6e9be4979ee2c3359379b6c1d36e40b7660200627d8892769386263` | [0] |
| experimental_terrain_coop | FAIL | `f83b0773e4044c989958eca2d99b45b4` | `ef39ba6c8fc99e48f011fd69f8364e578fd3fcf89df369ea4e5af51293aed717` | [0, 1] |
| combat_readability_coop | PASS | `c184b5812f4a43ffba41fbe12bcb04f6` | `e3231fbf3dbb743ddbdc501aad2742256c8e9db57f6dc5fa89c12af15b7dd6b7` | [0, 0] |
| four_players_coop | PASS | `4bd4d504627c41989beedb229b3b1f86` | `7c9f1dbab501d92c8e9892f7e1d083d3546ee824f63e8b414c3491c56f5f135c` | [0, 0, 0, 0, 0] |

**11/12 passed.** `experimental_terrain_coop` host passed, guest failed: `FAIL: guest guest has matching stable bed transform and no host save access`. This reproduces the exact original assertion at [the compound guest check](../tests/experimental_terrain_coop.gd#L375): independently inspect write authorization, stable bed identity, moved position and yaw before diagnosing it. Do not soften it or conclude that underlying save ownership is broken without separating its conditions. All five four-player fixture processes (host, three guests, overflow) passed.

### Earlier failures and rendered evidence

Terrain integration report and strict logs retained under `Evidence/Validation/continuity-20261201/terrain-prior/` (copies of the original Codex review records). Candidate `a92f326` predecessor worktree and original `bcd81a6`: `terrain-1796094866` and `terrain-coop-1796095062` record the same guest stable-bed assertion. `terrain-1796095125` and `terrain-coop-1796095201` record the Wild Flora host "four contributed parts consumed once" assertion in pair/party before guest registration, including original-main reproduction. Those two original-main replay folders have individual fixture logs, not summary.json. Not rerun in this bounded campaign. `terrain-1796095250` ordinary four-player passes. Actual main rendered Garden and Sable Mire checks, nine matching terrain/layout fingerprints, seven reachable routes, documented 218–479 ms floor construction intervals (not rendered FPS). No current certification of those prior candidate tests on dirty importer inputs.

The [shared flora test](../tests/support/wild_flora_network_case.gd#L113) combines initial quote success and replay refusal. Diagnose these separately (including authorization, quantities and the committed contribution), then recheck both pair and party rather than changing the expected assertion.

ST01 acceptance: `st01/integrated-main` points to `f64f8a4785f4c4068f3be0418bf624ddaf3329f2`; candidate `995982b6cfd0613e1a156053bd5e31f02154770d`. Original failures and guarded-disconnect discrepancy are not erased by successful texture tests. Prior VFX Garden mismatches, Monsoon/first-use stalls, multiplayer frame stalls, long-path renderer, bulk construction, DEV04B session ownership, lower-end hardware and separate-PC/internet remain open. If raw historical evidence is not present locally, mark unavailable instead of reconstructing a pass.

## Separate acceptance layers

| Checkpoint | Source | Packaged | Human desktop | Separate PC |
|---|---|---|---|---|
| Terrain integration | Prior source fixtures and failed cases above | None for this commit | Approved visual review and actual source Garden/Mire smoke | Not tested |
| Validation repair | 116 tooling checks, both previews, 11/12 targeted source | Not exported | Not required for planner; no visual change | Not tested |
| Continuity documentation | Fresh-session read and reference check; no game changes | Not exported | Not a gameplay review | Not tested |
| Playtest archives | See exact source run and input manifest in [release identity](RELEASE_IDENTITY.md) | Exact EXE/record or limitation listed there | Historical manual status, separately recorded | Unverified |

## Fresh-session continuity exercise

An independent context-free reader received only the local worktree path and the instruction to establish continuity from the repo, read-only. It found the actual repair HEAD and primary main state, distinguished the 698 import newline status entries of the isolated worktree from the primary 343 entries, resolved the archive and exact input/binary hashes, and identified Garden configure/placement and weapon-contact/outgoing-hit owners, their compatibility records and retired paths. It found the actual 141/232 official plans and the precise retained compound guest failure, verified all 66 linked hashes, and identified the acceptance queue and approval gates. No gameplay was executed. The exercise exposed the need to resolve evidence paths via the primary worktree, label pre-modern Core and staged weapon references historical, and separate dirty-parent fixture input identity from subsequent committed HEAD; those gaps are corrected. This exercise proves handoff discoverability, not a release verdict.

**Deferred acceptance campaign:** the importer review and retained co-op/flora triage are now complete at source (linked above). Schedule any current-input broad source/packaged refresh only with explicit authority under [Full policy](VALIDATION_WORKFLOW.md). CB-08 is a completed historical promotion, not a new milestone. The restored planner does not by itself make any export or historic save migration eligible. Keep source, packaged, manual and separate-PC evidence distinct.

## Orchard playable prototype — December 4, 2026

[Implementation and evidence record](ORCHARD_IMPLEMENTATION_STATUS.md) identifies the nineteen-kit parent `e9eda06676abf09da765875f8904f4ae95b4d2e3`, source fingerprints, actual failed attempts, final focused runs (`orchard-final-`, `orchard-accept-`, `orchard-exact-`) and the revised 33 gameplay-camera frames `OrchardFixture_20261204_090938`. These are isolated source checks and controlled RTX 5080 rendered captures. No packaged, separate-PC, lower-end performance or human balance/art acceptance. Main and the prior regular-enemy branch were not changed.

The subsequent authorized [local integration](ENEMY_INTEGRATION_STATUS.md) advanced main to the accepted source checkpoint, retained the pre-integration rollback and byte-verified pending-work backup, built the ignored local native DLL, and records the separate main smoke campaign. The preceding development evidence remains historical; no release or migration is authorized by the integration.

## Nameless Bloom playable prototype — December 4, 2026

[Implementation and evidence](NAMELESS_BLOOM_IMPLEMENTATION_STATUS.md) identifies the clean integrated base `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`, the isolated Bloom branch, actual full solo and independent peer/guarded restart runs, and both controlled normal-camera rendered sequences. This is a source prototype requiring owner review, not a package, separate-PC or measured human difficulty acceptance. Primary main and prior branches are unchanged.

## Hollow Matriarch playable prototype — December 4, 2026

[Implementation and evidence](HOLLOW_MATRIARCH_IMPLEMENTATION_STATUS.md) identifies Bloom parent `e6437f925431bda01db7c726067d31e40e72b3f2`, the nursery branch, exact solo, pair, party, guarded restart and Developer Arena fixtures, and ordinary-camera revisions. It also retains the original failed solo escape and four-player brood assertions and their causal findings. Main is still `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`; there is no release or separate-PC evidence.

## Drowned Congregation playable prototype — December 4, 2026

[Implementation and evidence](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md) identifies the exact Matriarch parent `3a52ae8f71bbca3e959bdfc99c30104a84553148` and the isolated Drowned branch. The final `drowned-acceptance-01` runtime campaign passed 24 of 25; the one stale Garden network capability assertion reproduced with identical stderr on the unchanged parent (`drowned-baseline-network-contract`). The fixture-only correction then passed both the contract unit and real pair (`drowned-contract-followup`), leaving all 26 distinct targeted suites with passing evidence. `DrownedGameplayReview05` retains 35 actual-camera frames and exact CPU transition timing; the earlier costly terrain-rebuild and failed compile attempts are preserved. Source, solo rendered, and ordinary independent peer evidence are distinct from unperformed packaged, lower-end, separate-PC and manual balance acceptance. Neither main nor the prior feature checkpoints were advanced, and no collaborator neural behavior or training was changed.

## Orchard arena pass — December 4, 2026

[Implementation and evidence](ORCHARD_ARENA_STATUS.md) identifies Drowned parent `a2e3ca0d9e8bef1331cda47d012d4d0595cb87e8`, exact source hashes, the final `orchard-arena-acceptance-01` campaign (22/22), seven seed mesh-band checks, four real movement escapes and melee contacts, ordinary peer rejoin/fifth refusal, DEV02 and guarded restart. It preserves the earlier tree-footprint failure and the concurrent tooling lock failure (unchanged isolated retest passes), and records certain official previews. `OrchardArenaReview03` retains 38 frames and actual camera readback timings including an unresolved first-use stall. All source and rendered checks used disposable storage; no package, separate-PC, lower-end, human balance or integration acceptance is claimed. Main and preceding branch checkpoints remain unchanged; Bloom and Matriarch environment passes and final Orchard canopy are separate.

The separately requested [contracting Root Wall follow-up](ORCHARD_ARENA_STATUS.md#contracting-root-wall-follow-up) starts at `715159da6d0d7b2dfd3b1cecd95d3fa63adcbcfe`. `orchard-closing-final01` passes all 14 focused suites, including a motionless actor at the far entrance, outward walking/dodge, guest rejoin during and after the wall, real guarded restart while the wall is moving, and ordinary neighboring-boss/movement checks. `OrchardRootWallReview02` retains 46 actual-camera frames; the previous failed guarded assertion is preserved and attributed to damage from the preceding crest, not the push. Source hashes and planner results are in the linked status record. No package or release and no main integration.

## Nameless Bloom arena pass — December 4, 2026

[Implementation and evidence](BLOOM_ARENA_STATUS.md) identifies the exact owner-approved Orchard parent `e3817de9d8c16e1ba419861898c15d5f40707393`, runtime fingerprint, 17/17 focused source suites under `bloom-arena-01`, peer/rejoin/fifth refusal, actual guarded retry/resume, and ordinary practice life-state checks. `BloomArenaReview03` retains 32 actual-camera frames from ordinary gate entry through final victory, including input-driven crossing into a spent ring, cone escape and melee return, visible guardian opening/regrowth, and the final restoration. The earlier two palette trials remain separate. The official previews are unblocked and the three scoped tooling checks pass; neither a broad Full nor packaged, separate-PC, low-end, four-player rendered or human balance campaign was run. Main and the previous feature refs remain unchanged. Matriarch arena remains separate.
