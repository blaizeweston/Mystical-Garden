# Thornweft — Raised Crown model and runner presentation

## Living weave · December 15, 2026

Review branch `feature/thornweft-living-weave` from local main `098ee594b4781bcc05e3e3033bcbff24b982ad56`. The material, base geometry, UVs, three texture images and 13,542 triangles match the earlier runtime asset. [Blender authoring](../tools/author_thornweft_motion.py) keeps all six channel names. The two crown keys now hinge and twist above the root belt. The mantle lifts and gathers the tips on the draw, then drops as the crown whips over and springs back. The fully extended center tip and scaled heading calibration are unchanged.

- [Pose](../thornweft_presentation.gd) comes from the captured phase and progress. At warning progress 0.85, maximum upper-crown displacement in local model space rose from about 0.048 m to 0.586 m. The former 0.040 m jump into the hold is below measurement precision (0.0001 m). See the previous and current `Measure.console` files.
- [Two winding shoots](../thornweft_runner_visual.gd) share one reusable mesh. Their joint rings meet around turns. Fixed stations on the committed path keep hooks from sliding as they open behind the front. The harmless retreat darkens and folds them toward the stem. The original warning, moving contact, settled hazard, sight checks and authoritative path remain in their existing owners. No extra actors, collisions, clocks or random rolls.
- The private preview uses a one-second warning. The filmed practice casts had 1,323 ms of warning remaining at the start of each clip. Both use the existing 900 ms advance, two-second hold and 650 ms harmless return. Use **F4 → Enemy Presentation → Thornweft** in the Developer Testing Arena. Pause or step Straight, Arc and Wave, or use **Enemies** for live combat.

### Reproduction and review

Under `Incoming_Models/Enemies/Thornweft/` the untouched intake is `Thornweft.glb` and the previous footage is in `Animation Review/`. New local material lives under `Motion Study 02/`.

- `Canes/Thornweft.blend` SHA-256 `5121a499327bc6cee6ae5e730d2c0ebd9e1b691d0f26ec67c4d6bedb017ccc02`. The derived `assets/enemies/thornweft_presentation/thornweft_review.glb` is 13,691,968 bytes, SHA-256 `b9cbff8786f67ec6ce39806512a81aabc3a5f96b8d27237c2e7ceb303f0aa552`. Blender 5.2.3 reproduced the previous runtime file before reauthoring. See `Canes/compare.log`. A clean Godot 4.7.2 import supersedes an incremental import with MD5 errors. No unrelated import edits are included.
- `Thornweft-Comparison.mp4` pairs previous and revised motion. `Thornweft-Motion.mp4` shows the crown and captured footprint together. `Thornweft-Testing-Arena.mp4` shows three scripted practice releases. `Wilds/` contains the ordinary floor 7 captures. At 1100 × 720 the outer warning still does most of the work in foliage. Fine barbs read best in close-up.
- `Survey.console` records 1,440 advancing and retracting samples over three paths in both orientations. Maximum draw size was 2,460 vertices. All 578,800 sampled points were within the 0.56 m path radius. The [fixture](../tests/thornweft_presentation.gd) also checks crown direction, phase continuity, sampled geometry, retraction, seek and reuse.
- The footage is stepped. Capture logs contain long initial intervals, including 12,542 ms in practice and 9,059 ms in the Wilds, during concurrent checks. They do not establish real-time frame rates or isolate the cause. See `Testing-Arena.console` and `Wilds.console`. No packaged, remote-PC or performance sign-off.

## Original integration · December 6, 2026

**Subsequent owner-approved integration:** see [joint local integration](CONTINUITY_EVIDENCE.md#huskwhorl-cinderbole-and-thornweft-local-integration--december-6-2026). The original isolated review record below describes its own inputs.

2026-12-06 · isolated `feature/thornweft-presentation` from verified clean main `6e26a47e9d2549efa77494badad11ad8745c90ab`. The approved owner handoff is the Thornweft Animation and Runner Handoff in the asset review intake. This is a review candidate, not an integrated or released checkpoint. The independent Huskwhorl and Cinderbole candidates were not incorporated.

## Asset preparation

The original `Thornweft.glb` remains untouched in `MysticalGarden_AssetReview/Incoming_Models/Enemies/Thornweft/` (SHA-256 `d7ba6042ccfdbb2ae00e43e86ab7470e529e8177ffb5128ddece9676058acb78`). Blender 5.2.3 measured one connected source surface, 17,444 source vertices before export, 13,542 triangles, one material, and three embedded 2048² texture maps. No topology reduction or disconnected runner islands were introduced. The [reproducible authoring script](../tools/author_thornweft_motion.py) creates six smooth local morphs on that same surface, preserving UVs and the recognizable crown, mantle and the three ground runners.

The editable `Thornweft Motion Study.blend` is next to the intake source with the keyframed anticipation, release, hold and curl timeline. SHA-256: `b77a5997d40d56a38ac5293ecb0f21d8e5de3c1ac1bf6c4af294819a42983f68`. Its derived neutral runtime GLB is `assets/enemies/thornweft_presentation/thornweft_review.glb`, 13,562,456 bytes, SHA-256 `8a7067433789fe6891008eb5c8be8d9a595039c57a295848a28192bcbb053671`. The neutral authored dimensions are about 1.71 × 1.45 × 1.16 m before the existing Stage actor scale; the root is centered and grounded. Import verifies one surface and all 13,542 triangles.

| Morph | Presentation |
|---|---|
| MantleLift | Raises the front bark over the opening without displacing the ground support. |
| Gather | Pulls the compact runner tips in during the committed warning. |
| Reach | Straightens the central grounded tip into the captured path. |
| Curl | Curls the short tips back through the safe retraction. |
| CrownLeft / CrownRight | Small alternating delayed crown flex during gait and restrained idle motion. |

The three source textures are shared by all instances; each actor owns only its local morph values and tint material. The live root/HP, actor scaling, collision and reward are unchanged. The initial bright bark was darkened after normal-camera review, leaving the pale tips readable. The neutral GLB intentionally omits a second autonomous animation clock.

## Existing encounter owns the path

The existing `spore_widow_web` capture and `mob_sim/abilities/runner_path.gd` still choose, validate and advance a single straight, arc or wave (3.7 m authored longitudinal length, 0.56 m capsule radius). No change to the attack table, accepted path, phase timings, collision, damage, attribution, target rules, movement, rewards, pattern cycle, or serialization schema. The release advances for 900 ms; the exact settled path remains hazardous for 2,000 ms; retraction lasts 650 ms and admits no contact. Any earlier player damage receipts, accepted settled global pulse and canonical pending transactions remain with the existing authority. There is no decorative independent damage pulse.

`enemy_attack.gd` projects the exact captured points, total accepted warning duration and cosmetic progress. `enemy_runner_paths.gd` derives phase progress from the existing hazard timestamps. `boss_encounters.gd` allows a released pose only for the original living caster still at the captured source; a moving/dead/replaced body never drags the committed ground path. `thornweft_presentation.gd` aligns the central morphology to the first crossing of the captured curve at its measured 0.75885 m local tip radius, including the existing model scale. The test confirms the authored tip in the imported mesh and the join for three patterns at 0.73, 1.0 and 1.45 visual scale. The actor may legitimately walk away during the hold; the root remains planted, not stretched to a moving body.

`thornweft_runner_visual.gd` creates one reusable, opaque six-sided tapered bark surface per visible released hint. Short hooked, pale-tipped branches remain on the admitted capsule chain, not a newly generated damaging area. The true front follows the exact sliced path, not a guessed endpoint. The warning retains the full boundary, the leading cap follows the advancing front, the settled boundary remains visible, and the shortened low, darker retraction loses the danger outline. Danger marks are depth-independent only within the already clipped current-sight geometry so foliage cannot hide a dangerous lane. Bark remains depth-tested. A stale floor's runner hints are rejected instead of attaching to a newer actor. All layers retire with the existing effect owner and reset lifecycle.

## Private visual testing

Launch an authorized Developer Garden, enter Testing Arena, open the Workbench (F4), select **Enemy Presentation → Thornweft**. Choose Idle, Straight runner, Arc runner or Wave runner. Both private worlds read the actual mesh and the same path/mark generators, and support repeat, pause, stepping, backward seeking and independent camera framing. The imported bark and bounded geometric path are not a separately tunable particle or shader preset. For actual combat, spawn Thornweft through the Enemies page and allow movement/attacks; the existing straight/arc/wave cycle plays on accepted releases. No Neural Arena/training or developer session changes.

## Rendered review and performance

The final normal-camera capture sets are `practice-confirmed/`, `wilds-confirmed/` (a generated opening) and `foliage-confirmed/` (the original dense generated seed) in the established Thornweft evidence directory. Each contains warning, +230 ms front, +600 ms advance, +1,100 ms hold and +3,100 ms safe retract for all three patterns. The practice capture includes rest and complete cleanup. The three review sheets are crops from those full 1100 × 720 rendered frames, not close-up simulated camera views. The sampled GIFs are sequences of phase frames, not realtime recordings.

- Godot 4.7.2 Compatibility, RTX 5080, 1100 × 720, requested 120 FPS cap; observed warmed capture p95 around 16.6–16.9 ms (small 3–10-frame batches, including frame pacing and test-side work). Practice total visible primitive counts approximately 1.167–1.169 million; open generated terrain 2.086–2.311 million; dense foliage 3.069–3.393 million. These are scene totals, not isolated enemy GPU timings.
- First capture intervals were 10,620 ms in the practice run and 2,454 / 2,131 ms in the two ordinary runs (cold startup and concurrent fixture/plan activity); first-contact intervals reached 293 / 45 / 38 ms, and the dense wave warning showed a 97 ms interval. Preserve these spikes; attribution is not established. No lower-end, uncapped, four-player graphical or release performance certification.
- One instance uses the full 13.5k-triangle source and six morphs; one released path uses a single bounded mesh with fewer than 3,000 submitted vertices in the focused fixture, no extra colliders, no individual thorn nodes or particle emitters. The retained 2K maps are a candidate for a dedicated texture/LOD optimization review if dense group tests warrant it.
- Initial dense foliage capture showed the prior boundary hidden; the final dense reproduction has the authoritative mark visible through canopy. The physical bramble can still be occluded by the canopy, intentionally. Evaluate the body silhouette and art scale in human play before approval.

## Verification

All fixtures use self-verifying disposable storage. Raw execution records and all prior attempts remain in `.godot/validation/executions/` and `.godot/validation/runs/`; the mirrored archive is `Evidence/Validation/thornweft-motion-20261206/`, alongside the primary checkout. Final source run IDs:

Final non-document changed-file SHA-256 manifest: `b22eb364e37e4da0b222f95100e6b26a363b7640b2ac30e1fa17cad87c5cf71f` (sorted path, tab, SHA-256 of raw tested bytes; LF separators; full file rows in `thorn-source-manifest.json`). Native dependency SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. The extra guest mesh assertions were added after the original pair check and independently passed on the final fixture.

| Run | Result and coverage |
|---|---|
| `thorn-presentation-final-02` | PASS: exact imported connected morph mesh, tip calibration, all three path shapes, no early growth, bounded sight geometry, harmless shrink, 120 repeat samples and cleanup. |
| `thorn-live-final` | PASS: ordinary generated encounter, no pre-release damage, near/front/settled recipient semantics, three patterns, exact retirement and stable trophy. |
| `thorn-coop-render-assertions` | PASS host and guest: original committed trace, actual imported body and advancing/settled geometry, exact HP, receipt deduplication, safe retract and cleanup. Earlier `thorn-coop-final` passed its original state assertions. |
| `thorn-suspend-final` | PASS: exact path, guarded rollback and immutable front/settled receipts across independent restarts. |
| `thorn-models-final` | PASS: nineteen model identities, neutral pose and reuse. |
| `thorn-network-final` | PASS: existing RPC/compatibility contract. |
| `thorn-snapshot-final` | PASS: world snapshot encoding/decoding and validation. |
| `thorn-elites-final` | PASS: existing botanical elite selection and scaling. |
| `thorn-framework-final` | PASS: current shared enemy definitions, legal actions, handlers and 7,200 ticks of native/reference parity; no framework implementation changed. |
| `thorn-dev02-isolated` | **Strict PASS**, 128.563 s, on committed implementation `ff0be8b605345e49b6620cb138ed6ff54cbf4cfe`: authorized arena, actual Thornweft combat fixture, two private same-frame scenes and replay, disjoint storage, build/reset/restart/extraction. No timeout or unexpected engine errors. |
| `thorn-dev02-final` | Assertions printed PASS, but **runner FAIL:** process timed out (156.375 s) while concurrent fixtures/planner were running. Not counted as a strict pass. The earlier intermediate `thorn-dev02-01` passed in 134.344 s. The exact-source independent repeat above passed without a timeout adjustment or assertion change. |
| `thorn-planner-selftest.txt` | 83 passed; exact ownership scopes reconciled without removing existing coverage. |

The official Focused preview on the three changed presentation inputs selected 222 of 406 registered suites on this fresh worktree (no reusable cache). All retained scoped matches resolved; `plan-preview.json` is the plan, not an executed suite result. Only the named relevant focused fixtures and representative co-op/suspend checks were run; no broad historical or release campaign is claimed.

The first local presentation fixture exposed two type-inference errors in the new thorn-tip loop; the first render invocation exposed a type-inference error in the capture helper. Both are retained as failed attempts, corrected and rerun. No legacy assertion was weakened. An editor import emitted Windows safe-save/editor-layout warnings in the restricted environment but completed the import; all runtime fixtures and captured final renderer runs have no unexpected engine errors. The established historical performance, renderer, terrain-validation, multiplayer reliability and cooperative developer arena limitations remain independent. No real saves, source GLB, enemy IDs, native framework, decision-making or protected main refs were modified.
