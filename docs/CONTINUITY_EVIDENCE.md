# Continuity evidence index — 2026-12-01

## Walking Orchard texture imports — December 9, 2026

The owner approved the 12 existing Walking Orchard sidecar edits for local integration. Godot 4.7.2 performed a fresh import from the exact sidecars, generated all 12 S3TC/BPTC texture resources, and left the 12 settings byte-identical. The four normal maps use detected normal and roughness processing. Source pixels, GLB, UIDs and gameplay code retain their previous values.

Connected run `20261209-183140-b1d1339b` passed with 1 fresh and 412 fingerprint-verified retained source results. The first run `20261209-180307-c9918840` retained the failure in `maul_attacks_coop`. The unchanged candidate passed its fresh retry. The report and strict fixture logs are in `.godot/validation/runs/20261209-183140-b1d1339b/` in the Orchard integration worktree. `tests/support/orchard_render.gd` rendered 179 frames for each of the lossless reference and compressed candidate at 1100 × 720 with GL Compatibility. Comparison at the ordinary gameplay camera showed no visible loss of canopy detail, root relief or attack readability in the reviewed close, slam, spin and cage frames. The candidate frames and log are in `.godot/orchard-compressed-capture/`. This is source evidence for the texture change. No new Windows package was built.

## Agent skills and baseline recovery — December 9, 2026

The owner authorized a local fast-forward from `2a0f7dbb1113531c698349c40bef6d65d086884e` to `f5b971a78fcaa9eea2d1dfc579269625a05a4104`. The complete history includes the skills implementation `d44ecc9`, the scope reconciliation `7a51caa`, the baseline recovery commits, and the Windows export corrections `b26ad49` and `f5b971a`. All 15 pending main edits remained unstaged and byte-identical. `Mystical Garden v0.5.4.1.exe` retained SHA-256 `6287da86bb6dd1b5e9ea550cfe054316fe6417863571e3d8d4b987d4f7b945e2`.

The accepted evidence lives in the clean `feature/mg-agent-skills` worktree. Connected run `20261209-144544-0ad7bbad` verified 413 source suites on Godot 4.7.2, with one fresh execution and 412 retained results verified by fingerprint. The planner reported zero unmatched scope anchors, and all 121 tooling self-tests passed. Windows VerifyOnly run `b12763c329b04d16bf493d3cc7e7fb43` passed all 129 package checks, the independent catalog and startup checks, and fresh solo, party, and four-peer network evidence. The staged EXE also passed standalone startup. The package excludes development tools, skills, and the generated API cache. The existing verifier rechecked both retained runs immediately before promotion.

The original failure logs are under `.godot/validation/runs/20261209-103617-17e47dd3/`. The final source report is `.godot/validation/runs/20261209-144544-0ad7bbad/report.json`, and `.godot/validation/last-package.json` contains the staged executable and native-library hashes and the package evidence path. These results cover the exact committed implementation in the isolated worktree. The main checkout retains 15 independent edits. The asset checks were structural and headless.

**2026-12-06 Huskwhorl, Cinderbole and Thornweft:** [joint local integration](#huskwhorl-cinderbole-and-thornweft-local-integration--december-6-2026), with [Huskwhorl's original feature evidence](HUSKWHORL_PRESENTATION.md), [Cinderbole's original feature evidence](CINDERBOLE_PRESENTATION.md) and [Thornweft's original feature evidence](THORNWEFT_PRESENTATION.md). Original raw logs and normal-camera captures remain under the respective `Evidence/Validation/*-motion-20261206/` directories. Joint checks and prior isolated visual review are not packaged or release certification.

## Huskwhorl, Cinderbole and Thornweft local integration — December 6, 2026

The owner authorized local integration of the three pending enemy presentation branches. Verified clean main was `6e26a47e9d2549efa77494badad11ad8745c90ab`, the common ancestor of all three exact candidates. No pending main edits, unrelated changes or real saves were incorporated. The previous Wickerthorn/Brambleknot and Nightbloom checkpoints remain in the ancestry.

| Reviewed feature | Exact preserved HEAD |
|---|---|
| Huskwhorl | `cd374a0ba521a976b473ad41daf7377ed0f87e99` |
| Cinderbole | `21d73bef3f886b9f26d9cf023acfabfdb22e75e2` |
| Thornweft | `8c3279cd9234c8b3f99c06c71400774bf455aa3e` |

Rehearsed on `integration/husk-cinder-thorn-20261206` in the separate `EnemyArtIntegration2` worktree. The first merge reconciled Huskwhorl and Cinderbole at `c9813d49996731c501cadf1871e0e8a710073b2b`, then incorporated Thornweft. Shared fixture selection, Stage render branches and hint clocks/pose filtering, network compatibility keys, Enemy Presentation selectors/style reset and model tests retain each accepted feature. Redundant procedural fallback branches removed by either feature stay removed. Test map systems, suite coverage and scope matching were unioned, not overwritten; independent original-to-combined checks found zero missing suite, system or asset-rule coverage and all 59 newly added non-document paths match their respective feature commits. The generated mechanics map was regenerated. No gameplay definition, native decision framework, training output, save format, or reward was changed in reconciliation. Only line endings changed on existing reimport sidecars (zero canonical changes).

The rehearsed 87 changed non-document files have source-content fingerprint `d6b1c2e3a62012722299c7c958e9d81fc519df279ff56d56d9341c01feaeb67d` (sorted relative paths and SHA-256 of raw tested bytes, tab separator, LF between records; file list in `joint-source-manifest.json`). Native DLL SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. Godot 4.7.2; all executable fixtures use self-verifying disposable storage. Raw records: `Evidence/Validation/enemy-art-husk-cinder-thorn-20261206/` alongside the primary checkout.

| Joint rehearsal run ID(s) | Result |
|---|---|
| `joint-huskwhorl_presentation`, `joint-cinderbole_presentation`, `joint-thornweft_presentation` | 3/3 PASS, imported geometry/motion/visual layer and cleanup. |
| `joint-huskwhorl_live`, `joint-cinderbole_live`, `joint-thornweft_live` | 3/3 PASS, ordinary accepted attacks and original rewards. |
| `joint-huskwhorl_live_coop`, `joint-cinderbole_live_coop`, `joint-thornweft_live_coop` | 3/3 PASS, independent localhost processes, real guest presentation and HP. |
| `joint-huskwhorl_suspend`, `joint-cinderbole_suspend`, `joint-thornweft_suspend` | 3/3 PASS, guarded suspension and exactly-once continuation. |
| `joint-enemy_redesign_models`, `joint-network_contract`, `joint-world_snapshot_codec`, `joint-botanical_elites` | 4/4 PASS, shared selection, render identities, contract and encoding. |
| `joint-dev02-lifecycle` | Strict PASS, 128.156 s, including all five private comparison enemies, current styles, replay and actual practice cases, isolation, round rebuild, restart and cleanup. |

All 17 joint focused fixtures passed. The manual renderer script compiles on the combined source. All retained exact scopes matched; the official Focused preview lists 214 selections, 408 registered suites and no escalation, and 83 planner self-tests passed. These plan selections are not a full suite acceptance result. The strict combined Developer lifecycle ran alone, and no validation timeout or assertion change was needed. Rechecked all 87 source hashes after the run with no differences from the fingerprint above.

After successful rehearsal, clean main was fast-forwarded to the exact combined source merge `ed40a8a028d6748aa3c453c877ce508d72fb00bd`. Protected local references: `enemy-art/pre-husk-cinder-thorn-20261206` (previous main) and `enemy-art/accepted-husk-cinder-thorn-20261206` (accepted source), with all three feature branches and earlier tags preserved. Actual-main Godot import completed without errors or canonical sidecar changes. Five additional strict actual-main smoke checks passed: `main-hct-huskwhorl_presentation`, `main-hct-cinderbole_presentation`, `main-hct-thornweft_presentation`, `main-hct-enemy_redesign_models` and `main-hct-network_contract`. The checked-out main tree matched the accepted merge and was clean; this documentation-only follow-up records the actual-main evidence, not a new runtime revision.

The existing first-use and frame-time stalls, terrain validation mismatches, compatibility limitations and deferred cooperative Developer Arena remain outstanding. The original per-feature normal-camera renders are not new combined or four-player rendering measurements. No release build, publication, or push is authorized.

**2026-12-06 Wickerthorn and Brambleknot:** [Wickerthorn authored source and isolated evidence](WICKERTHORN_PRESENTATION.md), [Brambleknot prepared asset, roll and net follow-up](BRAMBLEKNOT_PRESENTATION.md), and [the owner-approved joint local integration](#wickerthorn-and-brambleknot-local-integration--december-6-2026). Actual rendered solo and private Developer Arena samples, including the six-enemy RTX 5080 sample, remain separate from release, lower-end and cooperative graphical performance certification.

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

## Boss arena local integration — December 4, 2026

The owner authorized integration of the current arena changes. Main was clean at `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390` and fast-forwarded without conflicts to the verified `feature/nameless-bloom-arena` checkpoint `7c3894aa0b6686ce10cd1325bbaf035f13e33487`. This includes the intervening Bloom, Matriarch and Drowned boss prototypes, the Orchard environment and inward-moving Root Cage, and the planted Bloom garden. The feature branches were preserved. Local tag `boss-arena/pre-integration-main-20261204` protects the prior main; `boss-arena/accepted-bloom-checkpoint-20261204` protects the accepted runtime. No pending changes required reconciliation. No code changes beyond that exact candidate, native source edits, push, release, migration, or real-save access.

The primary checkout imported the new resources with Godot 4.7.2 and a fresh isolated data root (`.godot/vd/boss-arena-main-import-20261204/import.log`, SHA-256 `d20ed5c774e2634c8a3d629397ab630e2045eb54ffc71cc344fa2d8f7e5ab0c9`). The one rewritten `.import` (Matriarch scream audio) matched its committed normalized Git blob `691a210ac80a43194dc45caa59ec0193e4c1f97b`; only its line endings were normalized. The existing main-build ignored native DLL is unchanged from the prior integration (`cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`); ordinary native gameplay was verified again. The main runtime fingerprint is `6398e15e84ab8a433e6e2fbef285d2d213a9af0d798788c032513d6183461e93` (raw working-tree bytes); Git runtime content matches the exact accepted commit.

Post-integration source smoke: 9/9 passing strict verdicts in the actual main checkout, `.godot/validation/runs/boss-arena-main-smoke-20261204/<fixture>/verdict.json`, all peer exits zero. Run IDs `boss-arena-main-<fixture>-20261204`.

| Fixture | Verdict SHA-256 |
|---|---|
| `content_validation` | `6419173e1a0ab8a2847b186058623912030b5b90a222232db9ce054abe1e10bc` |
| `orchard_arena` | `50d67144e0896af8077b5be8439dba393286ad78d718015988c0f8cf5046aa15` |
| `orchard_live` | `7f30d9ecf6fa644f874f30a782ab9f55280aaaf84fa4187ea15ecf68d5d7d1ef` |
| `bloom_live` | `5181970692abdca9216b9f37c0c0b004255b2bc9e17c6dba930bd202a6164a06` |
| `matriarch_live` | `eafd9f69086e1f7bf2dd261d10d1e7892a9ba5b66d81fb56b04e28b703973fd8` |
| `drowned_live` | `a49181c7dc1d74c85bed0e6d66efbbcddbaca54d4ba4cd5815722f381ea5a896` |
| `enemy_framework_live` | `be94057528b50332826563c85688d1fceb9208970931e915c204df0d2589530e` |
| `bloom_party` (four players, rejoin, fifth refusal) | `5f28b6caef9cff3304c1fd8769c73a8534a49bde76425380ee70a06fd31a658d` |
| `dev02_lifecycle` | `795984d8f0a2c49c9b9a18d34c8a7476a7a064ab8bbb402cee21b02cb1304cb1` |

The prior 17/17 Bloom visual-checkpoint source results and actual-camera evidence remain separately retained. No Full campaign, package, separate-PC or new rendered performance verdict. Outstanding historical failures remain open as recorded in [the risk register](CONTINUITY_QUEUE.md). The subsequent Matriarch environment pass requires explicit approval; it was not begun during integration. The commit containing this entry updates continuity documentation only.

## Hollow Matriarch nursery environment — December 4, 2026

[Implementation and evidence](MATRIARCH_ARENA_STATUS.md) records the exact integrated parent `6d66e6bf708b44fd74e54fbdc4d419a96a8d59b9`, isolated feature, 17/17 final strict source suites under `matriarch-arena-03`, peer and fifth refusal, guarded retry/restart and practice state agreement. The two failed model-fixture iterations (type inference and single-precision .34 m comparison) and failed shader-uniform initialization render are retained separately. The final `MatriarchArenaReview03` contains 35 actual normal-camera frames — ordinary entry, the common approach before/after snap, actual center-gap and row-end walking, and the same region after the scream awakens the additional beds. Exact input/plan/render hashes are in the status record; unblocked planner previews and three scoped tooling checks pass. This is a visual-only projection of the same authored layout, cap, rewards and persistence. No main integration, package, low-end/four-player rendered performance assessment, separate-PC or human balance verdict. Shared boss HUD and first-sighting awakenings are recorded as later design context, not an automatically authorized goal.

## Matriarch arena local integration — December 4, 2026

The owner explicitly authorized local main integration of the completed nursery. Clean main at `6d66e6bf708b44fd74e54fbdc4d419a96a8d59b9` fast-forwarded without conflicts to `f24e23e06711cb9945a13667eabd731cbf1375b9` (`feature/matriarch-arena`, preserved). Local rollback tag `matriarch-arena/pre-integration-main-20261204` and accepted tag `matriarch-arena/accepted-checkpoint-20261204` protect both exact source checkpoints. Prior protected references and native build remain unchanged. No pending development required reconciliation, no real saves were used, and no push, export or release was performed.

Primary checkout Godot 4.7.2 import exited zero without engine errors, from disposable `.godot/vd/matriarch-arena-main-import-20261204/`; `import.log` SHA-256 `c6fbe037654ec6f13e01757bb2fe1e79cd9621ca21d27715904b67a48448233b`. The single regenerated Matriarch scream `.import` entry matched the committed normalized Git blob `691a210ac80a43194dc45caa59ec0193e4c1f97b`; only line endings were restored. The unchanged native DLL hash remains `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. Main runtime fingerprint (raw worktree bytes): `412fec3b4f88b54daf7ac4f4adf5388440b199ba979eed544ed046df95938c42`. Git runtime content matches the accepted feature precisely.

All six focused smoke suites executed on the actual main checkout passed strict verdicts: `.godot/validation/runs/matriarch-arena-main-smoke-20261204/<fixture>/verdict.json`, run IDs `matriarch-arena-main-<fixture>-20261204`.

| Fixture | Verdict SHA-256 |
|---|---|
| `content_validation` | `08c2d942a9185b5373c88d2f94ab6fb48218cfc8fd0f0ad13dc3b4a583b88b7b` |
| `matriarch_model` | `104d2a9824b3de1c4b1674550baceaf0e17d8fc92915947517706d2bc606096e` |
| `matriarch_live` | `0b79caeb9df56b173df166bf480e532ce9177fe96ee6e2fdc1c3b900923a47a7` |
| `matriarch_suspend` | `cdca5802b8fdcc334ce85240a7b1838460aa07f92d303c0481a7ce90c55f55a8` |
| `matriarch_party` (four players, parked rejoin, fifth refusal) | `20e5f36af2de441c3cc8cf8f88eb156744dd33c12860b0c267bca0d5379c877f` |
| `dev02_lifecycle` | `6b8e8803a709d3d983255d51e151a9331b57bfa79ffa8530d51f337843c5442d` |

The 17/17 isolated feature checks and 35-frame visual evidence remain separate. Existing open historical issues, human balance, separate-PC and rendered performance limitations remain unchanged. The integration record is documentation-only after the fast-forward; all four current boss environments are now on local main. Shared boss HUD and awakenings are still awaiting separate authorization.

## Shared boss health and discovery — December 4, 2026

Subsequent explicit owner authorization established isolated `feature/boss-health-hud` from verified clean local main `25521d8719d5f8d4e6fb32ccd6a803f5a40e2ea9`, in `C:/Users/sutte/Documents/Codex/BossHUD`. [Checkpoint evidence](BOSS_HEALTH_HUD_STATUS.md) records exact source and render hashes, all 27 strict final verdicts (19 unit, eight network), earlier attempts and the four distinct meters. The actual ordinary Drowned pair/party fixtures cover guest-first sight, active departure, direct parked rebind restoration, shared life through submergence, defeat and fifth refusal. The guarded independent restart and actual Developer Arena Clear Effects pass. The final normal-camera review contains 20 full, low, initially hidden and resized frames. No real saves, import-setting changes, combat, rewards, collaborator or package/playtest changes. At this isolated feature checkpoint main remained unchanged; the subsequent authorized integration is recorded below. No release is implied. Authored awakening scenes, human art/balance, rendered co-op performance and separate-PC acceptance remain open.

## Boss health HUD local integration — December 4, 2026

The owner explicitly approved local integration. Clean main at `25521d8719d5f8d4e6fb32ccd6a803f5a40e2ea9` fast-forwarded without conflict to the reviewed `f1619df95a3380845165d9ed755501f92f88b5c9` (`feature/boss-health-hud`, preserved). Local rollback tag `boss-health-hud/pre-integration-main-20261204` and accepted tag `boss-health-hud/accepted-checkpoint-20261204` identify the two exact source checkpoints. No pending changes required reconciliation. Prior rollback references, real saves, neural systems and release artifacts remain unchanged.

Actual main Godot 4.7.2 isolated import exited zero without engine errors: `.godot/vd/boss-hud-main-import-20261204/import.log`, SHA-256 `0182a4cc3adf2891b8bab1fabe86450268dfcd23d4bbff4cfcbf0b394b2aaea5`. The single regenerated Matriarch scream import entry matched committed normalized Git blob `691a210ac80a43194dc45caa59ec0193e4c1f97b`; only line endings were restored. Native DLL SHA-256 unchanged `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. Main raw runtime fingerprint (2417 files) `f5100bdd009e2acc451e5354642c503255423b86ee37feb6454f1e1da0b8a854`; Git runtime content matches the accepted feature exactly. Documentation-only records follow the source fast-forward.

All seven focused actual-main smoke suites passed strict verdicts. Records are under `.godot/validation/runs/boss-hud-main-smoke-20261204/<fixture>/verdict.json`, with run IDs `boss-hud-main-<fixture>-20261204` (party run ID uses `drowned-party`).

| Fixture | Strict verdict SHA-256 |
|---|---|
| `boss_health_hud` | `66392fb3efe68fe3635e06fa5158a1bb6e217db6077e76a6b95741569eb13c1a` |
| `content_validation` | `0a51ff163a149c5f6a57982fabb52ad5d73d44628248cc55b612a4a4722d1c0f` |
| `dev02_lifecycle` | `f4704ebff0d5980bd4883873f2b3de433d4e1cbc759fd821cae6bc778166c97a` |
| `drowned_party` | `c22acc17429ca9b0fe54d352f741e4996e2a1278b4b5881e9317c20ec4a4b770` |
| `drowned_suspend` | `8c46ca4975c42cb3dd27e362e7a3e011753389411e6ad8f53a88583bdf7a9348` |
| `player_hud` | `753b22b8f6c3ce80607351cf1c7c11231e0d5e3717279e7dd163bf05b52d130c` |
| `world_snapshot_codec` | `460a9358de089cccb63da2dbc3db4915b82585c718d27eb5c0d0effbf93cc973` |

This integration does not certify a release. The feature's earlier 27 strict suites and three tooling regressions remain separate evidence. Authored awakening scenes and all previously documented historical issues are unchanged. No export, push, migration or separate-PC claim.

## Botanical elite local integration — December 5, 2026

The owner explicitly authorized local integration. Main at `b5f06c67f7607d32f054f4cf0be7c1cdaa50dcc8` fast-forwarded without conflict to `b3d56b44a6d8745f4362484c56689fbec50204ee` (`feature/botanical-elites`, preserved). Local rollback tag `botanical-elites/pre-integration-main-20261205` and accepted tag `botanical-elites/accepted-checkpoint-20261205` retain the exact source checkpoints.

The 61 prior unstaged `.import` status entries did not overlap the accepted source. The 60 paths in the normalized content diff were backed up before the merge and their raw SHA-256 hashes matched after it. The remaining `assets/audio/cues/matriarch_scream.wav.import` was a status-only entry excluded from that diff; its raw bytes were backed up after the nonoverlapping fast-forward. Both the status inventory and backup checks agreed after integration. Backup directory `C:/Users/sutte/Documents/Codex/BotanicalElitesIntegration-20261205` contains the files and `pending-manifest.json` (SHA-256 `3aff4cc8d463abb1aa4a2fa98a05df9b99ab97606e96d7ef9805a3c56d97d2c7`) and `status-only-backup.json` (SHA-256 `91b1fb019ff4f419ec618f557eb204abe6e82f6786d9c2f5f7f4e0542fa93997`). None of the pending files were staged or committed.

The [feature verification](BOTANICAL_ELITES_STATUS.md#focused-verification) retains all targeted successes and the earlier corrected fixture/runtime findings. Actual-main smoke uses disposable save profiles and the established `validation_execution` runner, run ID `botanical-elites-main-smoke-20261205`; strict verdicts are retained under `.godot/validation/runs/botanical-elites-main-smoke-20261205/<fixture>/verdict.json`.

| Fixture | Strict verdict SHA-256 |
|---|---|
| `botanical_elites` | `3fc64df76184f06482414e1f637a31413dd7c43015b0e3e7c9d4c1d2cd55f734` |
| `botanical_elites_coop` | `acf611095c30e0bd58d3148ea54649f3af9ca83f8a79cae77c8c1e40e27f9d0d` |
| `dev02_lifecycle` | `341db41255e2da490b809788467d0c64da8722ed2f5f67d6f5f1c78d92232ea1` |

This integration is source-only. No export, release, migration, push or Neural Arena work. Species-specific deeper-run alternatives remain separate; Pollenveil is explicitly non-damaging.

## Terrain VRAM import cleanup — December 5, 2026

The owner reviewed the pending inventory and authorized verifying/committing the 60 terrain imports and clearing the redundant audio status. Exact accepted asset commit `e6f9905e5452bd8703aedb7e050f4cda5261d83d` based on main `f7a90e7bcda5fd9bc749eef2e6953f93ea8d1bb5`. [Rendered and import results](TEXTURE_IMPORT_REVIEW.md#terrain-scenery-texture-acceptance--2026-12-05) retain all matched captures, texture metrics, clean-cache acceptance and failed existing-cache controls. All 20 active scenery models render correctly; affected mip payloads decrease 77.8%. Source pixels, meshes, IDs, gameplay and real saves are unchanged. The byte-identical audio status entry was cleared without a content commit. Main's previously pending inventory is fully resolved; no unrelated files were included.

Strict main source verdicts under `.godot/validation/runs/terrain-vram-import-main-20261205/` and copied to `Evidence/Validation/terrain-vram-import-20261205/`:

| Fixture | Result | Verdict SHA-256 |
|---|---|---|
| `structure_heart_art` | Pass | `3fe213a3a038b49c40d1b781b21776424e2378c980ac12e20b0aa4d88bd8dc88` |
| `terrain_generation` | Pass | `62adf94f901bceB535af0e04b19a51cd2113831b2d86b4a86e1fe7e24edf919a` |
| `terrain_botanical_art` | Existing preview fixture failure, same on unchanged lossless control | `e7e18d16719c700b1b98927d7ec171862b67ed004d733adDE97a65bd79ae1a42` |

Lossless-control verdict SHA-256 `dc1c67a5f088a587dd7800e2a91f8afdb0ae82a68ddb955cd63cc7fa164b549a`; 1114 identical old mesh-key assertions and matching digests. No fixture changes or release claimed. Existing-cache importer file-access errors remain a separate problem despite the successful fresh import.

## Origin neural framework reconciliation — December 5, 2026

Verified clean local main `e1dc01e86a54cb02d9dc57fb4edecee05e64a030` was 105 commits ahead and three behind fetched `origin/main` (`263addd220d880196b3b1124c76809408ccdf6a3`, PR #2). The isolated `integration/origin-reconcile-20261205` checkout reconciled five conflicts: retained the shared framework abilities and definition assertions, adapted the Arena bridge to use the collaborator's training pace without changing ordinary movement, combined validation scope and regenerated the mechanics map from `tools/test_map.json`. Origin's temporary guest ticket no longer creates a persistent rejoin seat. An independent guest test exposed one additional compatibility issue: the current ordinary session registered a durable departure under the intentionally non-saving Arena, blocking subsequent admission indefinitely. The Arena now excludes that record at the existing departure-capture boundary; ordinary settlement remains unchanged. No changes to models, brain decisions, training datasets, source textures, or ordinary save owners.

Strict disposable source evidence is retained in the reconciliation checkout under `.godot/validation/runs/` (run IDs `origin-reconcile-attempt-01`, `origin-reconcile-network-02`, `origin-reconcile-final-source`). Original attempt: native framework definition contract (7200 ticks), ordinary botanical elite and ordinary host/guest checks passed; the old outgoing-hit speed expectation failed because the approved Arena pace is now distinct. The first guest-relaunch fixture reused a retired world; the revised fresh-world fixture then reproduced the genuine host rejection, "This character's last expedition rewards are still being saved." Final source run: `neural_arena_reconcile`, `neural_arena_reconcile_coop` and `outgoing_hits` all passed strict verdicts. These cover the actual shared native executor, in-memory training spawn, independent speed formula, ordinary-shaped save canaries, actual temporary guest connection, leave and re-admission, and speed/mutation accounting. The registry grows from 400 to 402 with both new checks. Existing historical limitations remain open; no packaged, manual desktop, trained-policy, internet or separate-PC acceptance is implied.

Validation planner: initial concurrent tooling run failed its network-lock exclusion test while independent gameplay fixtures were using the same named lock. A sequential rerun, with no competing gameplay fixtures, passed all 117 tooling tests. Focused preview for the three changed arena/pace implementation paths selects `neural_arena_reconcile` and `outgoing_hits`, both already passed on the reconciled source. No broad Full campaign was requested.

Connected preview passed without scope warnings and adds `neural_arena_reconcile_coop`. Main fast-forwarded to the verified two-parent merge `a014d8230d41b67177850877c455b142148f095d`. Protected local refs: `origin-reconcile/pre-merge-main-20261205` (previous main) and `origin-reconcile/reconciled-checkpoint-20261205` (source merge). Both parents are preserved; main is zero commits behind fetched origin. Final actual-main smoke, with disposable profiles, passed all four strict verdicts; all attempts and final evidence are copied to `Evidence/Validation/origin-reconcile-20261205/` relative to the primary checkout's parent, with final run ID `origin-reconcile-main-smoke-20261205`.

| Actual-main fixture | Strict verdict SHA-256 |
|---|---|
| `botanical_elites_coop` | `a9520f3ec29989c17ddabfbb67e45e7b96533e982508c7df3172a69ba26ab0fd` |
| `neural_arena_reconcile` | `44eaaecdcde069f4223330f087c0a05060761d9c1909a2c0e551c48144818ef6` |
| `neural_arena_reconcile_coop` | `768f68a53a573ac285502bbfa3dbcc6996577473a068fd7e15e5bd09f2deede0` |
| `outgoing_hits` | `8ebce2ed16247b6da229aeade133de897a0c9ce7d63e4d793e56d197279f9c62` |

Main's checkout was clean after testing. This evidence-only follow-up leaves all tested runtime content unchanged and does not publish or package anything.

## Nightbloom model and private presentation lab — December 5, 2026

Owner-approved isolated `feature/nightbloom-presentation` from exact clean `c31d4a7f6a16bb0d70889a0d339a70be561e75c6`. [Implementation, authoring and focused verification](NIGHTBLOOM_PRESENTATION.md) contains the GLB/source identity, importer settings, the existing cast/hazard authority boundary, both style namespaces, all nine strict final verdict hashes and reference captures. The actual 1100×720 GL Compatibility render produced 17 frames, including both accepted lobs, real hit/evade and independently driven root travel. The lab comparison runs in two separate private worlds with the same chosen time, camera and rig; it does not write combat statistics or save state. Previous failing fixture iterations and existing-cache importer errors remain retained. No main merge, no package, no training, no separate-PC or human acceptance claimed.

## Nightbloom local integration — December 6, 2026

The owner explicitly approved local integration and pushing main to origin. Fetched `origin/main` remained `263addd220d880196b3b1124c76809408ccdf6a3`; it is an ancestor of the accepted feature. Verified clean main `c31d4a7f6a16bb0d70889a0d339a70be561e75c6` fast-forwarded to exact feature source `d31a76d6ca071147fc37c18f8472be70b32d6dd9`. Local recovery references `nightbloom-presentation/pre-integration-main-20261206` and `nightbloom-presentation/accepted-checkpoint-20261206` preserve both states. No unrelated pending work existed. Binary source assets matched exactly; text imports and shaders matched after Windows line-ending normalization. Copied only the eight absent generated Nightbloom cache artifacts from the verified fresh feature import and checked each SHA-256. No pre-existing caches or tracked import settings were changed; native DLL remained `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`.

Final actual-main disposable source smoke run ID `nightbloom-main-smoke-20261206`, raw evidence archived in `Evidence/Validation/nightbloom-presentation-20261205/nightbloom-main-smoke-20261206/` relative to the primary checkout's parent. All three strict verdicts passed with no engine errors.

| Fixture | Verdict SHA-256 |
|---|---|
| `dev02_lifecycle` | `5f5e3eacdc785a88eb867804d1c25ab8d917b6848226b5fbbf27ef4190f8bda2` |
| `nightbloom_live_coop` | `dbc78b8204306c368497e09802e59462f410d75b503dcf7218b49994bc831e2c` |
| `nightbloom_presentation` | `fb891cee7f6b058e1eb08171894fa08a191c6ce5074ca48ca096b49432140493` |

The actual main checkout was clean at the source checkpoint. The accompanying documentation-only integration commit leaves tested runtime content unchanged. Main publication is authorized; inspect live Git refs for exact sync. No release export, save migration, or training was performed and previous acceptance limitations remain open.

## Orchard combat motion — December 6, 2026

Isolated `feature/orchard-combat-motion` from verified clean main/origin `21baa7f678259c19ebb823793e160f90a928ce8e`. The [motion record](ORCHARD_COMBAT_MOTION.md) identifies the source GLB, imports and runtime SHA-256 values, exact scoped planner evidence, six final verdict hashes plus the previous eleven-suite compatibility pass. Source results and raw logs: `Evidence/Validation/orchard-combat-motion-20261206/`. The final actual ordinary-camera pass `OrchardMotionReview03` has 179 frames and sampled review animations; no packaged, separate-PC or cooperative rendered acceptance. Main remains untouched; visual review and approval precede integration.

## Orchard combat motion local integration — December 6, 2026

The owner approved the reviewed motion and requested local integration. Verified clean main `21baa7f678259c19ebb823793e160f90a928ce8e` fast-forwarded to exact accepted feature `f64deae733af75139c5926a3f77789a43e22b08b`. Preserved feature and local recovery tags `orchard-combat-motion/pre-integration-main-20261206` and `orchard-combat-motion/accepted-checkpoint-20261206`. No unrelated pending work existed. The 13 tracked import settings matched the reviewed source after Windows line-ending normalization. Copied only the 26 absent new generated model/texture cache artifacts and verified each SHA-256 against the feature checkout; existing caches and real saves were not modified.

Actual-main disposable smoke run `orchard-motion-main-smoke-20261206` passed all four strict verdicts; raw evidence archived under `Evidence/Validation/orchard-combat-motion-20261206/orchard-motion-main-smoke-20261206/` relative to the primary project parent.

| Fixture | Verdict SHA-256 |
|---|---|
| `orchard_model` | `9dfca3792e6b8cf9eefcc7ab50fb326252a15f27bba2cf9efaf65a213ad7eb89` |
| `orchard_live` | `393e6016f337dfd9353917823f2318cfc2d99bd5e1fc2326d5b3d74c0d58aa29` |
| `orchard_arena` | `b2671c6ed5599eea5ff964673fa42ad74569173fcf2c0f3f2dde40bcb322022d` |
| `orchard_coop` | `7fec210d15c5c113cc1256875b248670444c378aebfad717e217d501b60ec0b3` |

The main checkout was clean after the smoke run. The documentation-only integration successor records this acceptance and does not change tested runtime content. Origin main remains at the pre-integration commit. No push or export; all previously recorded performance and compatibility limitations remain open.

## Wickerthorn and Brambleknot local integration — December 6, 2026

The owner explicitly approved integrating both enemies locally. Original clean main `c8dd87ac03f669f3ccaa4c52ba41ee7ce505cf06`, preserved accepted features `feature/wickerthorn-presentation` at `38ac36f8dd923c88bff5f5a7b1e772b925572e15` and `feature/brambleknot-presentation` at `7cd25cc98f7c637a56a80b215463408cf9299a8d` (including the approved compact leap and midair opening). Both descend from the same main. In isolated `integration/wicker-bramble-20261206`, start from Brambleknot's accepted tip and merge Wickerthorn with both parents retained. Fifteen overlap paths, ten textual conflicts: retain independent bramble and wicker pose-only skips, exact captured wind-up/binding, both imported body identities and per-instance tests; combine both validation owners and normalize their separate fragments before the existing Orchard projection; regenerate the mechanics map from the combined registry. No authored source assets, mechanics, save or native brain contracts were replaced; both runtime asset directories match the approved tips exactly. Fresh isolated Godot import passed.

The live `rootbound` captured roll and `thornmaw` perch/ground attack remain authoritative. The net launch and longer brake remain a visual-only exhibition — no new attack or balance decision was made. All original source/model/motion evidence is retained in the linked feature reports. This is local integration only, not release, publication, independent four-player rendered or separate-PC certification.

An initial mechanics-map generation overlapped the fresh editor import and saw a temporary `assets/structures/archive/buried-relief.png.import12664180.tmp` disappear during fingerprinting. The plan generation was restarted only after the clean import completed; no source or expected test results were altered to suppress that tooling failure.

Joint isolated rehearsal: all twelve strict verdicts passed, including ordinary independent host/guest pairs for each species and the scaled elite, actual guarded restart, combined model identity, developer lifecycle and both network capabilities. The changed-path union matches the two accepted tips (66 paths). Regenerated map and all 83 planner self-tests passed. The native DLL is byte-identical to main (`cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`). The fresh import touched 740 sidecar stat entries; all canonical contents matched the staged trees and were index-refreshed only. Archive: `Evidence/Validation/wicker-bramble-integration-20261206/`.

| Fixture | Run ID | Strict verdict SHA-256 |
|---|---|---|
| botanical_elites_coop | wicker-bramble-rehearsal-botanical_elites_coop | 891a13f6cb5f94a2d7bc443f8d7219ae4ceae500d998b175dbab6b0cc82c6170 |
| brambleknot_live_coop | wicker-bramble-rehearsal-brambleknot_live_coop | 16c8f94fec8b7b548f00d83b3d587b1e1d68fc5003839f6ce68383574b5334b9 |
| brambleknot_live | wicker-bramble-rehearsal-brambleknot_live | 6660dae23c8377161f484b5cf953417229c3c7a7ef3b94a845d8ef2547720556 |
| brambleknot_presentation | wicker-bramble-rehearsal-brambleknot_presentation | 4531c20c22b97cdd38326da743b9ce56eedaf8ae5744ac54a2c82397fc079b9d |
| brambleknot_suspend | wicker-bramble-rehearsal-brambleknot_suspend | 160fbc57c78ddbf5ac28fb8b4d6b6072e2b28c888ad0ded9415e6d70718efa58 |
| dev02_lifecycle | wicker-bramble-rehearsal-dev02_lifecycle | 7b14c4f61a3ed41ac3b3cdec5e119e0f04f1cc30dc53632d3479ff413cc47d6e |
| network_contract | wicker-bramble-rehearsal-network_contract | 4bfab0ef3d384ca4190bfd9d31bad556ea40af80b0f8ada48fd5a6cd55b50b44 |
| wickerthorn_live_coop | wicker-bramble-rehearsal-wickerthorn_live_coop | 632c6985ca65ddd4e678aafbb70e59fe1c0bdad6b7a7cc8b74d8d0a5b961254b |
| wickerthorn_live | wicker-bramble-rehearsal-wickerthorn_live | da8dbea1c1169da4db3c0c437e2d7169a03ada3b5cfb28a897d70edae6a4fec9 |
| wickerthorn_presentation | wicker-bramble-rehearsal-wickerthorn_presentation | 1ca9e4fb4fb66e6ae56f74079764135a57678daa4a8c843dbc14157fe25ecdf2 |
| wickerthorn_suspend | wicker-bramble-rehearsal-wickerthorn_suspend | 5e4ab59c432faa99664bb910b7c5c25cf33925f11c7f49250e7c425ed8916a69 |
| enemy_redesign_models | wicker-bramble-rehearsal-enemy_redesign_models | 728d6ee8badd8df9f3017c22247fed7a832e2a2c9e1d0956a9e5d825ad40550c |

The targeted exact-scope normalization audit passed for the combined Stage, attack projection, combat-effects and dispatcher scopes. Final official Focused preview: unblocked, 231 selected of 405 registered suites, no reusable evidence in the clean rehearsal. The archived `plan-preview.json` SHA-256 is `67eb544ff1f64722266da81357c7d6138552b4e783823be2d2f69bb408716277`. This broad shared-input selection is not a passing full campaign; the twelve joint tests above and five actual-main smoke checks below constitute acceptance for this local integration.

Clean main fast-forwarded to the exact integrated source checkpoint `a907c1622cd16ac109877f881bba8924aa9d8bf4`. Local recovery tags `enemy-art/pre-integration-main-20261206` and `enemy-art/accepted-checkpoint-20261206` point to the original main and verified merge respectively. Both feature refs preserved. All 18 new model/texture import cache artifacts were absent in main and copied from the verified rehearsal; every SHA-256 matched, no existing cache overwritten. Main native DLL and prior assets remain unchanged. No real save files used.

All five actual-main disposable smoke verdicts passed without engine issues, archived alongside the rehearsal.

| Fixture | Run ID | Strict verdict SHA-256 |
|---|---|---|
| brambleknot_live | wicker-bramble-main-brambleknot_live | 4fb19d716e0b8dfa4f46cb92d74e8d6c2754c5edd3d8a84028cc40a16527f7e0 |
| brambleknot_presentation | wicker-bramble-main-brambleknot_presentation | 92c093f0dfaa17ea3794b98e7fd8cd1ecc489131808226acb2ddb591680fa853 |
| network_contract | wicker-bramble-main-network_contract | 5690493f619e87c03abcee886a1dbca7dd4f3a885d107cb52f49c0551d4a7272 |
| wickerthorn_live | wicker-bramble-main-wickerthorn_live | f7e47a988305968f0f3b9fd4478cf0545029d199bb9f12d9d3188749888a7e9a |
| wickerthorn_presentation | wicker-bramble-main-wickerthorn_presentation | b0c7e4beb66df13d5a8971881f66fd4ea07c34fcd0ae55660be1716e1b040bfb |

Actual main was clean after verification. This documentation-only successor records acceptance without changing tested runtime inputs. No push, release, migration or training. Previous performance and compatibility limitations remain open.
