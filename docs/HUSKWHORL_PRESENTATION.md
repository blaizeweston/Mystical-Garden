# Huskwhorl — articulated split-seed motion

## Outward cut · December 14

The owner approved the vertical-axis flight from Motion Study 03 and the lengthwise roll from Motion Study 04. The existing 3,674-triangle model, source textures, three pivots and four sockets are unchanged. [The runtime sampler](../huskwhorl_presentation.gd) fits the two different crescents directly from their tip midpoints and upright axes. The original Blender study and its inward-facing `huskwhorl_calibration.json` remain historical preparation assets.

- **Flight and landing.** The crescents cant in opposite directions around the upright seed. A captured drop gathers them in the air. Only an admitted landing plants the seed at the actual ground position. A short shell lag retains the approach direction.
- **Shell ring.** The locked warning rolls each crescent around its own long axis with a slight stagger. The bright edges face outward at release. The approved dimensions are in world metres so elite scale cannot enlarge the attack. Recovery decelerates the cut and turns the blades back. Once the grounded flag clears, the hub rises ahead of the lower tip.
- **Cost.** One indexed surface per actor connects the moving sockets. The same 200 triangles share 110 positions instead of submitting 600 vertices per frame. Only the position buffer streams during ordinary playback. The off style clears that surface. No additional actor, collision shape, particle emitter, texture or network field.
- **Review.** Developer Garden → Testing Arena → Workbench → Enemy Presentation → Huskwhorl. Choose Vertical-axis flight, Outward roll and low spin, or the full cycle. The exhibit is seekable. Use a live spawn for the actual landing admission and eight-lobed damage check.

Under `Incoming_Models/Enemies/Huskwhorl/Motion Study 04/`, see `Huskwhorl-Godot-Motion.mp4` for the shared exhibit rig, `Huskwhorl-Testing-Arena.mp4` for the live scripted practice encounter, and `Wilds/` and `Mire/` for ordinary floor 7 renders. The Grove canopy partly hides one crescent. The Mire crossing shows both. The flat-floor probe (`RuntimeCheckB.console`) sampled 1,009 poses each at 0.73×, 1× and 1.5×. After correcting lift clearance, all pieces stayed above ground. Full sweep radii were 1.073–1.897 m. See [continuity](CONTINUITY.md) for fixture evidence.

In `BenchB.console`, two alternating pairs of old and new six-actor samples used 60 warmup and 240 recorded frames per mode on the RTX 5080. Median pose submission time across the six actors fell from 390–427 to 169–179 µs capped, 392–395 to 168–173 µs uncapped. The revised samples had capped frame p95 of 8.48–8.51 ms with a 20.16 ms peak, uncapped p95 of 11.47–12.02 ms with a 12.71 ms peak. This small scene ran alongside other checks. It cannot establish a gameplay FPS improvement.

## Original integration · December 6

**Subsequent owner-approved integration:** see [joint local integration](CONTINUITY_EVIDENCE.md#huskwhorl-cinderbole-and-thornweft-local-integration--december-6-2026). The original isolated review record below describes its own inputs.

2026-12-06 · Isolated `feature/huskwhorl-presentation`, from local main `6e26a47e9d2549efa77494badad11ad8745c90ab`. The owner approved the downloaded teal concept and supplied the animation handoff. This is a presentation candidate for review, not a merge, release, or change to the enemy's mechanics.

## Incoming asset and editable source

Originals remain unchanged in `MysticalGarden_AssetReview/Incoming_Models/Enemies/Huskwhorl/`. Original `Huskwhorl.glb` SHA-256 `dcfd6e83599af470d420aa9fdc810112d5cd7672bd9df8e7beef88142d809dff`. The source is 3,674 triangles, one material and three 2048² texture maps. [The repeatable Blender preparation](../tools/author_huskwhorl_motion.py) identifies component connectivity across coincident UV-split vertices without welding or decimation. The three independently pivoted meshes preserve the original UVs: seed 686 triangles, shell A 1,522, shell B 1,466. The editable `Huskwhorl Motion Study.blend` has separate pivot transforms, attached seam/inner-shell sockets and labeled motion review; it accompanies the original in the intake folder. No baked movement trajectory controls runtime gameplay.

The derived `huskwhorl_review.glb` (8,167,068 bytes, SHA-256 `0e8c062baef4e56af5faec8b7da0a9d7e734e2021e183a21b348d5fb39e8dec8`) and exact ring fit `huskwhorl_calibration.json` (SHA-256 `68f8d75685524ccaaf1af70061f4a915ddf30de5ff38e3d20ced813a1c337b42`) live under `assets/enemies/huskwhorl_presentation/`. The extracted shared original textures retain lossless import pending a separately reviewed compression pass; no external sources were added. Each actor owns only its local materials, a small dynamic 200-triangle tendril mesh and three imported meshes, with geometry and source textures shared. No particle simulation or new physics actors. This is an asset/instance count, not an FPS benchmark.

## Live presentation and ownership

| Phase | Actual owner / presentation |
|---|---|
| Flight | Existing native certified airborne body; staggered, banked shells orbit the raised seed, strands attach at four imported sockets. |
| Drop | Existing dry `wasp_skirmish` locked mark and windup; gather above ground, snap the seed to the accepted point, shells visually settle with short bounded lag. Only its confirmed release shows a teal contact accent. |
| Grounded pause | Existing stationary follow-up sequence; seed sits on the ground using actual imported mesh support. |
| Ring | Existing `huskwhorl_shell_ring` warning and accepted eight overlapping circles. Shells spread, spin low, decelerate and retract; strands tighten. Full-extension shell vertices measure 1.073–1.897 m from center at .73, 1 and 1.5 visual scales. The actual common continuous band is approximately 1.045–1.91 m; the visible true scalloped warning still reaches 2.35 m and retains its safe center. |
| Reprise | Existing grounded state ends; art lifts when that authoritative flag clears. |

`huskwhorl_presentation.gd` samples immutable visual resources from the current body, captured warning and actual recovery. `enemy_framework_abilities.gd` only records presentation data after an accepted release. `enemy_motion_fields.gd` projects an identity-bound, deadline-limited `husk_pose` in the existing attack-hint snapshot; it is never a hazard or damage event. Stage consumes it for host and guest. Displaced/dead bodies, stale floor details and expired recovery cannot project this cue. Older suspended records without visual metadata safely show the grounded idle pose; the captured attack, stationary rule and timing remain authoritative. A matching content handshake advertises the new presentation capability. Catalog ID `wasp`, dry landing, movement admission, single-contact overlap damage, cooldowns, sequence, elite scaling, trophy and reward mapping are unchanged. Neural Arena, native brain, training and real saves have not been modified.

## Developer review

Enter Developer Garden → Testing Arena → Workbench → **Enemy Presentation** → Huskwhorl. Choose staggered orbit, gather/drop/pause, low shell ring or full cycle. Both worlds use the same private clock, model and camera; Play, Pause, backward/forward stepping, Repeat and existing additive style discovery work as before. The selected view can adjust the seed/strand tint, width and emission using supported shader style properties, or turn the teal layer off. There is no separate particle style consumer for this species. Ordinary combat testing is separate: spawn actual Huskwhorl and dodge the marked drop, enter the clear ring center or stand in the scalloped band to test the real impact.

## Verification and review evidence

Use `Evidence/Validation/huskwhorl-motion-20261206/` relative to the primary checkout's parent, or the isolated worktree's `.godot/validation/` runs named below. Render evidence is in the owner's review workspace `HuskwhorlMotionReview/`. Actual desktop renderer: Godot 4.7.2, GL Compatibility, RTX 5080, 1100×720, 120 FPS cap. The captured practice and ordinary encounters show the real model, locked warning, release and committed shell ring; screenshots are not a performance benchmark or separate-PC check.

The generated Grove floor showed the genuine combat under dense canopy; the Sable Mire floor 7 additionally supplied a wetland visual sample: actual air admission accepted `(-18.27627, 0, 1.977252)` with a dry observer at `(-15.50499, 0, .377252)`. This is a fixture-positioned visual sample on the actual generated floor, not a claim of a new flight path. The DEV02 air-navigation fixture independently moves the existing native body across both low rubble and water, rejects a submerged landing, then certifies a dry drop and the separate ring. The practice and Mire captured frames are assembled into sampled-motion GIFs (not real-time recordings); the stills preserve the true gameplay camera and fog.

Successful rendered evidence: 23 practice, 22 Grove and 23 Mire frames (68 total across the three passing render attempts). The corresponding logs `husk-render-practice-02.log`, `husk-render-ordinary-03.log`, and `husk-render-ordinary-04.log` report no script/engine errors.

| Focused source suite | Run / result |
|---|---|
| `huskwhorl_presentation` | `husk-motion-final-huskwhorl_presentation` PASS, triangle count, deterministic transforms, strand endpoints, fitted contact envelope and isolated materials/seeks |
| `huskwhorl_live` | `husk-final-input-huskwhorl_live` PASS, ordinary admission, dry drop, safe center, blocked release, stable trophy |
| `huskwhorl_live_coop` | `husk-final-input-huskwhorl_live_coop` PASS, both processes; actual received tell, landed and spin-recovery poses, exact HP |
| `huskwhorl_suspend` | `husk-final-input-huskwhorl_suspend` PASS, guarded rollback and two process restarts |
| `enemy_redesign_models` | `husk-motion-final-enemy_redesign_models` PASS, all 19 stable models, independent pose and reset |
| `network_contract` | `husk-motion-check-network_contract` PASS, matching capability handshake |
| `dev02_lifecycle` | `husk-final-input-dev02_lifecycle` PASS, authorized practice, native flight and blocked landings, low ring, private lab rewind and cleanup; an earlier pass `husk-motion-final-dev02_lifecycle` and a timed-out concurrent repeat `husk-motion-accept-dev02_lifecycle` (fixture emitted its pass marker and exited 0, but executor marked timeout) are also retained. |

Source delta: 36 non-doc paths, SHA-256 `f888d421f24d565b6ac9dc7519ac68773ce49d9d1050e8c63879cb85f6c8bc55` (sorted path/tab/lowercase SHA-256 records joined with LF, no final LF; see archived `huskwhorl-inputs.tsv`). Native binary copied without modification from main: `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. Earlier initial failures were retained: model fixture required its recognized disposable run-root and imported quaternion reconstruction introduced minute drift (fixed via direct transform sampling); restricted loopback did not register its guest (normal isolated network permission passed); the first renderer attempt exposed a test lambda visibility error, and an optional visual-sampling helper initially ran before the fixture prepared the executor (both corrected). No gameplay assertion was weakened.

The generated mechanics map is current, all normalized scope anchors match, and 83 planner self-tests passed. The initial Focused preview detected the newly split recovery projection interrupting the retained Orchard scope. A dedicated Huskwhorl projection fragment restores the original normalization without changing Orchard ownership. Final actual Focused preview for `huskwhorl_presentation.gd` and the GLB selected 223 of 406 registered suites and was unblocked (zero reusable on this isolated checkout); `husk-planner-final.txt` SHA-256 `94cab4acfe707c74a56b0fda6ab24ce9461bc4fb575cfea21b435ef8b8844958`. This conservative shared-resource impact is a selection, not a broad 223-suite execution. Seven relevant suites passed. Package, separate-PC and graphical performance approval remain outside this art checkpoint.
