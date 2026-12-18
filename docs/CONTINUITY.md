# Current development handoff

Updated 2026-12-18 · Read this after [AGENTS.md](../AGENTS.md); this is the current-facing entry point, not a substitute for the live code or the recorded acceptance evidence. Follow the [current roadmap](ROADMAP.md), [enemy integration status](ENEMY_INTEGRATION_STATUS.md), [boss-arena integration](CONTINUITY_EVIDENCE.md#boss-arena-local-integration--december-4-2026), [Matriarch arena integration](CONTINUITY_EVIDENCE.md#matriarch-arena-local-integration--december-4-2026), [regular enemy implementation checkpoint](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md), [Orchard fight](ORCHARD_IMPLEMENTATION_STATUS.md), [Orchard arena](ORCHARD_ARENA_STATUS.md), [Nameless Bloom](NAMELESS_BLOOM_IMPLEMENTATION_STATUS.md), [Bloom arena](BLOOM_ARENA_STATUS.md), [Hollow Matriarch](HOLLOW_MATRIARCH_IMPLEMENTATION_STATUS.md), [Matriarch arena](MATRIARCH_ARENA_STATUS.md) and [Drowned Congregation](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md) implementation checkpoints. Old milestone IDs and checklists are [archived development history](MILESTONE_HISTORY.md), not a task queue.

## Establish the actual baseline

### Orchard enclosure review · December 18, 2026

**Awaiting owner review.** The latest pass on `feature/orchard-root-spin` follows `e7803f9`. Open `Incoming_Models/Enemies/The Walking Orchard/Root spin review/Rootwork.html` in Asset Review. Compare the canopy, cage growth and seven-root lash using B. The [new evidence](ORCHARD_COMBAT_MOTION.md#root-cage-and-tendril-follow-up) supersedes the old final-phase footage. Keep the [three pulses](ORCHARD_COMBAT_MOTION.md#three-pulse-follow-up) and [spin](ORCHARD_COMBAT_MOTION.md#root-spin-and-ranged-response) with this branch. Review before promotion to main. No balance or protocol change, export or push.

### Orchard pulse follow-up · December 18, 2026

**Awaiting owner review.** On `feature/orchard-root-spin` after `1afbcb9`, use [the updated pulse evidence](ORCHARD_COMBAT_MOTION.md#three-pulse-follow-up) and `Incoming_Models/Enemies/The Walking Orchard/Root spin review/Pulses.html` in Asset Review. This replaces the small-wave sequence in the earlier reel. The rig, solo and two-player checks passed. Review the three impacts and their contrast with the heavy finisher before local integration. Main remains unchanged.

### Orchard spin review · December 18, 2026

**Awaiting owner review.** `feature/orchard-root-spin` starts at integrated main `4fcea58782b08d78d438ce8e53cacf983e3fef85`. See [motion, encounter decisions and checks](ORCHARD_COMBAT_MOTION.md#root-spin-and-ranged-response) and open `Incoming_Models/Enemies/The Walking Orchard/Root spin review/Review.html` in Asset Review. Ten targeted checks passed, including both party sizes. Use matching co-op builds (`orchard_walking_grove=4`). Review the spin and the ranged escape window before integration. Keep the other bosses' difficulty review separate. Renderer shutdown diagnostics remain open. No package or push.

### Drowned integration and Orchard review · December 18, 2026

**Integrated.** Local main fast-forwarded from `b7a3ad19531b340845f36be5ecc13da5c62bcc49` to the approved `feature/drowned-living-tide` at `fcc738c8aff863e7fa6111553fb1b908d271abb0`. All four pending files kept their hashes. Use matching co-op builds (`drowned_basin` 3). The [colony and brood](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md#living-tide-model-review), [basin and undertow](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md#water-garden-and-undertow), [bank attacks](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md#pressure-on-the-banks) and [rising Tidal Lash](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md#tidal-lash-motion) are all on main. The Rising tide video supersedes the limb in the earlier Bank attacks reel.

**Review next.** All four expedition bosses have integrated encounter and model passes. Open `Incoming_Models/Enemies/The Walking Orchard/Encounter review/Review.html` in the local asset library. The [comparison, constraints and verification](BOSS_ENCOUNTER_REVIEW.md) cover the Orchard's repeated ranged slams and the Matriarch's range dependence. Twelve direct checks passed on merged main. Connected still flags the pre-existing native lock temporary file. The renderer shutdown diagnostics remain open. The owner is reviewing options for variation and difficulty. No new tuning, package or push.

### Nursery art review · December 17, 2026

**Integrated.** Local main fast-forwarded from `98186e649146a6a348c2ec54b27fee42a2233ec1` to the approved `feature/matriarch-nursery-art` at `cc8c9f696ebf52f4056fd3346ab9ba32ca519f11`. [Nursery art and evidence](MATRIARCH_ARENA_STATUS.md#living-nursery-review) cover the eight woven beds, paired cradles and worn paths. An open bed can hatch brood. Only the committed warning signals an imminent spawn. All four pending files retained their hashes. No push or package.

**Main checks.** `mr17-nurmain-<fixture>` passed for `matriarch_model`, `matriarch_live` and `matriarch_coop` under `.godot/validation/executions/`. The Connected preview of the proposed file list flagged `tests/support/matriarch_render.gd` as an unknown standalone input despite its inclusion in the encounter map. The actual Focused preview flags only the pre-existing untracked `assets/native/persistence_lock/~b0_native_lock.dll~RF38a991c.TMP`. Leave it intact pending owner review. The three direct fixture verdicts are targeted evidence only.

**Superseded.** The owner approved the amorphous colony study for Arena review. The earlier options and 35 blockout samples remain in the local asset library under `Incoming_Models/Enemies/The Drowned Congregation/Concepts/Compare.html`.

### Matriarch living roots · December 17, 2026

**Integrated.** The owner approved [the three braided roots](../assets/source/ART_CREDITS.md#the-hollow-matriarch-and-nursery-brood). Local main fast-forwarded from `d3c845fdbd29272a22a85047aa67b0fda73aceca` to `feature/matriarch-rib-art` at `b6f3a5c7c1c84028390da5e5890062aa5aec106c`. All four pending files kept their original hashes. On main, `mr17-rootmain-<fixture>` passed for `matriarch_model`, `matriarch_live` and `matriarch_coop`. No push or package. Preserve all hatch sites, routes, warnings and combat rules.

**Review evidence.** The local asset review folder `Incoming_Models/Enemies/The Hollow Matriarch/Rib study/Review/` contains `Living roots - comparison.mp4` (previous left, new right, layout 40 in two orientations at 1100 × 720, then one-third speed), `Living roots - close up.mp4` and `Living roots - expedition.mp4`. The latter two skip part of the upright hold to show withdrawal.

**Focused checks.** In the review checkout see `.godot/validation/executions/mr17-living-<fixture>/<fixture>/verdict.json` for passing `matriarch_model` (42 layouts across four sites, skin and footprint), `matriarch_live`, `matriarch_suspend` and `dev02_lifecycle`. The first `matriarch_coop` attempt passed both gameplay sequences but failed validation on one guest dummy material RID at shutdown. Fresh independent pairs `mr17-growth2-matriarch_coop` through `mr17-growth5-matriarch_coop` passed cleanly. A local 48-cycle interrupted withdrawal check released all 1,032 watched materials and skeletons (`Rib study/teardown.log`). Origin of the first exit warning remains open. If it recurs, retain verbose guest teardown logs and compare the same fixture on the preceding revision.

### Hollow Matriarch and brood · December 17, 2026

**Integrated.** Local main fast-forwarded from `e1e9f12f52691919dc21c373d6fce4ea5355635d` to `feature/matriarch-rib-slam` at `8694a2370199bb34de7e2b7c5da06355f19989e8`. The owner approved the [Briar Widow and saplings](../assets/source/ART_CREDITS.md#the-hollow-matriarch-and-nursery-brood) with the faster [rake, rib volleys, Taproot and Cradle Crush](ARCHITECTURE.md#the-hollow-matriarch). Preserve matching peers, historical nests, rewards, damage tables and brood limits. The Drowned Congregation and its minions are next for art review.

**Post-merge checks.** On main, `mr17-integrated-<fixture>` passed for `matriarch_live`, `matriarch_model`, `matriarch_coop` and `dev02_lifecycle`. The same four pending files kept their original hashes. No push or package. The Drowned comparison and prompt are in the local asset review collection under `Incoming_Models/Enemies/The Drowned Congregation/Concepts`. Await owner selection before modeling.

**Model checks.** Godot 4.7.2 disposable results live under `.godot/validation/executions/mr17-<series>-<fixture>/<fixture>/verdict.json`. The first `skins` model fixture had a variable collision and `rig` measured against parent pivots. The corrected `joints` assertion found one real import error. The default animation optimizer dropped key 182, shortening the wrist reach by 14 cm. Keep the mother's per-asset override. A separate minimal import reproduced the difference. `planted` covers all 37 rake samples, crown lift, independent brood, all 168 layouts/sites, ordinary solo, two and four peers, rejoin, fifth refusal and suspend. `skins` also covered practice entry and reset, network presentation and boss pressure. Both official plans previewed, with focused execution only. The isolated project editor also emitted unrelated get_multiple_md5 errors while rewriting generated texture imports. Those rewrites are excluded.

**Watch.** The 416-frame controlled ordinary gate recording is `Incoming_Models/Enemies/The Hollow Matriarch/Rib study/Review/The Hollow Matriarch - Integrated.mp4` under the local asset review collection. At 1100 × 720 the tallest tresses can pass behind the tracker during the scream. Original Blender study 02 and prototype captures are separate.

**Full-width slam follow-up.** The owner retired the permanent middle aisle after `26b7318`. The same 42 layouts now move the openings across each site. Co-op requires `hollow_nursery` 3. Review `Changing openings.mp4` and `Center vs sidestep.mp4` in the local `Incoming_Models/Enemies/The Hollow Matriarch/Rib study/Review` folder. Controlled ordinary gate captures cover standing still and walking into an opening on pattern 40, then that position being struck on pattern 12. These two earlier captures use the prototype meshes.

**Focused evidence.** Disposable 4.7.2 checks `mr17-rows-matriarch_model` and `mr17-rows-matriarch_live` cover all 168 individual layout/site combinations and live combat. A local probe covers 48 simultaneous pairs (`PairedSites.log`). The first `mr17-banks-matriarch_model` exposed a covered navigation marker. The first `mr17-rows-matriarch_coop` exposed an invalid melee setup when ribs rose under the boss. After letting her walk clear in the fixture, `mr17-stride-matriarch_coop` and `mr17-stride-matriarch_party` passed. `mr17-routes-<fixture>` passed for `matriarch_suspend`, `network_contract`, `boss_pressure`, `boss_lairs` and `dev02_lifecycle`. The first `mr17-routes-network_presentation` mixed an old split mask with a full-width seam. `mr17-predict-network_presentation` passed using the corresponding collision data for each version and checking the neighboring opening. Focused and Connected plans were previewed. No broader campaign or export.

**Earlier evidence at `26b7318`.** Godot 4.7.2 disposable runs `mr17-v2-<fixture>` passed for `matriarch_model`, `matriarch_live`, `matriarch_coop`, `matriarch_party`, `matriarch_suspend`, `boss_pressure`, `boss_health_hud`, `network_contract`, `network_presentation`, `combat_readability` and `dev02_lifecycle`. The first Arena run (`mr17-p1-dev02_lifecycle`) stopped at Brambleknot without the ignored native library. Restored the verified `mob_nav.dll` documented below. Focused and Connected were previews only. Local asset review under `Incoming_Models/Enemies/The Hollow Matriarch/Rib study/Review` contains 1100 × 720 controlled expedition casts and a half-speed comparison. The sparse example selects a hazard serial for the eight-rib case. Check cadence and readability in free play next. No packaged or separate-PC check.

### Nameless Bloom and boss pressure · December 17, 2026

**Integrated.** Local main fast-forwarded from `b6a5839d0a9109c2954d08a5d220b053ef45943f` to `feature/bloom-and-boss-pressure` at `b6d72a86cc24640b2ff91b4db1777d7dd6ae0f12` following approval of the faster links. The owner approved the [Mourning Star study](../assets/source/ART_CREDITS.md#the-nameless-bloom-and-bed-guardians) and the December 17 combat recommendations. The [encounter contracts](ARCHITECTURE.md#the-nameless-bloom) retain stable catalog IDs, historical encounters and rewards. Use matching builds for co-op because older peers cannot draw the two new warnings. No neural, health, damage table or settlement changes.

**Post-merge checks.** On main, `bloom_model`, `bloom_live`, `boss_pressure`, `bloom_suspend`, `bloom_coop` (two peers) and `matriarch_live` passed. See `.godot/validation/executions/nb17-integrated-<fixture>/<fixture>/verdict.json`. The four pending files kept their original hashes. No export or push.

**Earlier Matriarch concept review (superseded).** The original [playable prototype](HOLLOW_MATRIARCH_IMPLEMENTATION_STATUS.md) and its captures predate the combat study above. The older [capture script](../tests/support/matriarch_render.gd) requests a hatch even when the chase has already filled the solo cap. The original run stopped there. An external replay confirmed refusal with two active saplings, then completed through victory after defeating them (`BroodCheck/render.txt`). Preserve the cap. The isolated melee clip uses controlled positioning and phase setup. The Drowned Congregation follows separately.

**Guardian timing review.** The owner requested faster attacks without a damage boost. Compare `817d9aa` with the new provisional tempo in `Godot Review/Guardian link - Timing comparison.mp4` (210 frames at 30 fps). The 453-frame movie below predates this change. Check the 1.0 s link and 2.1 s repeat against a human player. Ring and petal beats take 1.35 s. Melee recovery is unchanged. Both recording runs completed and returned to the menu before the known renderer shutdown errors.

**Timing checks.** All seven `nb17-pace-<fixture>` runs passed in the evidence location below. `bloom_live` walked out after 300 ms and struck back. `bloom_suspend` kept a legacy link through restart and then resumed a new echo. Also passed `bloom_model`, `boss_pressure`, `bloom_coop`, `bloom_party` and `dev02_lifecycle`. The Focused preview selected 277 of 419. Only the seven relevant suites ran for this follow-up.

**Bloom playtest reference.** Developer Garden → Testing Arena → Enemies → Boss → The Nameless Bloom. Judge the sector swap at melee range, guardian scale, the provisional 44% restoration trigger, and the other three fights against a human kiting player. In the local asset collection, `Incoming_Models/Enemies/The Nameless Bloom/Godot Review` has the 453-frame Testing Arena MP4, stills and drivers. Playback uses stepped combat, invincibility and scripted HP/guardian setup. The arena and ordinary Wilds share presentation and attacks. Compare `physics2.txt` with the earlier Blender Study combat review. Both constant orbits took a Drowned slam while both reversals escaped. The Orchard reached its cage twice. Both Matriarch controls now faced ribs and brood but did not finish in 60 s. [Boss pressure](../tests/boss_pressure.gd) independently confirms a scream while chasing. The Bloom reached enhancement in both stationary controls and the new strike covered 7,289 walkable samples once each over two beats.

**Focused source evidence.** In the nb17 worktree see `.godot/validation/executions/nb17-<pass>-<fixture>/<fixture>/verdict.json`. Eighteen distinct suites have passing evidence across the branch. `p1` covers the other three bosses' live fights. `native` covers their co-op and suspension. `seal` covers bloom_model, boss_pressure, bloom_live, bloom_suspend, bloom_coop, bloom_party, network_contract, network_contract_coop and dev02_lifecycle after the capability update. Both initial failures are retained. The first gap route stopped too close to the seam, corrected with landing clearance and retested in `gap2` and `seal`. The first DEV02 run lacked the ignored navigation DLL. The established SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb` passed. Broad previews during development selected 288 Focused and 419 Connected. No Full or release run.

**Capture limitation.** The native GL recording process exited with 0xC0000005 after the complete capture and menu return. Subsequent camera runs confirmed both actors and the Arena were freed and the two GLBs left the resource cache. Standalone renderer shutdown still emits resource errors even in the empty Arena control (`cleanup.txt`, `runner.txt`, `empty.txt`). The access violation remains unexplained.

### Approved weapon finishes · December 15, 2026

**Local integration.** The [approved mix](BOTANICAL_ART_DIRECTION.md#held-weapon-finishes) follows the motion checkpoint at `7fb69ad7bd24588084fba86488af82c8ab3c2fad`. Seven Botanical and three Soft finishes apply to the held models. Five retain their original materials. The Lantern keeps its independent cast pulse. The existing grips, actions, combat rules and Moonwater scene grade are unchanged.

**Evidence.** The scoped previews selected 279 Focused and 410 Connected suites through shared resources. Execution stayed on 18 targeted fixtures, all passed. See `.godot/validation/runs/wfinish-1215-check-<fixture>/<fixture>/verdict.json` in tvine, including both peers of `weapon_actions_coop`, both body rigs in `weapon_presentation`, `reviewed_weapon_attacks`, `dev02_lifecycle` and `look_lab`. The local review folder `Documents/Codex/PlantReview/WeaponArt/_studio` holds the model comparison (`flora-23fb10192a`, all 15 PNGs identical to the approved selections), paired poses (`flora-5ebc605a40`), staged Wilds lineups (`flora-fdb3ec0a73`), actual arena attacks (`flora-bfcaa12caa`) and shared material and Mirrorstep probe (`probe-feature.txt`).

**Scope.** The isolated headless import logged 50 `get_multiple_md5` file errors, consistent with the [existing editor issue](TEXTURE_IMPORT_REVIEW.md). Generated sidecar edits were restored, all 803 tracked import records were checked for their cache targets and the four graphical runs completed cleanly. `production-import.log` and `production-import-churn.patch` retain the evidence. No packaged, full-suite or separate-PC validation.

### Weapon motion integration · December 15, 2026

**Local main.** Owner approved the arsenal animation pass through `d27335d69c28f588ffa776ed60de31ad880d6da5` plus the Harvest Scythe contact correction. The integration is a local fast-forward from `4706a38097a2bdb783e5b50df73be89aff39d50f`. The weapon review notes below are historical. All 15 weapons have motion variations on both travellers and can be inspected in the solo Workbench. No further weapon changes are queued.

**Harvest Scythe.** The old 100° and 104° footprints missed the new follow-through. Measured from aim, crossing now covers −76° to +56° and return covers +60° to −114°. The host, visible outline and delayed echo share `scythe.basic_variants` in `assets/characters/weapon_actions.json`. Both strokes retain the 48% release pose independently of the new arc centres. Keep the existing resolved reach, timing, crafted line and echo rules. Both peers need matching combat profiles.

**Evidence.** The old shapes failed the new blade, footprint and flank tests (`swath-1215-before-*`). In tvine, `.godot/validation/runs/swath-1215-check-<fixture>/<fixture>/verdict.json` records 22 focused passes including `weapon_actions`, `scythe_echo_attacks`, `reviewed_weapon_attacks`, `dev02_lifecycle` and the host and guest of `weapon_actions_coop`. After a comment clarification, `swath-1215-final-reviewed_weapon_attacks` passed again. The combined file previews selected 287 Focused and 418 Connected through shared resources. Execution stayed on the weapon interactions. Look for post-merge smoke results under `swath-1215-main-<fixture>` in main’s own run directory. The local Testing Arena captures are `Documents/Codex/PlantReview/WeaponMotion/Scythe-Contact/Contact.mp4` and `Close.mp4`. No packaged, full-suite or separate-PC check.

### Harvest Scythe · Follow-through and return · December 15, 2026

**Approved.** Compare with `c3fd8333c2a7ab319b9cab3a244ca37d8a44b7fb` on `feature/living-bulwark-motion` in `Documents/Codex/PlantReview/WeaponMotion/Scythe-Follow-Through/Compare.mp4`. In the adjacent `Review.html`, choose Overhead, Inspect windup and V for the same frame of the previous pass.

**Motion.** Per owner feedback, `reviewed_weapon_attacks.gd` and `field_traveller.gd` carry the shoulders and hook farther around after the first cut and wind up from that side. At the tested cadence the hook starts the return at 54–56° and winds to 70–72° on the two rigs. The first trial failed smooth pickup after a pause. The windup now scales with how far the scythe has settled. Both contact poses, attack clocks and damage sectors are unchanged.

**Evidence.** In tvine, `.godot/validation/runs/swing-1215-f-<fixture>/<fixture>/verdict.json` records the same eight focused passes as the blade direction review below, including two-process co-op. `reviewed_weapon_attacks` now checks the follow-through and extra turn before reversal. Five 360-frame captures matched the previous attack phases, clips and sequence. Focused and Connected previews selected 275 and 406 of 418 suites through shared files. No full-suite, packaged or separate-PC run.

### Harvest Scythe · Blade direction and idle · December 15, 2026

**Previous review.** Compare against `32f9e2529a9b3fd8b9a870143aa4c00537633f32` on `feature/living-bulwark-motion`. See `Documents/Codex/PlantReview/WeaponMotion/Scythe-Edge/Compare.mp4` and `Review.html` beside it. Choose Overhead, Inspect return, then V to compare the same frame. `Contact.mp4` shows a close Arena target and `Arena.mp4` uses the gameplay camera. Keep this pass isolated pending visual review.

**Presentation.** The old fixed face made the back of the hook lead the return. Per owner feedback, `reviewed_weapon_attacks.gd` turns the blade over during pickup and centres the curved part across the sector at contact. `field_traveller.gd` turns the relaxed wrist to hang the blade below the hand. `combat_effects.gd` moves the confirmed Scythe glint toward the hook within the reported hit, up to 38 cm inward at the 1.12 m presentation height. Distant hits retain the reported ground position. The existing two attacks, damage, reach and echo keep their gameplay owners.

**Evidence.** The first pass failed the superseded same-face assertion. Phase checks now require the correct leading edge in each direction and clearance during pickup from lowered idle. In tvine, `.godot/validation/runs/edge-1215-c-<fixture>/<fixture>/verdict.json` records eight passes for `reviewed_weapon_attacks`, `weapon_presentation`, `combat_readability`, `character_locomotion`, `scythe_echo_attacks`, `graft_talon_attacks`, `living_bulwark` and `weapon_actions_coop` (two local processes). Both models, four attacks each, settled tip height 0.52–0.60 m, matching clip, phase and sequence over 360 frames per view. Focused and Connected previews selected 280 and 411 of 418 suites through shared files. No full-suite, packaged or separate-PC run.

### Harvest Scythe · Elevated mowing stroke · December 15, 2026

**Previous review.** Compare with `c729b012c6a62015f785a40f29892b70f82ae952` on `feature/living-bulwark-motion`. Open `Documents/Codex/PlantReview/WeaponMotion/Harvest-Scythe/Compare.mp4` or `Review.html` beside it. V switches the same frame between versions in all four views. Keep the branch isolated pending owner review.

**Presentation.** The owner requested the movement of traditional mowing at an elevated height. See [Scythe Supply](https://scythesupply.com/strokeworkshop.html) and [Scythe Cymru](https://www.scythecymru.co.uk/scything-guide/mowing-a-lawn-with-a-scythe/). `field_traveller.gd` transfers weight across the legs and keeps the support grip in reach. `reviewed_weapon_attacks.gd` keeps the same blade face up across both existing cuts, blends the pickup around the palm and lets recovery use the existing ready window. Both directions remain attacks. Keep both captured sectors, damage, contact timing, casts and delayed echo unchanged. The new level-sweep check supersedes the previous high-lift assertion.

**Evidence.** The first level return with the same blade face up failed grip and support travel checks (mow-1215-b). After correcting hand reach and pickup, `.godot/validation/runs/mow-1215-f-<fixture>/<fixture>/verdict.json` in tvine records eight passes for `reviewed_weapon_attacks`, `weapon_presentation`, `character_locomotion`, `scythe_echo_attacks`, `combat_readability`, `graft_talon_attacks`, `living_bulwark` and `weapon_actions_coop` (two local processes). Across four attacks on each rig the tip varied 1.9–5.3 cm vertically within each cutting interval. Checked a return after idle and matched 360 frames per view to the previous attack sequence. Focused and Connected previews selected 275 and 406 of 418 suites. No full-suite, packaged or separate-PC run.

### Reaper review · Forearm alignment and Scythe windup · December 15, 2026

**Previous review.** Compare the two weapons with `4f7ea40d3234c2d0edd1a75833029da476ecd162` on `feature/living-bulwark-motion`. Open `Documents/Codex/PlantReview/WeaponMotion/Reaper-Motions/Compare.mp4` or use `Review.html` beside it. Select Side view for the Talons, then Inspect pose and V to compare the same frame. Keep this pass on the feature branch pending visual approval.

**Presentation.** In `graft_talon_visuals.gd` the attacking elbow leads the fist and all three claws leave the cuff along the forearm. `talon_claw.gdshader` separates and hooks the tips. Early left swipes initially clipped the outer claw. The revised wrist path keeps the existing sector mask. `field_traveller.gd` and `reviewed_weapon_attacks.gd` load the hips and raise the Scythe around its primary grip, clearing the windup by phase 0.35. Retain the existing contact timing, blade plane, reach and echo.

**Evidence.** In tvine, `.godot/validation/runs/coil-1215-d-<fixture>/<fixture>/verdict.json` records eight passes for `reviewed_weapon_attacks`, `graft_talon_attacks`, `weapon_presentation`, `scythe_echo_attacks`, `character_locomotion`, `combat_readability`, `living_bulwark` and `weapon_actions_coop` (two local processes). Four attacks per weapon on both rigs. Clip, phase and sequence matched the previous 360 frames per weapon in each view, including the solo Arena. Focused and Connected previews selected 279 and 410 of 418 suites through shared presentation files. No full suite, packaged or separate-PC test.

### Weapon review · Claws, Scythe and hanging props · December 15, 2026

**Previous review.** On `feature/living-bulwark-motion`, compare against `7ca5abdc6d49706b5a0d1692d72621556cdea742` in `Documents/Codex/PlantReview/WeaponMotion/Four-Motions/Review.html`. Inspect pose pauses on the change. V compares matched frames. The adjacent `Compare.mp4` shows previous on the left, revised on the right. The solo Arena view uses the ordinary gameplay camera. Keep the branch separate for visual review.

**Changes.** The owner's direction is three long, curved magical claws. `graft_talon_visuals.gd` and `talon_claw.gdshader` now arch them down and into each swipe with no sideways bend reversal. `field_traveller.gd` keeps the Bell and Lantern outside the leg by posing the carrying arm and wrist. `reviewed_weapon_attacks.gd` picks up the Scythe from the displayed grip and turns toward a fixed preparation key. The relaxed hand reaches the shaft before the cut. Preserve the cutting window, captured geometry, combat timing and the approved Living Bulwark.

**Evidence.** In tvine, `.godot/validation/runs/curves-1215-d-<fixture>/<fixture>/verdict.json` records the ten targeted passes for `reviewed_weapon_attacks`, `graft_talon_attacks`, `weapon_presentation`, `scythe_echo_attacks`, `character_locomotion`, `combat_readability`, `living_bulwark`, `spear_attacks`, `dev02_lifecycle`, `weapon_actions_coop`. A clip-only check missed a 2.4 m Scythe tip jump at the return. The first blend still flipped mid-turn. The 60 fps sequence test now covers both rigs from idle through four cuts and lowering, with at most 1.1 cm of tip movement on entry. Both hanging meshes cleared the carrying leg in 85 samples per rig. Focused and Connected previews selected 279 and 410 of 418 suites through shared presentation. No full suite, package or separate-PC check.

### Weapon review · Remaining 13 · December 15, 2026

**Status.** Living Bulwark remains visually approved. Briar Spear is ready for review at `dce9b48f1a19090b6afd98dd65a0854a754d2075`. The 13 other weapons now have revised basic gestures on `feature/living-bulwark-motion`. They build on the existing clips and the replicated pose sequence. `field_traveller.gd` applies the counterbalance, stance, recovery and Threadbloom's three hand paths. Moving legs follow locomotion. Staff and Maul keep both original foot positions. The Scythe keeps its complete authored cutting interval. No new hitboxes, attacks, release times or protocol fields.

**Previous set.** Open `Documents/Codex/PlantReview/WeaponMotion/Attack-Review/Review.html` locally. V compares matched frames. The side and previous views use two rigs driven by the same snapshots. Testing Arena shows actual solo attacks at gameplay distance. The Staff bloom and Grave Grasp can overlap the face from the front. Check the side angle and judge how much of the subtler hand work reads at distance. The page links the separate spear review. Keep this branch isolated pending feedback.

**Checks.** In the tvine checkout, `.godot/validation/runs/gesture-1215-d-<fixture>/<fixture>/verdict.json` records 17 passes. The targeted set covers `maul_attacks`, `staff_attacks`, `threadbloom`, `seed_focus_attacks`, `reviewed_weapon_attacks`, `briar_disc_attacks`, `graft_talon_attacks`, `scythe_echo_attacks`, `weapon_presentation`, `spear_attacks`, `living_bulwark`, `character_locomotion`, `combat_readability`, `dev02_lifecycle` and the `weapon_actions_coop`, `maul_attacks_coop` and `threadbloom_coop` process pairs. Batch A caught Scythe plane and Seed Focus side-gather regressions. Batch B corrected both and found insufficient leg clearance on a revised Staff draw. C verified the correction and additional gait, torso and sweep checks. The shared rig selected 275 Focused and 406 Connected of 418 in preview. Only the listed checks ran on the final pass. No package or separate-PC check.

### Weapon review · Briar Spear · December 15, 2026

**Direction.** Living Bulwark is visually approved. Preserve its three pulses and connected roots. The other 14 weapons at `c881b26642e406e1a9ceca1c46f7a49128d26b2d` need individual revision. Start with Briar Spear. On `feature/living-bulwark-motion`, `spear_animation.gd` times a high preparation, crossing sweep, low preparation and reversed sweep against the existing host clip and release. `field_traveller.gd` adds a planted step only where the current gait permits it. `weapon_motion_trail.gd` omits the sweep preparation from the trail. Both directions use the same captured sector. The thrust line, gameplay position, timing, rewards and network schema are unchanged.

**Evidence.** In the tvine checkout see `.godot/validation/runs/briar-1215-b-<fixture>/<fixture>/verdict.json`. Seven checks passed for `spear_attacks`, `weapon_presentation`, `living_bulwark`, `character_locomotion`, `combat_readability`, `weapon_actions_coop` and `dev02_lifecycle`. Batch A's new recovery assertion compared the boot to the starting rig blend. Batch B compares against the independent idle rig at the same frame. Both rigs cover all four attacks and the original unsequenced clips. Opposite sweeps compare corresponding phases about contact. Focused and Connected previews selected 279 and 410 of 418 suites through shared presentation. No package or separate-PC check.

**Next.** Review `Documents/Codex/PlantReview/WeaponMotion/Briar-Spear/Spear-Review.html` or the adjacent `Briar-Spear.mp4` at 60 fps. Both rigs share the same practice snapshots. The arena take shows normal solo gameplay distance. The Maul review is included in the following 13-weapon pass. No promotion requested.

### Weapon attack variations · December 15, 2026

**Review on the feature branch.** `feature/living-bulwark-motion` continues from the three-pulse Bulwark checkpoint `e85685a44c608778fafa3ccdb11bea3c43bd9133`. All 15 weapons now vary on both rigs. In `field_traveller.gd` Threadbloom draws, lifts and plucks on successive tether pulses. The other 13 paired attacks keep their two authored clips, with distinct preparation and follow-through on the next pair. Motion layers read the existing pose sequence and clip. Casts can advance that sequence without advancing the basic clip pair. No extra attack state, timing or damage changes. All new variations preserve the contact window and live footprint. Keep any future change in swing shape tied to the captured variant in `weapon_attack_world.gd` and `weapon_contact.gd`, as for Briar Spear and Harvest Scythe.

**How to compare.** In solo Testing Arena → Workbench → Visuals → Reviewed weapon sequence, select attacks 1–4 or the starting pulse for a three-pulse hold. Held previews use catalog intervals and a display anchor for the tether. Live play still uses the real target and resolved interval. `Documents/Codex/PlantReview/WeaponMotion/Living-Bulwark/Arsenal-Review.html` and `Arsenal-Motion.mp4` show two rigs rendered from the same solo practice snapshots. Check 1 against 3 and 2 against 4. The final Maul and Bow releases include a full charge. The hooded rig shows some shoulder skin through its clothing on both the original and varied scythe contact. Mesh fitting is separate follow-up work.

**Verification.** Focused and Connected previews selected 275 and 406 of 418 through shared files. Thirteen targeted suites passed in the tvine checkout at `.godot/validation/runs/bul-1215-<batch>-<fixture>/<fixture>/verdict.json`. Batch `gest2` covers `weapon_presentation` including hand and prop alignment, `gestlab` covers `dev02_lifecycle` including held effects and rewind, and `arsenal` covers `living_bulwark`, `threadbloom`, `reviewed_weapon_attacks`, `spear_attacks`, `maul_attacks`, `weapon_actions`, `character_locomotion`, `combat_animation`, `weapon_actions_coop`, `threadbloom_coop` and `maul_attacks_coop`. The last three ran in local host/guest processes. No package or separate-PC checks. Next is owner review before promotion, including whether any melee strikes should receive new gameplay footprints.

### Living Bulwark · Three sustained motions · December 15, 2026

On `feature/living-bulwark-motion`, the connected roots at `8b301e60d28fc4177cb5529cb76ad26a57e25b71` are the single-motion reference. The Warden now drives forward, lifts and presses low. `field_traveller.gd` derives each pose directly from the existing pulse number and phase, even on late guest frames. All three drive the same living front. No new action, hit area, cooldown or network field.

**Checks.** The Focused and Connected previews selected 275 and 406 of 418 suites through shared files. Seven targeted checks passed in the tvine checkout under `.godot/validation/runs/bul-1215-cycle-<fixture>/<fixture>/verdict.json` for `living_bulwark`, `weapon_presentation`, `weapon_actions_coop`, `combat_animation`, `character_locomotion`, `world_snapshot_codec` and `character_rig`. Both rigs completed the loop and jumped to later pulses. The two-process guest received pulses 1–3 and demonstrated distinct poses. No packaged or separate-PC test.

**Review.** Compare the previous roots to the three motions in `Documents/Codex/PlantReview/WeaponMotion/Living-Bulwark/Bulwark-Cycle.mp4` and `Cycle-Review.html` beside it. Includes both rigs, moving aim and solo Arena play. Keep the motion pass isolated for owner review.

### Living Bulwark · Motion review · December 15, 2026

`feature/living-bulwark-motion` starts at local main `4706a38097a2bdb783e5b50df73be89aff39d50f`. The owner requested one weapon first. `field_traveller.gd` layers a planted step and pulsing shoulder drive onto both bodies, preserving the moving gait. `living_bulwark_visuals.gd` uses the same attack phase for the seed and root tips. Combat timing, collision, damage, movement authority and the other weapons are unchanged.

**Verification.** Focused and Connected previews selected 279 and 410 suites through shared presentation dependencies. Ten targeted checks passed. See `.godot/validation/runs/bul-1215-a-<fixture>/<fixture>/verdict.json` in the tvine checkout for `living_bulwark`, `weapon_presentation`, `character_locomotion`, `reviewed_weapon_attacks`, `combat_animation`, `weapon_actions`, `character_rig`, `world_snapshot_codec`, `combat_readability`, `weapon_actions_coop`. The local two-process guest saw pulses 1–3 and the active front. No packaged or separate-PC checks.

**Connected roots.** The owner liked the character movement at `60582f3fd8165b21dcbc729d866d09967e007bf1` and requested a continuous mass growing from the Bulwark. `living_bulwark_visuals.gd` anchors all eleven branches to the forearm's animated seed. `assets/shaders/bulwark_roots.gdshader` grows the center first, then the sides. The rising connection is decorative. The real strikes still use the terrain-checked crescent and the first pulse remains immediate.

**Evidence.** Compare that pose with and without the new growth using `Documents/Codex/PlantReview/WeaponMotion/Living-Bulwark/Root-Review.html` or `Living-Roots.mp4` beside it. All four matched takes ran at 1100 × 720 in Godot 4.7.2 GL Compatibility with clean playback logs. The last eight seconds show the opening in slow motion. The earlier `Bulwark-Review.html` compares the stance to main. This is the single-motion reference.

**Follow-up verification.** Focused and Connected previews selected 279 and 410 suites. The same ten targeted fixtures passed under `bul-1215-roots-<fixture>`, including the guest's seed attachment check. The initial headless project import emitted 40 `get_multiple_md5` file errors. Generated import changes were reverted and the 16 affected texture cache paths checked. The import log and diff remain in the review folder as `roots-import.log` and `auto-import-only.patch`. No source texture changes or release validation.

### Botanical continuity · December 15, 2026

The owner approved `feature/botanical-art-continuity`. Local main fast-forwarded from `cd64c037533eca1988ea0208c5ccd1fc23330886` to `d78175d744069b9aa6f6da47a4b1ff64b92c9608`. The [art direction and evidence](BOTANICAL_ART_DIRECTION.md) cover Moonwater color, canopy sightlines, the Orchard's local finishes and the Drowned basin. The live combat, generation and save owners are unchanged.

**Verification.** All 19 targeted source checks passed, including four two-process co-op fixtures. See `.godot/validation/runs/bca-1215-a-<fixture>/<fixture>/verdict.json` in the tvine worktree. The original and revised 1100 × 720 captures, plus the closer studies, are in `Documents/Codex/PlantReview/WorldContinuity/Moonwater-Review.html`.

**After integration.** Eight local source checks passed. In `.godot/validation/runs/bca-1215-<batch>-<fixture>/<fixture>/verdict.json`, use `main` for `orchard_model` and `drowned_basin`. Use `post` for `terrain_botanical_art`, `plant_growth_models`, `look_lab`, `wild_flora_coop` (local host and guest), `reviewed_weapon_attacks` and `weapon_presentation`. An app restart interrupted the initial terrain run before a verdict. The two title imports, project settings and temporary native-lock file retained their hashes. No export or push.

**Character animation baseline.** The original review covers ordinary attacks for all 15 weapons. Open `Documents/Codex/PlantReview/WeaponMotion/Weapon-Review.html` locally or watch the two-minute half-speed `Weapon-Motion.mp4` in the same folder. The two close views use the [current rigs](CHARACTER_MODELS.md) with the same attack snapshots. Arena shows a solo traveller at normal gameplay distance against a stationary target. The three recordings match on attack state for all 120 sampled frames per weapon. These scripted takes cover basic, sustained and charged actions without upgrades. They do not test every body customization or ability. Keep the boss prototypes pending separate model direction.

### Thornweft · Living weave

[Motion study and captures](THORNWEFT_PRESENTATION.md#living-weave--december-15-2026) on `feature/thornweft-living-weave` from local main `098ee594b4781bcc05e3e3033bcbff24b982ad56`. The crown loads back and springs forward above the lifting mantle. Paired shoots open staggered hooks along the same captured path and fold during harmless retreat. Combat, rewards, networking and the neural framework are unchanged.

**Verification.** The uncached Focused and Connected previews selected 287 and 418 checks. The targeted source run covers `thornweft_presentation`, `thornweft_live`, `thornweft_suspend`, `thornweft_live_coop`, `dev02_lifecycle`, `enemy_redesign_models`, `botanical_elites`, `botanical_elites_coop`, `world_presentation`, `combat_readability`, `network_contract`, `cinderbole_presentation`. Find per-fixture evidence under `.godot/validation/runs/tvn-1215-a-<fixture>/<fixture>/verdict.json` in the tvine checkout. All 12 passed, including two local process pairs. No packaged or separate-PC validation.

**Local integration.** The owner approved the sixth and final original Meshy review. Local main fast-forwarded to `5f0b51186deabbcde5d6a0a03396038b8640c70b`. The two title imports, project settings and temporary native-lock file retained their original hashes and status. The post-merge checks passed for `thornweft_presentation`, `thornweft_live`, `thornweft_suspend`, `thornweft_live_coop` and `enemy_redesign_models` under `.godot/validation/runs/tvn-1215-main-<fixture>/<fixture>/verdict.json`. Find the comparison and practice clips in `Incoming_Models/Enemies/Thornweft/Motion Study 02/`.

**Follow-up · Art continuity.** Compare the 19 regular enemies, four bosses, landscape and 24 plant species together under the default Moonwater lighting and grade. Preserve distinct silhouettes, danger cues and botanical identities. Root Shepherd remains reserved.

### Cinderbole · Root brace

On `feature/cinderbole-root-brace` from `59913d8ddc3bb984099d5d9d1ba6b0942434c3e7`, [Cinderbole's walk and sweep](CINDERBOLE_PRESENTATION.md#root-brace--december-15-2026) use planted, alternating supports and a delayed bough return. Model and combat ownership are unchanged. See `Incoming_Models/Enemies/Cinderbole/Motion Study 02/` for the matched comparisons and scripted practice recording.

**Verification.** Under the cbrace worktree, `.godot/validation/runs/cbr-1215-a-<fixture>/<fixture>/verdict.json` records successful results for `cinderbole_presentation`, `cinderbole_live`, `cinderbole_suspend`, `cinderbole_live_coop`, `dev02_lifecycle`, `enemy_redesign_models`, `botanical_elites`, `botanical_elites_coop`, `world_presentation`, `combat_readability`, `network_contract`, `huskwhorl_presentation`. The first rig preview caught a residual rotation on returning to idle. The corrected curve ends exactly at rest. The uncached Focused and Connected previews selected 287 and 418 suites on the draft before the idle endpoint fix. Execution used the affected fixtures on the corrected source. Targeted local source checks include two independent-process pairs. No package or separate-PC verification.

**Local integration.** Main fast-forwarded to `d77c0030804c1952de8028c45100736af3c8033d`. The two title imports, project settings and temporary native-lock file retained their status and original hashes. The five post-merge smoke checks passed with matching script hashes in `.godot/validation/runs/cbr-1215-main-<fixture>/<fixture>/verdict.json` for `cinderbole_presentation`, `cinderbole_live`, `cinderbole_suspend`, `thornweft_presentation` and `thornweft_live`.

**Initial Thornweft review.** The [Raised Crown](THORNWEFT_PRESENTATION.md) is the last of the six original Meshy animation reviews. Nightbloom, Wickerthorn, Brambleknot, Huskwhorl and Cinderbole are integrated. All 19 models are present. Root Shepherd remains reserved. The subsequent approved revision is recorded above.

Under `Incoming_Models/Enemies/Thornweft/Animation Review/`, see `Thornweft-Motion.mp4` for the paired exhibit views, `Thornweft-Testing-Arena.mp4` for all three scripted attacks, and `Wilds/` for ordinary floor 7 frames. The exhibit gives a one-second warning. Actual practice warnings had 1.323 s remaining at capture. Both use a 900 ms advance, 2 s hold and 650 ms harmless retreat. The warning reads well in foliage. The small crown movement is hard to see. The body finishes uncoiling after 162 ms and the crown tip jumps about 4 cm going into the hold (`Measure.console`). Consider a stronger windup and a continuous release into staggered barb growth along the single committed path. The Wilds capture logged long first-use intervals (`Wilds.console`), without a performance diagnosis.

### Huskwhorl · Outward cut

On `feature/huskwhorl-turbine` from local main `0fbf55675fa3f2feeaac500d2e372d51ad9ef5aa`, the [approved flight and cutting motion](HUSKWHORL_PRESENTATION.md#outward-cut--december-14) runs through the existing live presentation and Workbench. Two upright shells orbit the seed, roll outward during the warning and return to flight after the grounded interval. No changes to combat, saves, networking or model assets.

**Verification.** The hrotor worktree has `.godot/validation/runs/hrt-1214-a-<fixture>/<fixture>/verdict.json`. Passed `huskwhorl_presentation`, `huskwhorl_live`, `huskwhorl_live_coop`, `huskwhorl_suspend`, `enemy_redesign_models`, `botanical_elites`, `botanical_elites_coop`, `network_contract`, `world_presentation`, `combat_readability`, `dev02_lifecycle` and `cinderbole_presentation`. The Focused and Connected previews selected 287 and 418 checks with no cached results here. This is targeted source evidence, including two independent-process pairs, without packaged or separate-PC acceptance.

**Review.** See `Incoming_Models/Enemies/Huskwhorl/Motion Study 04/` for the two runtime videos, `Mire/`, `Wilds/`, `RuntimeCheckB.console`, `BenchB.console`, and `Husk-{Focused,Connected}.txt`. The initial flat-floor test found one return tip below ground at 1× and 1.5×. Earlier hub lift cleared it and the permanent regression checks all three scales.

**Local integration.** Main fast-forwarded to `fe9e9d22638ec9fed709f2404f58fc35225e8338`. All five post-merge verdicts in `.godot/validation/runs/hrt-1214-main-<fixture>/<fixture>/verdict.json` passed with matching script hashes for `huskwhorl_presentation`, `huskwhorl_live`, `huskwhorl_suspend`, `cinderbole_presentation` and `cinderbole_live`. The two title imports, project settings and temporary native-lock file retained their pre-merge hashes and status.

**Cinderbole reference · December 14.** Superseded by the root brace review above. Under `Incoming_Models/Enemies/Cinderbole/Animation Review/`, see `Cinderbole-Motion.mp4` for two angles of the current exhibit and `Cinderbole-Testing-Arena.mp4` for scripted live approach, sweep and rupture excerpts with observer repositioning. The split trunk, planted swing and ember flare read well. At game distance the dark roots slide together. In the full-strength exhibit walk each root pivot moves forward 0.895 m during the zero-lift half of the 1.15 m stride (`Feet.console`, `measure.gd`). Consider planting the supporting roots, transferring weight and peeling the other roots out one at a time. Cinderbole was unchanged in this checkpoint.

### Brambleknot · Catch and Cast

The [optimized twelve-cane weave](BRAMBLEKNOT_PRESENTATION.md#catch-and-cast--december-14) follows Wickerthorn at `eb3538a22b2a8d401d26fc6567479a9674a47c27` on `feature/brambleknot-catch-and-cast`. Local main fast-forwarded to `4d086e38a3f9b13dcd74d747a7da57d0cb6a3539`. Live rolls use the committed travel and recovery for the six-hook brake. The longer hold and staggered airborne net are Workbench studies only.

**Verification.** In the bweave worktree see `.godot/validation/runs/bwv-1214-<batch>-<fixture>/<fixture>/verdict.json`. Batch `a` passed `brambleknot_presentation`, `brambleknot_live`, `brambleknot_live_coop`, `botanical_elites`, `botanical_elites_coop`, `enemy_redesign_models`, `nightbloom_presentation`, `dev02_lifecycle`, `world_snapshot_codec`, `network_contract`, `world_presentation` and `combat_readability`. Both co-op checks used independent processes. The sandboxed `brambleknot_suspend` failed the remaining leader windup time assertion on this candidate and unchanged main (`bwv-1214-before-brambleknot_suspend`). Batch `b` passed the unchanged fixture with normal local process access and disposable storage. Keep that timing sensitivity recorded. Targeted source checks only, no packaged or separate-PC acceptance.

**Rendered review.** Under `Incoming_Models/Enemies/Brambleknot/Motion Study 04/` see `Brambleknot-GameArena.mp4`, `Brambleknot-GameMotion.mp4`, `StudioBench.console` and the two Runtime validation previews. At 1100 × 720 on the RTX 5080 the six-enemy practice probe sampled 240 frames per mode. Frame times in ms (median / p95 / max) were 8.31 / 9.26 / 11.02 at the 120 cap, 7.48 / 8.74 / 10.11 uncapped. Concurrent validation makes these observations unsuitable for a controlled speed comparison.

**Main smoke.** Under the same run naming scheme on main, batch `main` passed Brambleknot presentation, live and restart, plus Huskwhorl presentation and live. Godot initially resolved the new grain texture by path. After refreshing the generated UID cache with all previous mappings preserved, batch `cache` repeated both presentation checks and the live Brambleknot roll without warnings. The three existing unstaged files and untracked native lock temporary file retained their hashes and status.

**Prior review · superseded by Outward cut.** Review the [current split seed](HUSKWHORL_PRESENTATION.md#developer-review) before editing. Under `Incoming_Models/Enemies/Huskwhorl/Animation Review/`, `Huskwhorl-Motion.mp4` shows two angles of the existing exhibit and `Huskwhorl-Arena.mp4` shows the live drop and ring with scripted player positioning. Cinderbole and Thornweft follow. Root Shepherd stays reserved.

### Wickerthorn · Unspool · local integration

The [new cane rig, live bark fitting and capture guide](WICKERTHORN_PRESENTATION.md#unspool-and-live-tree-fitting) on `feature/wickerthorn-unspool` follows the approved Nightbloom integration at `a46b99806ba4e90e5106f48750baec1f0e380efc`. Presentation only. The existing `thornmaw` perch, landing, follow-up, elite and reward rules remain authoritative.

**Verification.** In the wcoil worktree see `.godot/validation/runs/wcoil-1214-<batch>-<fixture>/<fixture>/verdict.json`. Batch `a` passed `enemy_redesign_models` and `wickerthorn_live`. The new fit test initially failed to parse an inferred local. Batch `b` passed the corrected `wickerthorn_presentation`, `wickerthorn_live_coop` (two processes), `wickerthorn_suspend`, `botanical_elites`, `world_presentation`, `combat_readability` and `dev02_lifecycle`. Focused and Connected plans are in the review folder. Only those nine targeted source checks ran. No packaged or separate-PC acceptance.

**Local integration.** The owner approved the [four-tree review](WICKERTHORN_PRESENTATION.md#unspool-and-live-tree-fitting). Local main fast-forwarded to `1a82f105e5d30a0b76a520cb3ef76d049218b7a9`. Both title image imports, `project.godot` and the untracked native lock temporary file retained their status and byte hashes. Fresh disposable checks on main passed `wickerthorn_presentation`, `wickerthorn_live`, `brambleknot_presentation` and `brambleknot_live`. Verdicts are under `.godot/validation/runs/unspool-main-1214-<fixture>/<fixture>/verdict.json`.

**At the Wickerthorn checkpoint · Brambleknot animation review.** In `Incoming_Models/Enemies/Brambleknot/Animation Review/`, `Brambleknot-Arena.mp4` shows two ordinary rolls at 1100 × 720 with scripted player positioning. The first misses and brakes, the second hits. `Brambleknot-Motion.mp4` shows both sizes in two studio views using the [existing Workbench motions](BRAMBLEKNOT_PRESENTATION.md#developer-testing-arena). The long brake and airborne net are visual studies only. The subsequent approved motion is recorded above.

### Nightbloom · folded glide · local integration

Approved Motion Study 04 follows Sporemidden at `212020f3b0fa65cc5efdd7c4703f29942c5e5933` on `feature/nightbloom-glide`. The [folded pose, trailing hem and two casts](NIGHTBLOOM_PRESENTATION.md#folded-glide--approved-motion-study-04) use the existing skin and release points in combat and Enemy Presentation. The new animation is presentation only. No change to the attack controller, enemy IDs, damage, saves or reward authority.

**Verification.** In the nfold worktree, see `.godot/validation/runs/fold-1214-a-<fixture>/<fixture>/verdict.json`. Passed `nightbloom_presentation`, `nightbloom_live`, `nightbloom_suspend`, `nightbloom_live_coop` (two independent processes), `enemy_redesign_models`, `world_presentation`, `botanical_elites`, `dev02_lifecycle`, `combat_readability` and `wickerthorn_presentation`. Focused and Connected previews had no reusable baseline (287 and 418). Only the listed source checks ran. In the asset review collection, `Incoming_Models/Enemies/Nightbloom/Motion Study 04/` holds the playtest capture `Nightbloom-Integrated.mp4`, plans and 541-sample comparison. Forward and backward seeks matched exactly and the largest difference from the approved rig was under 0.000003. No packaged or separate-PC acceptance.

The owner approved a new woven ambush study. The current Wickerthorn review is above.

### Sporemidden · The Husk · local integration

The owner approved concept C and its Blender animation. `feature/sporemidden-husk` follows Chorusreed at `7870d271f6e0ce148bda646cf19527c3499149df`. [Asset and export](../assets/source/ART_CREDITS.md) · [Live poses](../husk_presentation.gd) · [Workbench](../developer_arena/husk_exhibit.gd). The existing `broodmother` (9) opens on the committed hatch warning. Only [encounter admission](../enemy_sporemidden.gd) creates a real `stalkling` (24). The child coils at the source and absorbs the landing on the resolved step. The continuous airborne arc is a studio movement in the Workbench. Preserve the existing slot budget, spawn safety, drops, saved attacks and certified landing.

**Review.** In the local asset collection under `Incoming_Models/Enemies/Sporemidden/Godot Review/`, see `Sporemidden-Arena.mp4` for a real hatch and lunge with scripted player positioning and `Sporemidden-Motion.mp4` for four close views at 30 fps. Reproduce the latter under Developer Testing Arena → Enemy Presentation → Sporemidden.

**Checks.** Scoped source verification in the Husk worktree under `.godot/validation/runs/husk-1214-a-<fixture>/<fixture>/verdict.json` covers `enemy_redesign_models`, `sporemidden_live`, `world_presentation`, `combat_readability`, `botanical_elites`, `dev02_lifecycle`, `sporemidden_suspend`, `sporemidden_live_coop` and `enemy_framework_mixed_party`. The refreshed planner differentiates Sporemidden and Huskwhorl. No reusable baseline (287 Focused, 418 Connected). No packaged, separate-PC or manual controller acceptance here.

**At the Sporemidden checkpoint · Meshy animation review.** All nineteen regular enemy models are integrated. Start with `Incoming_Models/Enemies/Nightbloom/Animation Review/Nightbloom Review.html`. Compare its two casts, advance, strafe and retreat with the ordinary camera recording before editing. Follow with Wickerthorn, both Brambleknot forms, Huskwhorl, Cinderbole and Thornweft. Root Shepherd remains reserved.

### Chorusreed · The Cantor · local integration

The owner selected concept C and approved the Blender movement. `feature/chorusreed-cantor` follows the Windfall at `0ade83398d8d91cf9f38440a1b13658cba5ae1a8`. [Asset and export](../assets/source/ART_CREDITS.md) · [Live poses](../cantor_presentation.gd) · [Lab](../developer_arena/cantor_exhibit.gd). The existing `root_choir` (19) keeps its attacks, targets, rewards and persistence. The chain hint projects its existing committed beat so a guest or resumed encounter can select the high, low or lead bell. The encounter owns the escort relay and both sonic sectors.

**Review.** In the local asset review collection, open `Incoming_Models/Enemies/Chorusreed/Godot Review/Cantor Review.html` for 238 frames of actual Arena attacks at 30 fps, Outer Grove floor 7 and the Workbench comparisons. The recording cuts recovery time between attacks and moves the player to exercise independent aim. In Testing Arena → Enemy Presentation → Chorusreed, compare walking roots, solo, chain and unison. Shader Off isolates emission. Use live practice for the actual relay.

**Checks.** The initial model fixture exposed tiny scale changes when aiming. Rotation-only alignment restores all 47 joints exactly. The initial render also caught inverted UVs, corrected before final captures. Final verdicts in the Cantor worktree under `.godot/validation/runs/cantor-1214-b-<fixture>/<fixture>/verdict.json` cover `enemy_redesign_models`, `chorusreed_live`, `world_presentation`, `combat_readability`, `botanical_elites`, `dev02_lifecycle`, `chorusreed_suspend`, `chorusreed_live_coop` and `enemy_framework_mixed_party`. No reusable baseline (287 Focused, 418 Connected). These were targeted source checks only. Packaging and separate PCs remain untested.

**At that checkpoint · Sporemidden concept review.** Eighteen of nineteen regular enemy models integrated. Keep the last model's mobile leaf mound, swelling brood cap and encounter-only Stalkling distinct. After Sporemidden, review the original Meshy animations with the owner at gameplay distance and in the lab. Cover Nightbloom, Wickerthorn, both Brambleknot forms, Huskwhorl, Cinderbole and Thornweft. Compare motion, anticipation, release and recovery before revising clips. Root Shepherd stays reserved.

### Rootwrought Colossus · The Windfall · local integration

The owner approved concept C and its Blender motion. `feature/colossus-windfall` follows Wiltshade at `1bd819de51912a84cd342042a259fdb5b1dad0f0`. [Export and source](../assets/source/ART_CREDITS.md) and [runtime presentation](../windfall_presentation.gd) preserve `colossus` (7). The rig follows travel and attack warnings. The wrist extends to the committed ground mark during the slam. The encounter still owns contact, the outward wave, movement, rewards and saves.

**Review.** Open `Incoming_Models/Enemies/Rootwrought Colossus/Godot Review/Windfall Review.html` in the local asset review collection for the 290-frame Arena recording, Sable Mire floor 7 and Workbench → Enemy Presentation → Rootwrought Colossus. The lab shows stride, sweep and slam with pry. Live practice shows the actual wave and damage.

**Checks.** Nine distinct fixtures passed. See the Windfall worktree under `.godot/validation/executions/windfall-1214-<batch>-<fixture>/<fixture>/verdict.json`. Batch a passed `rootwrought_live`, `rootwrought_live_coop`, `rootwrought_suspend` and `dev02_lifecycle`. Batch b passed `world_presentation`, `combat_readability`, `botanical_elites` and `enemy_framework_mixed_party` (host, three guests and fifth refusal). The first model check refused the default executions directory at its storage guard. `enemy_redesign_models` passed using its expected `.godot/validation/runs/windfall-1214-c-enemy_redesign_models` path. The first script import caught an untyped cue comparison, fixed before running the encounter. A fresh checkout had no reusable baseline (287 Focused, 418 Connected), so only the targeted fixtures ran. No package or separate-PC checks.

**At that checkpoint · Chorusreed concept review.** Seventeen of nineteen models integrated. Complete Chorusreed and Sporemidden first. The owner then wants an animation review of Nightbloom, Wickerthorn, both Brambleknot forms, Huskwhorl, Cinderbole and Thornweft. Compare the original Meshy group at gameplay distance and in the lab, including foot or flight motion, warning, release and recovery. Bring findings to the owner before reworking clips. Root Shepherd remains reserved.

### Wiltshade · Widow’s Fan · local integration

Owner approved concept C and the animated study. `feature/wiltshade-widows-fan` follows Hookthief at `d9b0d6ec9bc12f97850483cbe01fb75ee427b6ed`. [Source and export](../assets/source/ART_CREDITS.md) and [runtime poses](../wiltshade_presentation.gd) preserve `glasscap` (18). The ivory lily identifies the original through the exchange. [Manifestations](../enemy_wiltshade.gd) still own the two damageable copies and swaps. No combat, reward, save or network schema changes.

**Review.** In the local collection open `Incoming_Models/Enemies/Wiltshade/Godot Review/Wiltshade Review.html` for the 1100 × 720 Arena sequence, floor 7, and four Workbench → Enemy Presentation → Wiltshade actions. Initial captures required the ignored native DLL build and a fixture variable rename. The first ordinary site shows the known canopy obstruction. Seed 7 has a clearer approach. The Arena shows both links together. Final captures use the five-petal charge, softer ivory and lighter copies.

**Verification.** Disposable verdicts under `.godot/validation/runs/wiltshade-1214-<batch>-<fixture>/<fixture>/verdict.json` in the Wiltshade worktree. All nine passed. Batch a covered `enemy_redesign_models`, `wiltshade_live`, `wiltshade_live_coop` (guest confirmed original, copies, surviving link and swap), `wiltshade_suspend` (rollback and two restarts) and `dev02_lifecycle`. Batch b covered `world_presentation`, `combat_readability`, `botanical_elites` and `enemy_framework_mixed_party` (four peers plus overflow). Fresh Focused and Connected previews selected 287 and 418 with no reusable baseline. Only targeted checks ran. No packaging, separate-PC or performance certification.

### Hookthief · December 13 · integrated

The owner approved concept C, Devil’s Purse. `feature/hookthief-devils-purse` follows local main `0a33b987f1d1a877cfd9c7cf622bd030093cd777`. [Art and export](../assets/source/ART_CREDITS.md) cover the 5,142-triangle model. [Presentation](../hookthief_presentation.gd) follows the existing `graft_thief` warning and carry bit. Walking roots follow travel even during the toss. A new carry edge asks the existing drop view to refresh immediately to prevent a stale ground marker. The encounter and thief owners still decide contested grabs, escape and item recovery.

**Review.** Open `Incoming_Models/Enemies/Hookthief/Godot Review/Hookthief Review.html` in the local asset review collection for ordinary floor 7, the 1100 × 720 Testing Arena film and the four Workbench → Enemy Presentation → Hookthief actions. Early close-ups caught a flattened amber prop from studio bevel topology and a lingering blue pickup. Use the final PlaySequence and ArenaDetail frames. The two corrected Blender exports matched (GLB SHA-256 `A102D0FF39118DCC9555E010089694598249FA66AE946618D1C1E41B822FBD2B`).

**Checks.** Disposable runs under `.godot/validation/runs/hookthief-1213-<batch>-<fixture>/<fixture>/verdict.json`. All 23 invocations passed across 12 distinct fixtures during development. Initial batch a covered the six b cases plus elites, world presentation and readability. Batch b repeated `enemy_redesign_models`, `dev02_lifecycle`, `hookthief_live`, `hookthief_suspend`, `look_lab` and `enemy_framework_mixed_party` (four peers plus overflow). Batch c checked the marker fix in `hookthief_live`, `actor_presentation`, `loot_revival` and `loot_revival_coop` (two peers). Batch d repeated `enemy_redesign_models`, `world_presentation`, `combat_readability` and `botanical_elites`. Both plans generated, with 287 Focused and 418 Connected checks and no reusable baseline. Only targeted fixtures ran. No package, performance or separate-PC acceptance.

### December 13 · Integrated enemy art, encounters, first expedition and Look Lab

Local main took Gravegraft `220e051` from `04adb0f`. The combined source at `cbcc547` includes the [boss cues](#boss-encounter-visual-tells) (`57041ef`), [Field Study and floor changes](#first-expedition-and-floor-transitions) (`a8d7662`), [Look Lab packs](LOOK_LAB.md#presets) (`9aaccdd`, `348f1cf`, `69506f2`) and the earlier card design baseline (`c2fc741`, already applied as `ab2e82e`). Moonwater remains the gameplay default. The Lab references the same shader. Boss attacks use visual tells while actionable prompts, including revival, use the current world interaction cue.

**Integration evidence.** Godot 4.7.2 imported the isolated checkout. All 18 disposable checks passed on tree `8a7ad86da536a8cb78120e161cd9d312234089a5` in the integration worktree. See `.godot/validation/runs/dec13-integration-a-<fixture>/<fixture>/verdict.json`. The fixtures were `world_guidance`, `combat_readability`, `boss_health_hud`, `boss_phase_fights`, `look_lab`, `enemy_redesign_models`, `gravegraft_live`, `gravegraft_live_coop`, `botanical_elites`, `garden_offerings_preview`, `heart_foundation`, `garden_returns`, `garden_returns_coop`, `wilds_play_floor`, `expedition_statistics`, `network_contract`, `menu_coop`, `combat_readability_coop`. The four `_coop` checks used loopback process pairs. A separate headless pass loaded all 24 preset files through Look Lab without skipped settings (`Gravegraft/Godot Review/Integration/packs.log`). The planner regenerated the mechanics map. Fresh Focused and Connected plans selected 287 and 418 checks with no reusable baseline. Only targeted checks ran. Packaging, separate PCs and fresh rendering performance remain unverified.

### First expedition and floor transitions

Field Study records each trophy type once for the Garden. The first offering awards 5 to 12 Knowledge according to rarity. A repeat leaves the trophy in its original storage. The Heart Offering Tray shows spendable Knowledge after research. The host enforces both the study ledger and inventory custody. Co-op admission checks that peers agree on these study and cargo rules. Bosses remain rare encounters.

Escape pauses a solo Garden or expedition, including combat cooldowns and time credited to the run. The session menu and its nested pages stay interactive. A hosted session continues simulating while a traveler uses the menu. In a live-input check on floor 1 the solo traveler held at 100 HP for 14 seconds beside an enemy, then took damage after resuming. The remapped interact key recovered a dropped stack, and the pouch shortcut protected a named Thorn Bloom Seed.

The first Gate visit leads with the traveler's required focus choice. Weapon details and plant slots follow that choice. The expedition report names cargo kept or lost for the traveling player. Native Ranger runs verified the first-floor clear and a separate defeat that returned the named seed in the safe pouch.

The renderer requests the incoming floor’s imported enemy scenes during terrain construction and retains them across floors. Each actor owns its playback and mutable materials. The first departure skips rebuilding the idle terrain before generating the real floor. Terrain queries reuse work for shorelines and long clear paths. Eight matched guarded floors retained their seeds, encounter epochs, leader positions and combat RNG. On the rendered route with a warm shader cache, floors 2–8 fell from 872 to 387 ms median and from 1,427 to 626 ms worst. A fresh profile still produced a 2.95-second first synchronized draw. See the [floor measurements](RENDERING_PERFORMANCE.md#expedition-floor-transitions).

### Boss encounter visual tells

Boss attack, phase, and recovery cues play through the arena and creature poses. The Orchard uses golden sweep sectors, raised traveling crests and a closing root wall. The Drowned uses pale foam fronts and blue water boundaries as causeways flood and the basin collapses. The Matriarch marks dangerous nursery rows with bone-colored borders and inward teeth as ribs rise and beds awaken. The Bloom uses lilac rings and converging lanes, then sends a visible pulse through its roots as the guardians return.

The same presentation applies to ordinary play, co-op and legacy lair snapshots. Telegraph data still supplies the committed geometry and pose to each viewer. Status captions for player and enemy effects use their ordinary paths, and interaction prompts such as revival still appear during boss fights.

All four live fights passed on the feature branch, and each passed a loopback host and guest fixture. Native gameplay-camera captures confirmed the authored phase and hazard shapes with no combat or phase captions. The focused planner selected all four encounters, legacy fights, world guidance, combat readability and the boss health HUD.

### Gravegraft · December 13 · integrated on local main

`feature/gravegraft-pallveil` starts at local main `04adb0fdfbdd67213e8596672af22b4dc4bf7d21`. The owner chose A · Pallveil and approved moving the Blender study into Godot for review. The [runtime art](../assets/source/ART_CREDITS.md#gravegraft--pallveil) replaces the botanical stand-in only. The existing [interruptible rite, health payment, new combat life and rewardless second defeat](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md#confirmed-life-reanimation-and-gravegraft-ordinary-admission) remain authoritative. The visible strand starts at the sampled drop, follows the confirmed corpse warning and uses the existing sight clipping. The host recovery marker gates the post-cast pose.

**Review evidence.** Open `Incoming_Models/Enemies/Gravegraft/Godot Review/Gravegraft Review.html` in the local review collection. The 1100 × 720 Moonwater film shows two stepped solo Testing Arena runs, first at gameplay distance and then closer. In F4 → Enemies, spawn a single Gravegraft and defeat its included Brambleknot. Leave the site clear. F4 → Enemy Presentation → Gravegraft compares the rite, interruption and desperate lash.

Thirteen disposable fixtures passed with IDs `gravegraft-1213-a-<fixture>` under `.godot/validation/runs/<run-id>/<fixture>/verdict.json`. Units covered `enemy_redesign_models`, `gravegraft_live`, `gravegraft_suspend`, `dev02_lifecycle`, `world_presentation`, `botanical_elites`, `enemy_support`, `support_rite_responses`, `combat_readability` and `support_deaths`. Independent local host and guest pairs passed `gravegraft_live_coop`, `support_rite_responses_coop` and `combat_readability_coop`. The first render preflight stopped without the ignored navigation DLL. The working copy used main's matching local binary for all tests and successful captures. A repeated export matched byte for byte. Planner previews in the fresh worktree include unrelated uncached suites. These are targeted source and rendered results only. Packaging, separate PCs and frame-time acceptance remain untested.

### Seamroot and Lanternmaw · December 13 · integrated on local main

Local main fast-forwarded from `37baa045ec4b0f424b1a1534ca77820da51f1408` through Seamroot `e7e1bc137e91887aca75c885d7e38fb2ec8e764d` to Lanternmaw `c8ecdf065e9f6fe47d3eb3efcb62060dbaa7da41` with owner approval. Both models are available in ordinary encounters and in the Testing Arena under F4 → Enemies and F4 → Enemy Presentation. The title imports, project settings and temporary native lock file retained their original hashes.

Five disposable main-checkout checks passed at the integrated gameplay commit. See `.godot/validation/runs/lanternmaw-main/<fixture>/verdict.json` with run IDs `lanternmaw-1213-main-<fixture>` for `enemy_redesign_models`, `seamroot_live`, `lanternmaw_live`, `seamroot_live_coop` and `lanternmaw_live_coop`. Both co-op fixtures used independent local host and guest processes. No packaged, separate-PC or performance acceptance is implied.

Thirteen of nineteen regular enemy models were integrated at this checkpoint. Gravegraft and Hookthief followed on December 13. See the latest handoff above for remaining art passes. Root Shepherd stays reserved.

### Lanternmaw · December 13 · feature evidence

`feature/lanternmaw-split-husk` builds on the Seamroot feature `e7e1bc137e91887aca75c885d7e38fb2ec8e764d`. The owner selected C and approved the [Split Husk study](../assets/source/ART_CREDITS.md#lanternmaw--split-husk) for Godot. [Presentation](../lanternmaw_presentation.gd) reads the [existing separate body, harvest lure, pull and bite](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md#physical-lure-and-lanternmaw-ordinary-admission). The runner flexes from the turning body to the contact point. The rootstock keeps its shader when Stage applies generic enemy tint. No change to the AI, combat, loot, network or save contract.

Eight targeted disposable fixtures passed. Run IDs are `lanternmaw-1213-<letter>-<fixture>` under `.godot/validation/runs/lanternmaw-<letter>`. Use `a` for `dev02_lifecycle`, `enemy_redesign_models`, `botanical_elites`, `plant_growth_models` and `world_presentation`. Use `c` for `lanternmaw_live`, `lanternmaw_suspend` and `lanternmaw_live_coop`. The map was regenerated. Focused and Connected were selection previews before the fixture follow-up.

The two original co-op runs (`a`, `b`) timed out. A trace showed that the guest lost its session during the host's synchronous search through 29 procedural floors, before the host published the bait. Polling the peer between attempts kept the same roster identity and all original assertions. Only the two-process fixture requests polling. It also checks the guest crop and lamp against the replicated contact. The first Arena render caught a tint override, and a draft lab assertion reused a local variable name. Both were corrected before the final captures and fixture runs.

Open `Incoming_Models/Enemies/Lanternmaw/Godot Review/Lanternmaw Review.html` in the local asset collection. The movie shows stepped solo Testing Arena combat twice at 1100 × 720 with staged player positions, first at normal distance and then with a closer lens. Use F4 → Enemies → Lanternmaw for live play or F4 → Enemy Presentation → Lanternmaw for the three paired previews.

### Seamroot · December 13 · feature evidence

`feature/seamroot-copper-plum` starts at local main `37baa045ec4b0f424b1a1534ca77820da51f1408`. The owner approved [Copper and Plum](../assets/source/ART_CREDITS.md#seamroot--copper-and-plum) for Godot testing. The [live model](../seamroot_presentation.gd) reads the existing marked exit, real landing, separately committed lash and recovery. The targetable knot stays at the origin until relocation. The seam deals no damage. No changes to the encounter, rewards, saves or neural framework.

Seven disposable checks passed in `.godot/validation/runs/seamroot-b`, IDs `seamroot-1213-b-<fixture>` for `enemy_redesign_models`, `seamroot_live`, `seamroot_suspend`, `botanical_elites`, `world_presentation`, `dev02_lifecycle` and the independent host/guest `seamroot_live_coop`. The first DEV02 run in `seamroot-a` caught an assumption in the new test about the initial gather frame. It now checks interpolation at the sampled warning time and the raised crown separately. Map regenerated. Focused and Connected were previews only.

Review `Incoming_Models/Enemies/Seamroot/Godot Review/Seamroot Review.html` in the local asset collection. Stepped Godot 4.7.2 solo Arena footage includes a real dodge, pursuit and a separate lash. F4 → Enemy Presentation → Seamroot offers three in-place studies.

### Coilpod · December 13 · integrated on local main

The owner approved [Ivory Rift](../assets/source/ART_CREDITS.md#coilpod--ivory-rift) after reviewing the extended lashes in the Testing Arena. Local main fast-forwarded from `d17168561dab513ccc40b664f3f861a716a59f07` to `0ca1fa879b7de64b3e983948d7bbcdeb4c0c4a63` on `feature/coilpod-ivory-rift`. The two title imports, `project.godot` and temporary native lock file retained their original hashes.

Three post-integration checks passed under `.godot/validation/runs/coilpod-main` with disposable profiles. Run IDs are `coilpod-1213-main-enemy_redesign_models`, `coilpod-1213-main-coilpod_live` and `coilpod-1213-main-coilpod_live_coop`. The last used independent host and guest processes. See below for the feature checks and review captures.

**Prior handoff · Seamroot** (`seamroot`, floor four). Choose a direction from the local review collection in `Incoming_Models/Enemies/Seamroot` before building the standalone Blender study. The three plates are A · Ironburl, B · Ghostlace and C · Redwake. Compare the low crawl, the separate roots breaking through the soil and the single braid drawn back to sweep. Preserve the [marked exit and independently warned lash](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md#certified-landing-and-seamroot-ordinary-admission). The seam itself deals no damage. Review animation before Godot integration.

At the Coilpod checkpoint, eleven of nineteen models were integrated. The owner resumed the art pass with Blender after the December 6 Meshy deferral. Root Shepherd stays reserved.

The former `hollowback` placeholder now uses a single 6,224-triangle surface and twelve coordinated poses. The existing warning supplies facing, radius and span. The upper and middle tendrils strike independently. The shell stays open during the real vulnerable recovery. Restoring that state without a preceding windup skips the lash. The third vine stays curled. The catalog ID, armor, targeting, damage, trophy, progression, saves and neural framework are unchanged.

In **Developer Testing Arena → F4 → Enemies**, spawn a single Coilpod with attacks on. Dodge during its first tell and watch the second lock face the new position. Under **Enemy Presentation → Coilpod**, select either lash, pause and step. The local review folder `Incoming_Models/Enemies/Coilpod/Godot Review` contains `Coilpod Review.html`, `Coilpod Arena.mp4` and `Coilpod Pursuit.mp4`. The videos are stepped solo Godot 4.7.2 Compatibility captures under Moonwater at 1100 × 720. The first shows normal and closer views. The second shows movement, evasion and renewed targeting at normal distance. These are visual checks. Packaged, performance and separate-PC checks remain outside this review.

Two GLB exports matched byte for byte. Initial scratch reimport churn was cleared, the ignored navigation DLL was verified against main and the final import was clean. The recording harness now handles removal of a released attack and observes the automatic second cast. Seven source fixtures passed under `.godot/validation/runs/coilpod-a` with run IDs prefixed `coilpod-1213-a-` and suffixed by `enemy_redesign_models`, `dev02_lifecycle`, `coilpod_live`, `coilpod_live_coop`, `coilpod_suspend`, `botanical_elites` and `world_presentation`. Co-op used an independent headless host and guest. The model and lifecycle checks passed again with prefix `coilpod-1213-b-` in `coilpod-b` after turning the upper lash across the Workbench camera.

The first previews assigned the sector to the wrong file, obscuring the Orchard match. Registering it under `enemy_attack.gd` before Orchard restored both. The review harness also needed to expect the pair fixture only in Connected. The regenerated map and final previews in `.godot/validation/coilpod-{focused,connected}-verified.json` resolve all scopes with 287 unit and 418 connected selections in the uncached checkout. These are plan counts. Only the focused fixtures above were run.

### Mantlefern · December 13 · integrated on local main

The owner approved [Weeping Arch](../assets/source/ART_CREDITS.md#mantlefern--weeping-arch) after seeing the full-size arch in the Arena. Local main fast-forwarded from `309b365608a485eabd2a6d8e0d07e766eea1c4f1` to `cd25e032f16e70b80a13e66f99f7a1b47dbae85b` on `feature/mantlefern-weeping-arch`. Ten regular enemy models are integrated. The two title imports, `project.godot` and temporary lock file retained their original hashes.

On main, `mantlefern-1213-main-mantlefern_live` and `mantlefern-1213-main-mantlefern_live_coop` passed with disposable profiles. The first model check stopped before launch because the results directory already existed. The isolated rerun `mantlefern-1213-main-retry-enemy_redesign_models` passed under `.godot/validation/runs/mantlefern-main/enemy_redesign_models`.

The subsequent Coilpod review above supersedes the earlier concept selection request.

The former `willow` placeholder has a dedicated presentation branch in Stage. It respects the existing active screen position and facing even during a grasp. A bow hit may displace the enemy. The arch now folds with the recoil, retaining its last facing. Catalog identity, damage, break threshold, root grasp, rewards, saves and the neural framework are unchanged.

Use **Developer Testing Arena → F4 → Enemies → Mantlefern**, one enemy with attacks enabled. Turn off movement to hold a lane and use the Vine Bow. Check the exposure at each end, the spill after sufficient damage and the new planting. **Enemy Presentation → Mantlefern** also has front and side views with pause, stepping and independent shader controls. Review media in `Incoming_Models/Enemies/Mantlefern/Godot Review` includes `Mantlefern Review.html` and `Mantlefern Arena.mp4`. These are stepped solo Godot 4.7.2 Compatibility captures at 1100 × 720 under Moonwater, first at ordinary gameplay distance and then closer. The two runs use different angles. No frame-rate, release or separate-PC claim.

The close-up and normal-camera runs show two Vine Bow hits, a spill and a fresh screen. The additional `FlankLane` capture used a controlled second enemy. A shot 1.12 m off axis hit Mantlefern for 9 while the sheltered Brambleknot remained at 32 HP. From the side a shot reduced Brambleknot to 23 HP, with Mantlefern still at 39 HP and its screen active. The ground ring remained visible when the protected body was hidden.

Two exports of the thicker final arch matched byte for byte. One editor reimport reported MD5 read errors and rewrote nine unrelated generated texture sidecars. Their original generator settings were restored in this worktree. The follow-up import was clean and no unrelated asset changes remain. The Focused and Connected previews selected 287 and 418 suites in the new checkout. Seven targeted source checks passed on the first mesh and again on the final mesh. Find final verdicts under `.godot/validation/runs/mantlefern-b/<fixture>` on this branch with run IDs `mantlefern-1213-b-` plus `enemy_redesign_models`, `dev02_lifecycle`, `mantlefern_live`, `mantlefern_suspend`, `world_presentation`, `botanical_elites` or `mantlefern_live_coop`. The last used independent host and guest processes to check the guest's material, facing, active state, root grasp and loss of cover.

### Pollenveil · December 13 · integrated on local main

The owner approved the Arena preview. Local main fast-forwarded from `6141aae54343770f7bd4370d5d4580b4f6d789d2` to `636aa1553d96228944c3c6135d45215c1f4a01c9` on `feature/pollenveil-lace-wake`. After integration, `pollenveil-1213-main-enemy_redesign_models`, `pollenveil-1213-main-pollenveil_live` and `pollenveil-1213-main-pollenveil_live_coop` passed on main with disposable profiles. The two title import files, `project.godot` and the temporary lock file retained their original hashes. Nine regular enemy models are integrated.

The owner selected Lace Wake C and approved the Blender forms. The [optimized flower](../assets/source/ART_CREDITS.md#pollenveil--lace-wake) retains `bellcap`. Four root poses track travel. The planted support state opens the cup and starts the pollen. Losing the escort stops the plume immediately. Existing field membership, effects, ownership, elite scaling, saves and rewards are unchanged. The three markings distinguish Movement (alternate green), Recovery (every petal amber) and Slowing (violet pairs).

In the Developer Testing Arena choose **F4 → Enemies → Pollenveil**, quantity three in a line. Leave attacks on and freeze movement to hold the support fields around the escort. Use **Enemy Presentation → Pollenveil → Animation / Action** to inspect one strain, pause, step and compare styles. Local media in `Incoming_Models/Enemies/Pollenveil/Godot Review` includes `Pollenveil Review.html`, `Pollenveil Arena.mp4`, `FinalSequence`, `CloseDetail` and `FinalLab`. Godot 4.7.2 Compatibility, Moonwater, 1100 × 720, stepped solo capture. The movie shows ordinary distance followed by a closer camera. No packaged or performance claim.

The initial capture setup lacked the ignored native navigation binary. The matching local main binary restored the normal fixture environment. Two exports matched byte for byte. The Focused and Connected plan previews selected 287 and 418 suites in the fresh checkout without blockers. Seven targeted source checks passed under `.godot/validation/runs/<fixture>` with run IDs prefixed `pollenveil-1213-a-` and suffixed by `enemy_redesign_models`, `dev02_lifecycle`, `pollenveil_live`, `pollenveil_suspend`, `world_presentation`, `botanical_elites` and `pollenveil_live_coop`. The last used independent headless host and guest processes, including the guest's strain, plume, opening and release.

### Blightbell · December 13 · integrated on local main

The owner approved the Testing Arena preview. Local main fast-forwarded from `9547a8e5f356065f2e5494b0b5e61029ef620c9c` to `26f927781e7d646a9afb078e6a25921cc57792fb` on `feature/blightbell-high-cast`. The [optimized flower](../assets/source/ART_CREDITS.md#blightbell--widows-veil) uses the existing `orchid` identity. In the Developer Testing Arena use **Enemies → Blightbell** for a live cast or **Enemy Presentation → Blightbell → High cast · side view** for isolated playback. The preview bead illustrates the motion. In combat, each accepted spore pool supplies the destination and activation time for one arc. Host damage, eligibility and rewards stay with the existing encounter.

In the Blightbell feature worktree, `.godot/validation/runs/blightbell-1213-` prefixes the following verified source runs. Group `a-` includes `enemy_redesign_models`, `dev02_lifecycle` and `enemy_framework_live_coop`. An initial `a-enemy_framework_live` parse error in the new assertion was corrected before the passing `b-enemy_framework_live` run. Group `b-` also covers `botanical_elites`, `enemy_framework_suspend` and `world_presentation`. Group `c-` covers `enemy_framework_player_attacks` and `enemy_framework_mixed_party` with four participants and overflow refusal. The first plan exposed four retained fragments split by new presentation code. Isolating the additions in the test map preserves those matches. The refreshed Focused and Connected plans have no blockers (287 and 418 selections in a fresh worktree). The feature run covered the nine focused fixtures above.

After integration, main passed `blightbell-1213-main-enemy_redesign_models`, `blightbell-1213-main-enemy_framework_live` and `blightbell-1213-main-enemy_framework_live_coop` with disposable profiles. Both title import edits, `project.godot` and the existing temporary native lock file retained their original hashes. Eight regular enemy models are now integrated. The later Pollenveil entry supersedes the initial concept request.

Local media under `Incoming_Models/Enemies/Blightbell/Godot Review` includes `Blightbell Review.html`, `Blightbell Arena.mp4`, `Old` and `FinalSequence` at the same distance, `FinalDetail`, `Elite` and `Lab`. Godot 4.7.2 Compatibility, Moonwater, 1100 × 720. These are stepped solo captures. Multiplayer checks were headless. No release or frame-rate claim.

### Mouldmass · December 13 · integrated on local main

The owner approved the Godot preview. Local main fast-forwarded from `034e7b7` to `9bc366e76acc303c137e1423b2ff575ff5063442` on `feature/mouldmass-rootglass`. The December 6 art deferral still applies to the other pending enemies. Review the [optimized model](../assets/source/ART_CREDITS.md#mouldmass--rootglass) in the Developer Testing Arena. Use **Enemies → Mouldmass** for live combat or **Enemy Presentation → Mouldmass** for paired playback, pause and frame stepping. The private viewer centers a reference rush. In live play `gallhorn` uses the existing wake, leading hit and shrinking slowdown hints. Only the contact band brightens on the leading edge. Combat, rewards and save records are unchanged.

Source checks in `.godot/validation/runs` use prefix `rootglass-1213-`. The initial `a-enemy_redesign_models` identified a retained hidden stone scale. Resetting the hidden transforms passed `b-enemy_redesign_models`. Also passed `b-mouldmass_live`, `b-mouldmass_live_coop` (host and guest), `a-dev02_lifecycle` and its repeat `b-dev02_lifecycle`, `a-mouldmass_suspend` and `a-world_presentation`. Local review media under `Incoming_Models/Enemies/Mouldmass/Godot Review` includes the previous model in `Before`, the final native stills in `Arena`, a self-contained `Mouldmass Review.html` and `Mouldmass Arena.mp4` at ordinary distance followed by a closer camera. These are stepped solo Arena captures at 1100 × 720 on Godot 4.7.2 Compatibility with Moonwater. No release or performance claim. After integration, `rootglass-1213-main-enemy_redesign_models` and `rootglass-1213-main-mouldmass_live` passed on main with disposable profiles. Mouldmass is complete. Await owner direction before starting another enemy.

### Moonwater gameplay default · December 13

The owner selected Moonwater as the provisional gameplay look. [Moonwater](../assets/shaders/moonwater.gdshader) grades the Garden, Wilds and Developer Testing Arena under the gameplay HUD in [the shared world scene](../world.tscn). The separate title vista retains its own lighting. Load Moonwater in the [Look Lab](LOOK_LAB.md#moonwater) for adjustment and comparison.

Focused runs `moonwater-1213-plant_growth_models`, `moonwater-1213-gameplay_ui`, `moonwater-1213-world_presentation`, `moonwater-1213-lab-final` and the two-process `moonwater-1213-coop` passed. Render run `flora-158b449db5` under the local `PlantReview/ArtDirection` evidence folder covers the Garden, Outer Grove and all four boss arenas in GL Compatibility at 1100 × 720. The coat still recedes in dark areas. Performance on other graphics hardware remains open.

### Botanical shader review · December 12

The isolated `feature/botanical-shader-packs` branch starts from the merged plants and their handoff, `6dbcf4c`. The [three editable Look Lab studies](LOOK_LAB.md#botanical-shader-review) are ready for owner comparison. The Connected preview selected only `look_lab`. It passed as `botany-1212-look_lab`. The subsequent Moonwater decision above supersedes the review.

### Plant species models · December 12

Local `main` fast-forwarded from `3ed2796` to `04a3b87685e486015dee50fc1ba5e13912c40835` on owner approval. The [24-species collection](PLANT_MODELS.md) covers four stages, Garden and Wilds plants, decoys, temporary fields and discovery portraits. The [art pass](PLANT_MODELS.md#review-evidence) passed 12 focused suites and 121 validator tests. The merged checkout passed `plant_growth_models` again under `plant-main-1212`. All four pre-existing pending files retained their hashes. Enemy model production was deferred at this checkpoint.

### Expedition weapon cards and plant synergies

The expedition catalog has 184 card identities. Each of the 15 weapons gains two starting techniques. Eight more cards build on acquired mechanics, and nine reward specific combinations of equipped parts. A timed Vine Bow shot can unlock a second pin, and a Frost Form rupture can redirect the owner's open Rime Bloom. The host resolves card purchases and combat effects through the existing expedition ledger and combat owners. See the [card authoring guide](UPGRADE_CARD_AUTHORING.md).

At a fresh checkpoint with all three plant slots filled, the eligible pool ranges from 19 to 38 cards with a median of 27. The census covered all 15 weapons, three starting focuses per class and one representative per primary affinity per slot. Each checkpoint offers up to three distinct cards before rolling rarity. Parent unlocks, capped copies and the two active-card slots change the pool over time.

Pinned Godot 4.7.2 passed the checkpoint catalog and lifecycle fixture (1,351 checks), new weapon, follow-up and synergy fixtures, and co-op checks for guest purchases and combat effects. Rendered checks covered Briar Pin under Reduced Motion, the rear Scythe strike, redirected Rime Bloom and the three-part offer at 800×600. All 121 validator self-tests passed. This checkpoint covers local source integration.

### Botanical trophy grafts

The 19 ordinary monsters, four expedition bosses and the Stalkling each supply a distinct trophy and adaptation. Existing Shepherd Knot stock becomes Stalkling Sprouts in the same inventory slot. The retired enemy's familiarity stays in its original profile slot. The altar reveals carried or acquired adaptations and allows one purchase per traveler per altar across the expedition. The host rolls once per floor at 12.5% plus 5 percentage points per consecutive miss and resets the chance on spawn. See the [species and graft table](GRAFTING.md#current-altar) and [reward rules](MONSTER_REWARDS.md).

For the randomized altar update, 17 targeted Godot 4.7.2 suites and 121 validator self-tests passed. Checks cover a first-floor spawn, the seventh and eighth purchases, guest visibility and payment, and separate process restarts after both a spawn and a miss. The altar was rendered at 1100×720 and 800×600.

Godot 4.7.2 passed 29 targeted source suites, including 195 graft checks. The fixtures cover earning a private trophy, buying its graft and using it in combat, two- and four-player purchases, and replay rejection. Separate restart and rejoin fixtures cover the owner's receipt, remaining stock and used altar. Native renders covered the inventory and altar at 1100×720 and 800×600, and Bloom Corona's multi-target feedback in combat. All 121 validation-tool tests passed. The Connected preview resolved every scope anchor and selected all 413 suites in the fresh worktree. Full Connected execution and packaged release verification were outside this local source integration.

### Project-specific Codex skills

The [repository instructions](../AGENTS.md#repository-local-codex-skills) route validation, Godot API and visual QA, asset work, and local Git integration to four repository-local skills. The Godot lookup reads the installed 4.7.2 build and caches its offline API dump under `.godot`. The existing fixture, co-op, and release gates remain authoritative. Godot and Blender MCP remain outside this milestone.

Codex discovery and invocation, offline API lookup, focused fixtures, and Windows resource-pack exclusions passed. The [scope reconciliation](VALIDATION_SCOPE_RECONCILIATION.md#2026-12-09-title-settings-party-hud-shader-and-field-guide-scopes) cleared all 22 unmatched anchors. The canonical planner and 13 ownership probes passed. The tooling implementation remains at `d44ecc9`.

The owner authorized local promotion of the recovered baseline. Main fast-forwarded from `2a0f7db` to the verified implementation at `f5b971a`. The tooling and scope commits remain separate. All 15 pending main edits and the installed executable retained their original hashes.

The [baseline recovery evidence](CONTINUITY_EVIDENCE.md#agent-skills-and-baseline-recovery--december-9-2026) records complete Connected and VerifyOnly acceptance on Godot 4.7.2, including fresh packaged solo and party results and the four-peer network smoke. That evidence covers the recovered implementation.

### Walking Orchard texture imports

The [Orchard texture checkpoint](CONTINUITY_EVIDENCE.md#walking-orchard-texture-imports--december-9-2026) integrates the 12 pending Walking Orchard texture settings. The pinned Godot build preserved the approved import files and generated all 12 desktop VRAM textures. Connected source verification and the normal gameplay camera comparison passed.

### Upgrade Card acquisition

Checkpoints can offer eligible Upgrade Cards throughout the expedition. The card ledger keeps individual copy limits, Unique restrictions and two active-card skill slots. The checkpoint shows the total claimed. See the [checkpoint contract](COMBAT_BALANCE_MILESTONES.md#approved-card-and-progression-design).

Local `main` integrated the review of all 137 card descriptions and their combat consumers at `bcfa5df`. Details opens at the first rule. Dark Echo is spent on inward compression, Spellcharge requires an actual target, and the Water cleanse reaches allies inside the visible wash. Prepared effects follow their owner until spent or expired. Follow the [card authoring guide](UPGRADE_CARD_AUTHORING.md) for copy budgets, units, eligibility, feedback and regression checks.

All 24 trophy mappings keep their item and species IDs. The Wilds altar now accepts Coilpod Shell for Coil Snare and Mantlefern Sinew for Fern Ward. Both use the existing expedition graft ledger. See the [altar and effect rules](GRAFTING.md#current-altar).

The 1,106-check card fixture covers the 13th card and its saved receipt. All 18 two-player and party fixtures across the nine affinities passed with 63 peer verdicts. Solo and multiplayer altar purchases, suspend/resume, ruleset mismatch rejection, the four-player connection smoke and all 121 validator self-tests passed. Native Godot 4.7.2 checks cover the checkpoint at 1100×720 and 800×600 and persistent effects with Reduced Motion. The Connected preview found all scope anchors and selected 409 of 413 suites. Some unrelated suites reach card and trophy definitions through shared resources. This checkpoint has targeted gameplay evidence. Full Connected and packaged release acceptance remain outstanding.

### Original Look Lab shader packs

The developer [Look Lab](LOOK_LAB.md#original-shader-packs) includes ten original owner shaders and their editable presets. They cover the five class palettes and the Heartwood, Rainstone, Pollen Drift, Rootcut and Understory treatments. The packs are available in the Lab's Shader and Preset dropdowns.

### Garden Vista

The title keeps its navigation on the landing. Play, Characters, Co-op and Settings open independently, and Back to Title or Escape returns focus to the corresponding title action. Canceling character customization returns to the roster. In title Settings, Back to Title discards pending edits and Apply saves them.

Pinned Godot 4.7.2 checks covered navigation at 1100×720 and 960×540. Ten targeted fixtures passed, including save recovery and the host/guest Rejoin Card. The separate menu co-op fixture connected and completed grafting, then reproduced the existing guest strike failure on two runs.

Play, Characters and Co-op share bark-brown controls with brass primary actions, a pale focus outline, and clay-colored destructive actions. Character selection keeps its class accents. The title theme also covers traveler dropdowns and the creation, save review and recovery dialogs.

Godot 4.7.2 rendered 13 title-menu states at both 1100×720 and 960×540. Eleven targeted fixtures passed, including real co-op join and rejoin. The menu co-op fixture can intermittently miss its combat target after joining when the enemy walks out of reach during the graft interaction. This also reproduced on the pre-palette baseline at `2282a13`.

The standalone title uses the starting Garden terrain and dormant Heart in a live scene. Fireflies drift through the clearing, the pond ripples, and the camera moves slowly. The title scene runs independently of the selected save. It pauses when another page opens and holds still with Reduced Motion enabled or Ambient Motion off. Play opens the dedicated Garden and traveler page.

The start menu, settings controls, co-op rejoin, and Drowned terrain fixtures passed. Native checks covered animation, the motion preferences, Play, Characters, Co-op, Settings, Back, Escape, and layout at 1100 by 720, 800 by 600, and 520 by 390. This closes the player-facing UI audit.

### Return Card

The expedition Return to Title fallback opens the Return Card. Keep exploring returns to play. The card and the ordinary abandonment review only mention Returning Root deliveries after the current Garden has unlocked the research. The guest reads the host Garden’s shared research.

Gameplay UI, expedition forfeiture and guarded co-op checks passed. The co-op fixture verified that shared research updates the open guest card. Native checks confirmed the full card, initial Keep exploring focus and Escape with research locked and unlocked at 1100 by 720, 800 by 600 and 520 by 390. This closed the expedition exit review.

### Older-save Review Card

The title menu uses the Review Card for older-save imports and one-time personal inventory assignment. Import explains where eligible copies go and keeps the originals. Inventory assignment identifies the Garden and the receiving traveler, explains the permanent personal transfer and keeps shared resources in the Garden. Inventory assignment applies to the save paths and versions reviewed on the card.

The focused import, stale assignment, menu, world guidance and guarded co-op rejoin fixtures passed. The assignment check confirmed the exact recipient, shared stock and recovery bytes. Native rendering and Escape passed at 1100 by 720, 800 by 600 and 520 by 390. The broader inventory custody suite repeated the same six assertions on the previous local main. Deferring proximity cue allocation until the world enters the scene tree cleared the preflight teardown leaks.

### Garden Frontier Map

Garden Development's Expansion tab shows the owned boundary and exact reclaimable areas. Select a frontier by clicking or tapping inside its shape, or use the arrow keys after focusing the map. The selected area also highlights in the Garden. The quote shows usable ground, the Growth Energy cost, and the remaining balance or shortfall before confirmation.

Garden layout persistence, construction inventory and experimental terrain co-op checks passed. Native Garden checks covered real clicks, keyboard navigation and affordability at 1100 by 720, 800 by 600 and 520 by 390.

### Salvage Card

Garden Development confirms deconstruction in the Salvage Card from either Inventory or Placed. It identifies the selected structure and shows its original Growth Energy and material receipt. A planted bed shows the harvest requirement with confirmation disabled. Cancel closes the review and a changed inventory revision requires a fresh quote.

The Garden construction fixture passed for placed and stored receipts, planted beds, cancel, and a stale quote. The cultivation structures co-op fixture and gameplay UI checks passed. Native checks confirmed long receipts, initial Cancel focus and Escape at 1100 by 720, 800 by 600 and 520 by 390.

### Disconnected party row

The Wilds party HUD keeps a disconnected traveler's name and expedition class visible in their party order. The row reads Disconnected while the expedition retains their place. Rejoining restores live health. Settling the expedition removes the row. The host shares only the party fields required to display it.

The two-peer fixture passed in guarded and legacy save modes. It exercised real transport loss, return to the same expedition through the Rejoin Card, and clearing the row at settlement. Party readiness, guest replication, world replication, gameplay UI and expedition suspension checks also passed.

### Rejoin Card

Losing an established host connection opens a Rejoin Card with the original traveler and endpoint. The card uses the normal Crossing Card and admission checks, including save authorization and inventory custody. It checks the saved traveler before opening a connection and keeps the offer through a failed or canceled attempt. After admission completes, a later voluntary exit returns through the usual title flow.

The two-peer fixture passed after an ordinary host restart and a guarded disconnect with personal inventory held. It covers cancel, replacement of the selected profile, and the original traveler and endpoint on admission. Native captures verified the card and Escape at 1100 by 720, 800 by 600 and 520 by 390. The older expedition outcomes fixture stopped before the guest entered the Wilds on both the prior local main and this branch.

### Traveler List

Characters opens a scrollable list with a class-colored row for each traveler and one live portrait for the selected profile. The portrait shows the traveler’s actual appearance, current class and level. Selection carries into Play and Co-op. Create Character and Customize open the character editor. Delete uses the Save Ledger, and a profile that needs recovery retains its review action. Back and Escape return to the page that opened Characters.

Title navigation, roster, menu controls, guarded persistence, backend refusal and save recovery checks passed. A native fixture exercised eight slots, selection, rotation, character actions and Escape at 1100 by 720, 800 by 600 and 580 by 420.

### Save Ledger

Garden deletion, character deletion and Garden replacement show the selected save’s name and status, the effect of the action and the recovery copy. Replacement keeps the optional new Garden name. Cancel and Escape clear the pending action. Guarded save failures remain visible in the ledger and disable confirmation until the player opens a fresh review.

The delete, roster, menu controls, production persistence, legacy mutation and Save Recovery Card fixtures passed. Native renders verified the three confirmations and Escape at 1100 by 720, 800 by 600 and 420 by 375. The guarded title fixture passed its assertions and reproduced the same shutdown resource leaks on the previous local main.

### Inventory Quick Tags

Hovering over an inventory stack shows its rarity, storage location and quantity. Seeds, parts and trophies also get a short use hint. Garden stacks show available and reserved counts. Plant parts and trophies show their attributes from the item catalog, and trophies list their monster tags separately. Equipped parts show the slot name. Selecting an item still opens its detailed description.

The inventory grid, party inventory, detached build UI and gameplay UI fixtures passed. Native hover renders verified part attributes and compact sizing in the Garden and Wilds inventory views at 1100 by 720 and 800 by 600.

### Inventory Transfer Rail

Selecting a stack shows its usable quantity, reservations and transfer direction beneath the compact grid. Players can enter an amount, adjust it with the step buttons, or choose All to move the usable quantity. In the Wilds the rail protects items in the safe pouch or returns them to the backpack. Storage permissions and pouch limits disable blocked actions and show the reason. Inventory counts update from the existing transfer result.

Inventory grid, party inventory and detached build UI fixtures passed. A targeted two-player check verified guest withdrawals and the confirmed quantities. Native Garden and Wilds renders checked the compact rail at 1100 by 720 and 800 by 600. The older inventory custody co-op fixture reproduced its recipe and replication failures on the pre-change main.

### Ally revival Ground Ring

A thin amber Ground Ring marks the fallen traveler within a standing teammate’s reach. The nearby prompt uses the configured Interact binding and shows that the ally loses maximum HP. A muted ring identifies a blocked revival with its reason. The ring clears when the target leaves reach, revives, or an overlay interrupts interaction. Guests use the visible floor’s geometry to find the target, and the host still authorizes revival.

World guidance, gameplay UI and revival fixtures passed. Native windowed renders checked body alignment at 1100 × 720 and 520 × 370. Loopback co-op verified cue placement and clearing for each peer and host-authorized revival.

### Expedition entry

New expeditions begin on Floor 1 of the Outer Grove. The Wilds Gate handles class, equipment and cargo preparation. The party reaches the Sable Mire and Hollow Below as it clears each biome. Biome clears and records remain in Garden saves, and Continue Expedition restores the biome and floor from a suspended run.

Expedition participation, party readiness and release-party fixtures covered progression and departure. A disposable expedition saved through the previous Sable Mire shortcut restored its biome, floor and combat state in the updated build, with the prior biome clear retained.

### Ready Roster

Garden departures and Wilds floor advances show the destination and each traveler’s class and readiness in a compact card. Confirm at the gate or withdraw an existing confirmation from the same button. The guest uses the displayed floor’s gate to offer the action, and the host remains authoritative for all votes, upgrade choices and travel. Extraction uses its dedicated Vote Card.

The gameplay UI, party readiness and two-player co-op fixtures passed. The four-player release fixture passed during integration. Native renders checked both contexts with four travelers and verified clearance under the floor trail on the standard canvas.

### Crossing Card

Joining shows the selected traveler, class color and attempted host endpoint. The Crossing Card marks each completed step and highlights the network session's current step, through connection, compatibility, character registration and Garden loading. Cancel join and Escape follow the same cancellation path. A timeout returns to the existing Co-op retry form with the endpoint and traveler retained.

Native renders checked the entire checklist and cancel focus at 1100 × 720, 500 × 370 and 360 × 344, including a long bracketed IPv6 address.

### Garden Invite Card

The host opens Share your Garden from the Game Menu. The Invite Card shows the saved Garden name, admitted traveler count and whether new guests can join. It starts on Same network with the host’s listening port and offers a choice when several local addresses are available. The Over the internet tab accepts a public IP with an optional external port. Both tabs use the existing endpoint parser. When no network address is available, the card identifies the loopback address as usable only on the host computer.

Endpoint, two-player menu and four-player title fixtures passed. Native rendering checked both tabs at 1080 × 720, 510 × 380 and 360 × 410.

### Heart interactions and save recovery

A class selection or a valid host research request made within reach of the dormant Heart uses the same First Awakening as Interact before saving the selection. The portal still requires a committed awakening. The Developer Garden's selected-technology tool prepares the starter layout alongside its prerequisites inside the Garden transaction so it can preview the chosen reveal from a dormant slot.

The unchanged production fixture passed the Seed Conservation rollback and commit, the Irrigation rollback and cleanup cases, and the single recovery acknowledgment. The unchanged four-player fixture verified a failed guest class write, host acknowledgment, reconnect reconciliation, harvest, departure and extraction. The solo and co-op First Awakening fixtures continued to block use of the weathered gate before the Heart interaction.

### Save Recovery Card

The title lists affected Gardens and travelers before a recovery action. Save details opens the relevant file paths. Existing interrupted transactions still use their verified journal or receipt.

Each guarded slot commit keeps a checksum-bound copy of the exact committed Garden or character bytes. The journal remains in place until the copies match. Recovery can finish that work after an interruption, and an intentional deletion retires its copy. For a missing or invalid primary, the card can restore its verified copy after checking the selected files again under the save lock. Readable damaged originals are archived first. Existing saves acquire a copy on their next committed write.

Focused fixtures covered a damaged Garden, a missing traveler, a damaged backup, an interrupted backup update, and intentional deletion. Native checks rendered the card with file details at 1080 × 720 and 550 × 370. Legacy recovery and two-player readiness passed. The later Heart interaction repair resolved the pre-existing production Developer Garden and four-player candidate failures.

### Extraction Vote Card

Extraction shows a live roster of votes in a non-modal card beside the lower-right satchel. Pickups and movement stay available throughout the vote. The card moves clear of the expanded Corner Chart and gives pickup receipts space above it. Standing players agree at the gate, and fallen players retain their existing remote vote. The final unanimous vote still settles the party together.

The two-player fixture walked away from the gate, picked up a ground item with Interact, returned, and agreed. The picked-up item made it into the returning traveler’s reserves. Native comparisons at 1100 × 720 and 550 × 370 checked the card against the satchel, skill bar, expanded chart and pickup receipts.

### Wilds Bestiary Encounter List

The Bestiary uses a list of the active traveler’s encountered enemy names and a live 3D model. It uses the existing enemy presentation factories, including the shared boss models. The viewer measures the visible mesh bounds in the pivot’s local space, offsets the model to the center, and frames every rotation from the same camera. Drag, touch, arrow buttons and focused Left and Right keys rotate the selected model. New sightings preserve the current selection and orientation.

The catalog fixture confirms every model is centered across a full turn. Native rendering checked rigged, floating and boss bodies at 1100 × 720 and 550 × 370. The shared enemy models and Orchard co-op were also checked.

### Expedition Exit Sheet and returning guest builds

The Game Menu opens one Leave expedition sheet. Solo players and hosts can Save & Quit, and guests can disconnect and rejoin the same host with the same traveler while the expedition remains available. Abandonment opens a review showing the rewards and cargo it forfeits. Ending a party expedition with only disconnected travelers remains a separate choice.

A ticketed guest resumes with the expedition’s class, equipment, skill tree, Upgrade Cards and grafts. The host reconciles the traveler’s current profile using the existing save receipts and sends the active combat build privately. Back in the Garden, the current class, equipment and tree take effect. Abandonment only forfeits the resumed expedition’s earnings. If a saved pending projection cannot be reconciled through its receipt, both the profile and reserved seat remain available for recovery. Portable inventory stays with its owning Garden while the guest seat is reserved. That custody lock continues to gate ordinary play in a different Garden with the same traveler.

Native rendering checked the Exit Sheet at 1080 × 720 and 490 × 360. Loopback checks restarted a host and rejoined with newer durable guest progression, verified the separate Wilds and Garden builds, and restored reserved seats for a full party. Suspension, guarded profile delivery and forfeiture checks also passed.

### Field Guide Quick Reference

Field Guide opens to Controls with Garden and Wilds tabs. It shows both installed key or mouse bindings and marks actions explicitly left Unbound. The Garden page lists Interact at the Heart. A reachable growing crop shows the Water plant shortcut when it can use a filled vessel. The shortcut defaults to H and uses the existing host-validated crop command without opening Tending.

Additional Skills shows the two Upgrade Card slots. Defaults and Reset Controls use 1 and 2, which select checkpoint upgrades while the checkpoint menu is open. Existing saved bindings retain their keys. A newly introduced shortcut leaves a player’s existing conflicting binding in place.

Native rendering checked Controls at 1080 × 720 and the remapped watering key on the Garden tab at 490 × 360. Focused checks covered rebinding, both numeric input contexts, local watering and host-confirmed guest watering. The older Fire co-op fixture reproduced its Garden Gate and focus setup failures on the pre-change baseline.

### Garden observations retired

The four observation spots, interaction panels, recording feedback, and plant relationship clues are gone. Garden banks still fill the vessel, and the Altar still discovers Lantern Moss and Whispervine refinements from their normal ingredients. Former markers no longer reserve construction space. The generated rock and plant clearings are retained for compatible Garden layouts.

Existing v1 saves discard just the retired observation fields when loaded and subsequently saved. First Awakening, growth recaps and their acknowledgements, expedition returns, and Living Archive records keep their existing owners.

Focused solo and loopback fixtures cover shoreline fills, crop and station actions, legacy request rejection, save migration, growth, and returns. The co-op compatibility check requires builds that support the current Garden projection. The older Garden appearance fixture fails the same two assertions on baseline c58e64a because it exercises the previous in-Garden appearance controls.

### Garden water indicator

Garden Ledger and Quiet Garden show Vessel full directly above Storage when the local traveler has water. Both bordered rows have the same dimensions. An accepted fill briefly highlights the marker and plays the water cue. Reduced motion skips the pulse. The marker follows host-confirmed state in co-op, remains visible after a rejected or failed watering, and disappears when watering uses the vessel.

Native checks filled and used the vessel, and measured matching rows at 1080 × 720 and 490 × 360. Focused checks covered both HUD layouts, Settings, solo watering rollback, and the guest's fill, rejection and committed use.

### Offering Altar

The Offering Ledger lists unstudied monster trophies with at least one free unit in the current traveler's personal stash or shared Garden storage. Each row shows the available count from each source and its one-time Knowledge reward. The selected trophy also shows the stock after study and the reward for donating the same shared trophy at the Heart. A successful study removes that type from the ledger for the whole Garden.

The original layout was rendered at 1080 × 720 and 490 × 360. The current station and loopback checks cover existing study records, repeat refusal from either store, save rollback and rejoin.

### Identification Altar

The Recipe Shelf lists recorded seeds and plant-part recipes by their current tab. Search matches the result and both ingredient names while retaining the draft. Recipes with missing ingredients stay visible with their state labeled. Selecting an available recipe fills both slots from the selected storage. The ingredient grid retains drag and drop, the storage and rarity pickers, and name or rarity sorting. Small windows stack the shelf and ingredient grid in the scrolling area and keep the offering preview and confirmation in view.

The live Garden rendered the Altar at 1080 × 720 and 490 × 360 and verified keyboard search and a shared refinement. Focused fixtures passed for detached search and requests, recorded recipes, seed identification, host and guest combinations, and guarded save rollback.

### Living Archive

Record Cards feature one value in each scope and category, with the remaining records grouped beside it. Botanical uses plum, Expeditions uses copper, Combat uses brick, and Garden Development uses gold. Small windows stack the cards in the scrolling area and keep Close outside it. Both scopes continue to use the host's existing read-only facts. Historical expedition depth keeps its lower-bound label.

The Garden station fixture checked the shared discovery ratio, historical depth, scrolling and personal records. The live game rendered the station at 1080 × 720 and 490 × 360 and checked both scopes.

### Reclamation Altar

The Seed Cabinet shows discovered species whose available matching parts cover the current cost. The filter uses the shared and personal stock available to the current traveler after reservations. Each exchange previews the selected split, remaining part counts and the destination. A seed goes to personal storage when paid entirely with personal parts, and to shared storage whenever shared parts contribute. Cards disappear when stock drops below the cost. The cabinet opens with the rarest seeds first and also offers alphabetical sorting.

Rendered checks opened the live cabinet at 1080 × 720 and 490 × 360 and committed mixed and personal exchanges. Detached view checks cover hidden entries, protected stock and the empty cabinet.

### Crop Card

Interacting with a live crop opens its current care or harvest choices. The Crop Card shows growth time, rare-part chance and watering next to the choice cards. Selecting a bud treatment or a parts or seeds harvest previews it before submitting the existing host-validated request. Small windows stack the status and choices with a fixed confirmation footer. Mature crops with unsupported care data retain the original harvest route.

Rendered checks opened the live young crop at 1080 × 720 and the mature crop at 490 × 360. Watering, preserving the bud, and harvesting shared seeds and crafting parts all completed through the existing commands.

### Seed Shelf

Empty beds open a scrollable shelf of available seed species with separate shared and personal quantities. The selected seed shows its rarity, base growth and Wilds growth time. The player can confirm a source directly from its stock button. Small windows stack the shelf and details while preserving the action row. Planting continues through the existing host-authorized transaction and save holds.

The live Garden fixture opened both sizes from an empty bed at 1080 × 720 and 490 × 360. It confirmed that shared and personal planting each debit one seed from the chosen stock. The Garden feature, seed inventory, crop care and loopback crop care fixtures passed.

### Heart Offerings

The Offering Tray organizes shared plant and monster parts into tabs. It retains quantities across tabs and lists the parts and both rewards before confirmation. Reserved inventory stays protected. The existing host transaction commits the materials, Growth Energy and Knowledge together.

The terrain lab and normal Garden fixtures exercised single and mixed offerings and stale quote rejection. The rendered game verified a mixed contribution and both balances at 1000 × 700, then opened the stacked tray with both footer actions at 490 × 360.

### Garden construct and place

The Construct tab offers Construct and place alongside Construct and store. Direct placement spends only after a valid site is confirmed. The existing host construction transaction saves the payment and the new, placed record together, with the actual cost retained for deconstruction. Escape returns to Construct without creating an inventory item.

Placement shows one feathered clearing boundary drawn inside the forest reservations. The cursor and blocker outlines have rounded joins, and the live placement check still tests the exact footprint and obstacles. The smooth clearing guide leaves a small margin near individual thickets.

Guarded layout, construction inventory and real host/guest terrain fixtures passed. The rendered 800 x 600 check showed both buttons and entered live placement before payment.

### Character Creation

Create and Customize share a live traveler preview, class-colored choices and Details, Appearance and Proportions sections. The window labels the starting class on creation and the current class when editing. Narrow windows use a compact section picker. All existing appearance fields and save paths remain available.

Rendered validation exercised normal Create and Customize, Escape, and the portrait and Save action at 490 x 360. The focused customization, rig, title, menu controls and co-op appearance checks passed. Roster and guarded title assertions passed with renderer diagnostics also present on pre-change main.

### Co-op Traveler Card

Co-op now opens a dedicated page with inline Join and Host forms beside the shared Traveler Card. Failed connections return to the same traveler and endpoint with Retry. Connection progress reflects the existing four phases. Host selects the Garden from Play with co-op enabled, and the running host shares its real endpoint.

Rendered checks covered the Join and Host layouts at 1280 x 800 and 800 x 600. The title, connection, gameplay UI and host/guest checks passed. Roster and guarded title assertions passed with the same renderer diagnostics reproduced on pre-change main. The Garden viewport co-op fixture reached a guest connection and reproduced a pre-change crop setup failure.

### Settings Preview Panel

Settings opens on Display, with a category sidebar and a single section picker in narrow windows. Its Garden HUD preview uses the gameplay component at scale 1, follows the draft layout and Storage binding, and leaves saved preferences to Apply. Advanced graphics and combat readability have separate disclosures. Audio, Controls, Gameplay and Diagnostics retain their existing actions.

Rendered Godot checks opened Settings from the title and the Garden, matched the live HUD and kept Apply reachable at 460 x 280. Focused menu, HUD and title checks and solo/loopback Diagnostics passed. The Developer Garden fixture reproduced the same existing failures on the pre-change local main.

### Title landing and named Gardens

The title starts on its navigation landing. Play opens a dedicated page with a Garden scene and the current traveler side by side. Back to Main Menu and Escape return focus to Play on the landing. The traveler preview uses warm lighting and a floor shadow. Drag to turn the model or use the Left and Right arrows while the portrait is focused. Vacant saves read Empty, and existing saves show the player’s chosen Garden name and the current world or recovery status. Naming is optional on creation and replacement. The name uses an optional display field in the existing legacy and guarded Garden saves. Older unnamed saves use their status as the label.

Character creation labels the class as the starting class and explains switching at the Heart or Wilds Gate. Play and the roster show the currently saved class and its level.

Four focused fixtures passed strict validation. The roster and guarded title assertions also passed, with renderer diagnostics reproduced on local main for the class-switch action and guarded title teardown. Native runs verified the landing, a named Garden, the changed class and the replacement warning at 1280×800 and 800×600. The revised Play page passed the three focused title fixtures and native checks for drag, release outside the portrait, keyboard rotation, Back and Escape, including Escape from the Garden name field.

### First Awakening and the Wilds gate

Fresh Gardens show the existing weathered Wilds gate without a portal. The host requires the awakened Heart even at final expedition admission. The restored model and portal appear when the opening root reaches the gate. Skipping the scene or loading an awakened Garden presents the settled portal. The opening has a brief title and shows the current Skip scene shortcut in the upper right.

Six focused fixtures passed, including solo and loopback gate admission, guest rejoin, cinematic controls and Garden return. Native checks at 1280×800 and 800×600 exercised the weathered and restored models and the opening controls.

### Pickup and harvest receipts

Confirmed item pickups and harvests display short receipts above the Garden Storage shortcut or Wilds satchel. Repeated gains of the same item combine, with up to three recent item types on screen. The existing private feedback channel delivers the receipts, and guarded Garden receipts wait for the accepted save or guest profile projection. Save recovery notices and party vote controls keep their own presentation.

Six focused fixtures passed, covering HUD placement, expiry, the Wilds specimen, legacy and guarded crop rollback, cleanup warnings and private loopback delivery. Native Godot checks confirmed both Garden layouts and the Wilds receipt at 1280×800 and 800×600.

### Garden HUD layouts

Settings → Display → Garden HUD switches between Garden Ledger and Quiet Garden. The default Ledger shows carried seeds and available Knowledge. Both layouts put Storage in the lower-right corner and hide the health orb in the Garden. The choice is stored in local settings. Entering the Wilds restores the expedition HUD.

Focused Godot checks covered settings, player HUD, gameplay UI, first awakening, Garden stations and gates, and loopback loot and revival. A disposable profile exercised both layouts in-game at 1280×800 and 800×600.

### Proximity interaction cues

Garden and Wilds interaction names and bound actions appear beside one reachable target. Seed pods, loose loot, gates, the Heart and Garden stations use the cue in place of floating labels. Harvest, inspection, revival and extraction use the existing input and authority. The cue uses the old seed pod’s world text scale, clears when the player leaves reach, and yields to menus and cinematics.

Thirteen focused suites passed, including loopback Garden crop care, Wilds harvesting, and pickup and revival. Godot verified approach and retreat in both areas at 1280×800 and 800×600 using a disposable profile. The Garden station fixture now checks the shipped Heart research tab. The separate `garden_view_ports_coop` crop setup error reproduced on starting local main (`8bd6dd3`).

### Fallen-player Follow Strip

Fallen travelers watch a living ally through a bottom-centered strip. It shows that ally’s class and current HP, with a cycle button when multiple allies are alive. The strip shows the 20 max HP revival cost, handles an unavailable revival, and preserves the results report on a party wipe.

Eight focused suites covered the detached view, revival and sustained health, world guidance, expedition results, HUD, gameplay UI, and solo and loopback co-op loot. Native renders from a fresh profile covered 1280×800 and 800×600.

### Corner Chart

The Floor Map expands in the upper-right using its current binding or the key shown in the header. The compact chart centers the traveler. Explored fits the discovered walkable area and Nearby keeps a fixed world scale near the traveler. The expanded chart remembers the selected view.

The chart separates remembered ground from currently walkable terrain so a closing route or a rising combat barrier can update the map. The gate, altar, seed cache and loose loot appear after discovery. Thief paths and escape tunnels use the same chart projection as the terrain.

Godot rendered all three views at 1280×800 and 800×600. The focused map checks covered a much larger explored area, fog and floor reset, dynamic barriers, remapped controls, and HUD clearance.

### Wilds expedition HUD

Attack and dodge sit in a column beside one row of class, Core and Upgrade Card skills. Each utility ring follows its own host-resolved recovery timer. The skill circles shrink together as card skills are gained. The original floor trail and the health orb’s gold sealed-health line remain in use. Party rows show class and HP. Carried seeds, safe pouch and essence share the lower-right satchel.

An expedition can equip two distinct active card skills. Passive cards and additional copies of an already slotted stackable skill keep their usual eligibility. Older runs keep their full ledger and use the first two distinct active skills in acquisition order.

Local main integrated the Wilds HUD through `a75ec31`. The HUD, card eligibility, party travel and sequential dodge recovery passed on the merged code. Focused checks also covered ability aiming, mouse combat and boss health. Godot rendered all five skills and both utility rings at 1280×800 and 800×600. The combat-balance preview's 70 damage assertions and the Spirit co-op fixture's Rootshield and Garden Gate failures reproduced on pre-HUD `fb84f23`.

### Expedition UI integrated into local main

Local `main` fast-forwarded to `7e7bfe1`, integrating the Returning Root cargo list, the class-colored Expedition Summary, and the Party Breakdown report with unanimous extraction. The integration retained the previous ready label for ordinary travel. The post-merge checks passed for the returning cargo, player build panels, summary statistics, party gate prompts and loopback extraction.

### Expedition Report and extraction votes

The final Expedition Report uses Party Breakdown. It leads with the individual and party outcomes and shows the party totals and each traveler’s results in separate views. The overlay and the report on return to title share the same Garden ember palette and class accents.

Travelers at an eligible cleared gate can propose extraction with the existing extraction binding. All present expedition participants must agree before the host settles a party return. Fallen participants may vote from where they fell. Declining or withdrawing ends the vote, and a roster change clears the proposal. Disconnected travelers follow the existing absence settlement. The individual extraction action is retired.

Nine focused fixtures passed with eleven process verdicts, including unanimous co-op extraction, a declined and renewed vote, fallen participation, solo and co-op cargo settlement, and finalized report navigation. The native Garden report and title popup fit at 1100×720 and 800×600. The `guarded_expedition`, `guarded_expedition_coop` and `expedition_results_rejoin` fixtures reproduced their pre-extraction failures on local main.

### Class-colored Expedition Summary

The Wilds summary opens with Combat, Active effects and Upgrades tabs. It reuses the Wilds Gate palette and the equipped weapon’s silhouette, shows resolved combat stats and equipped effects, and keeps individual card details expandable. Live refresh preserves the open tab. Guests wait for the current floor’s build details before seeing stats.

The focused fixtures verified all five classes, all fifteen silhouettes, live stats and grouped cards on host and guest. Native rendering and keyboard navigation passed at 1100×720 and 800×600.

### Returning Root cargo list

The Returning Root shows eligible carried cargo, remaining deposits, the Garden storage destination, and the carried count after sending one unit. It sends the selected root request through the existing host-owned deposit and confirmation flow. Native layout was checked at 1100×720 and 800×600. The owner approved implementing the cargo list.

### Roots of Strength and Grafting Altar

The owner approved both Wilds upgrade screens for local integration. Roots of Strength uses Growth Cards with the original woven rarity borders, a dark plum surface, and a moving violet pulse on focus or hover. The existing Ambient Motion setting governs the pulse. Checkpoint choices and shortcuts still send the displayed host offer revision.

The Grafting Altar uses Altar Board. It groups reinforcements and adaptations, previews resolved stat changes or the adaptation trigger and effect, and shows the exact trophy, its source, and the remaining count before purchase. Extended Reach uses a drawn thorn through a broken range ring. The trophy display reads from the live catalog, and the host-owned graft ledger determines quotes and purchase acceptance.

Seven focused Godot suites passed with thirteen strict process verdicts. They cover revision-bound cards, resolved stat previews, trophy selection, solo and multiplayer graft application, menu controls, and an ordinary co-op expedition. Both screens rendered at 1100×720 and 800×600. The shrine-hit fixture also reports the same hit-reaction failure on the prior main checkpoint.

### Game Menu and Wilds Bestiary

The Game Menu puts Resume first, groups Inventory, Field Guide and Wilds Bestiary together, and keeps Options and exit actions in their own parts of the panel. Edit a saved traveler by opening Customize and using the character creation screen. Session appearance edits are retired.

The Bestiary records the IDs of visible enemies and bosses for the living local traveler in the Wilds. It reads names and descriptions from the live combat catalog. A hidden body, a spectator view or a developer practice encounter cannot grant a discovery. Sightings belong to the active character profile and save through its existing persistence flow. Older saves begin with an empty journal.

Verified ten focused Godot suites with twelve strict process verdicts. The Orchard co-op fixture confirmed that the guest could discover the boss while the distant host remained unaware, and that the guest retained the entry after departure and rejoin. The roster fixture verified that saving appearance changes preserves both traveler identity and the private Bestiary. The owner approved local integration on December 6. Local `main` fast-forwarded to `67da58f`. Five focused suites passed again on main with seven strict process verdicts covering discovery, the Game Menu, roster editing and both co-op paths.

### Living Roots palette and story cleanup

The owner approved local integration on December 6. Living Roots uses the Gate palette of the inspected class, the approved Heart ember palette, and deep purple for Seeds. The Garden Stories tab, recap projection, story-only seed provenance, and homecoming effects were retired. Historical metadata remains readable without turning on the retired presentation. The existing run identity and extraction settlement still own Knowledge, guardian credit and Archive statistics.

Verified 17 focused Godot fixtures with 22 strict process verdicts. Coverage includes all five class palettes, First Awakening in solo and co-op, Altar identification, saved settlement, extraction rewards and co-op admission. Older save records are accepted with the story data inert. Co-op requires matching updated builds.


### AR14 local integration and Wilds Gate redesign

The owner approved the class-colored Wilds Gate design and authorized local integration of the AR14 branch. The runtime checkpoint is `98f82aa06b0e25b575e793252019b322d20ab46d`. The integration includes dispatcher refactoring, held charge through recovery, the player interface audit, fullscreen defaults and the plant picker sizing fix. The [player interface audit](PLAYER_UI_AUDIT.md) records the Gate layout, class palette assignments and silhouette provenance.

22 focused Godot suites passed with 28 strict process verdicts across `.godot/validation/runs/ar14-gate-integration` and `ar14-gate-legacy-final` in the isolated worktree. The rendered smoke opened the Gate in a fresh disposable Garden, activated First Awakening, selected all five classes and fifteen real weapons, and checked the Gate at four window sizes. The custody and legacy Developer Garden checks reproduced the baseline failures recorded below.

### Player interface audit and fullscreen

The owner asked for a cohesive player interface with responsive layouts and fullscreen by default. The [player interface audit](PLAYER_UI_AUDIT.md) records the title, in-session, Garden, Wilds, HUD and developer surfaces. The AR14 worktree uses the authored canvas as a logical minimum, shares panel and dialog treatments and preserves explicit display preferences across launches. Fifteen focused suites and ten planner scope checks passed. The isolated worktree retains the Godot fixture verdicts under `.godot/validation/runs/ar14-ui-final`, `ar14-ui-narrow` and `ar14-ui-capture-compat`. That interface pass was verified on the isolated AR14 branch.

The plant-slot follow-up aligned Empty and selected plant parts in the Core, Form and Catalyst dropdowns. Rendered checks measured all three growing from 42 to 48 logical pixels before the fix and staying at 42 afterward. Build UI, gate crafting and loopback co-op passed in `.godot/validation/runs/ar14-plant-picker`.

### Held charge follow-up

The owner approved holding the next charged attack through the previous shot’s recovery. The host associates that press with the current input serial, life, floor, connection and weapon action. For any weapon with a charge profile, the draw begins at the later of the press and the ordinary recovery deadline. Release before that deadline discards the hold. A matching release once ready commits one attack. This applies to Vine Bow and Root Maul in the current weapon catalog.

The follow-up passed 9 focused suites and 12 strict process verdicts. See `.godot/validation/runs/ar14-charge-hold-final` and the Maul fixture rerun `ar14-charge-maul-pair` in the isolated worktree for the dependency preview and evidence. The verified suites cover solo bow and maul holds, guest bow recovery and release, and the existing maintained, ordinary and input-timeout paths. The original mouse fixture's live-aim assertions also failed at the AR14 starting revision because it used a bow, whose aim is captured on release. The live-aim check now exercises the crossbow.

### AR14 dispatcher refactor ready for owner review

Branch `refactor/ar14-game-dispatcher` starts from clean local main `37b0fb16168d370b107758f66dca3c406950580c`. The exact verified runtime checkpoint is `a434dabb0990891d9a62d787a875c977f8c1c059`. Main stayed at the starting commit during the dispatcher review. The owner subsequently approved local integration as recorded above. Enemy artwork remains deferred as recorded below.

| Checkpoint | Full commit |
|---|---|
| World frame presentation and guest hint filtering | `267bed9e75c83f0ab24267ca45b9b3a75ac5fc16` |
| Local input and UI command routing | `e2bfa8b4158d5e169050120a2f2859af2a738deb` |
| Legacy Garden commands | `a434dabb0990891d9a62d787a875c977f8c1c059` |

`game.gd` changes from **3,617 to 3,314 lines**, with **245 to 245 methods**. The [current architecture](ARCHITECTURE.md#ar14-game-dispatcher-refactoring-december-2026) describes the new owners, retained callbacks and remaining transaction boundaries. Existing scene callbacks, action strings and all 28 RPC declarations remain available. Loadout transactions, settlement, character projection recovery and packet ownership remain separate future review subjects.

The dependency planner retains **408 suites** and matches every active scope. All 117 tooling self-tests passed. The focused runtime checks used disposable save roots and local loopback. Successful candidate check executions across the three commits total **22 suites and 28 strict process verdicts**. Raw plans, fixture identities, exit codes and hashed logs are in `.godot/validation/runs/ar14-*` in the isolated worktree.

| Checkpoint | Suites passed | Passing process verdicts | Passing suites |
|---|---:|---:|---|
| Baseline | 13/15 | 16 | `world_presentation`, `world_guidance`, `boss_health_hud`, `network_presentation`, `ability_aim`, `menu_controls`, `player_build_ui`, `playable_solo`, `menu_coop`, `garden_crop_care`, `garden_crop_care_coop`, `garden_interactions_coop`, `guarded_garden_actions` |
| Presentation | 5/5 | 5 | `world_presentation`, `world_guidance`, `boss_health_hud`, `network_presentation`, `playable_solo` |
| Input | 7/7 | 9 | `ability_aim`, `gameplay_ui`, `player_build_ui`, `menu_coop`, `neural_arena_reconcile`, `neural_arena_reconcile_coop`, `dev02_lifecycle` |
| Garden | 10/12 | 14 | `garden_crop_care`, `garden_crop_care_coop`, `garden_interactions_coop`, `guarded_garden_actions`, `playable_solo`, `enemy_redesign_models`, `network_contract`, `world_snapshot_codec`, `thornweft_live_coop`, `guarded_garden_actions_coop` |
| Controls | 0/1 | 0 |  |

On the starting revision, `developer_garden` failed its legacy Altar, unlock and window assertions. The legacy Developer Garden fixture reproduced the same assertions on the final source. The separate `dev02_lifecycle` suite passes the isolated Developer Garden, Testing Arena and Workbench lifecycle.

The first worktree import had no local `mob_nav.dll`. Thornweft co-op could not generate the marked enemy, and two input-checkpoint fixtures requiring the native backend also failed. The copy from the primary checkout matched the prior joint integration SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. The native Neural Arena, Developer lifecycle and Thornweft co-op checks passed with that exact binary. The binary is an ignored build output.

`inventory_custody_coop` reproduced its failure on both the exact starting source and the candidate, with the same non-finite transform error and both peer assertions. The `inventory_custody` solo fixture reproduced the same six portable seed and recovery assertions on both sources. Guarded Garden co-op passed. Full release, package, manual desktop and separate-PC acceptance are outside this checkpoint.

**Historical Meshy deferral — December 6, 2026.** The owner subsequently authorized the [Blender workflow](#establish-the-actual-baseline). The original pause follows for reference. The owner has exhausted this month's Meshy allocation and is pausing enemy model production until the allocation renews (expected after December). Do not start additional enemy artwork, generate replacement assets, or automatically substitute another development objective while waiting. Local main was clean at `4377170930bbda5c285a6ccd0001441bdbb31a51` immediately before this documentation-only handoff. The accepted runtime checkpoint is `ed40a8a028d6748aa3c453c877ce508d72fb00bd`. All 19 regular base kits are playable; six regular enemies have integrated owner-supplied models and motion: Nightbloom, Wickerthorn, Brambleknot, Huskwhorl, Cinderbole and Thornweft. Thirteen remain for the later art pass: Blightbell, Hookthief, Pollenveil, Mouldmass, Mantlefern, Rootwrought Colossus, Coilpod, Seamroot, Chorusreed, Lanternmaw, Wiltshade, Sporemidden and Gravegraft. Resume only when the owner supplies the next approved asset/handoff and authorizes work. Preserve the existing gameplay mechanisms, catalog and reward identities, collaborator framework and approved source assets. Final boss artwork, later-run alternative actions, human balance review and learned-model work remain separate approval-gated objectives; historical milestones are not substitute tasks.

Huskwhorl, Cinderbole and Thornweft (December 6): the owner authorized joint local integration of [Huskwhorl's split seed, grounded drop and shell ring](HUSKWHORL_PRESENTATION.md) at `cd374a0ba521a976b473ad41daf7377ed0f87e99`, [Cinderbole's trunk, bough and coal/ember layers](CINDERBOLE_PRESENTATION.md) at `21d73bef3f886b9f26d9cf023acfabfdb22e75e2`, and [Thornweft's mantle and three live runner paths](THORNWEFT_PRESENTATION.md) at `8c3279cd9234c8b3f99c06c71400774bf455aa3e`. All three were independently verified from clean main `6e26a47e9d2549efa77494badad11ad8745c90ab`. Their actual model and hint consumers, independent style layers, stale floor handling and validation ownership were reconciled on `integration/husk-cinder-thorn-20261206`. Main fast-forwarded to the accepted source merge `ed40a8a028d6748aa3c453c877ce508d72fb00bd` after 17 passing joint checks, and all five actual-main smoke checks passed. The active registry has 408 suites. See [joint integration evidence](CONTINUITY_EVIDENCE.md#huskwhorl-cinderbole-and-thornweft-local-integration--december-6-2026) for exact rollback/checkpoint refs and retained limitations. No new mechanics, Neural Arena changes, push or release.

Wickerthorn and Brambleknot (December 6): the owner approved joint local integration of [Wickerthorn's imported wrapped bark, spring, rooted gait and alternating stabs](WICKERTHORN_PRESENTATION.md) at `38ac36f8dd923c88bff5f5a7b1e772b925572e15` and [Brambleknot's shared optimized model and live roll](BRAMBLEKNOT_PRESENTATION.md), including the [compact takeoff and airborne net opening](BRAMBLEKNOT_PRESENTATION.md#owner-follow-up--airborne-opening-december-6), at `7cd25cc98f7c637a56a80b215463408cf9299a8d`. Main fast-forwarded from clean `c8dd87ac03f669f3ccaa4c52ba41ee7ce505cf06` to the exact two-parent merge `a907c1622cd16ac109877f881bba8924aa9d8bf4` after twelve passing joint checks; five actual-main smoke checks and the 405-suite planner preview passed. See [joint integration evidence](CONTINUITY_EVIDENCE.md#wickerthorn-and-brambleknot-local-integration--december-6-2026). Both feature refs and rollback/checkpoint tags remain preserved. The net launch and longer post-miss recovery remain visual-only lab studies because the live ability table does not yet implement those mechanics. No combat, neural, balance or save ownership changes; no push or release.

Orchard combat motion integration (December 6): after visual review, the owner approved local integration of [the reviewed ten-tree island and motion](ORCHARD_COMBAT_MOTION.md). Clean main fast-forwarded from `21baa7f678259c19ebb823793e160f90a928ce8e` to the exact accepted source `f64deae733af75139c5926a3f77789a43e22b08b`; `feature/orchard-combat-motion` is preserved. Distance-driven walking, circular spin, body-contact slam and grounded final motion are integrated without replacing the ordinary attack, terrain, reward and saved-encounter owners. Four actual-main smoke checks passed; see [integration evidence](CONTINUITY_EVIDENCE.md#orchard-combat-motion-local-integration--december-6-2026). This local integration is not a release or push. No further implementation objective is authorized by this approval.

Nightbloom art and developer presentation integration (December 6): the owner explicitly authorized local main integration and pushing main to origin. [Nightbloom implementation and author workflow](NIGHTBLOOM_PRESENTATION.md) at `d31a76d6ca071147fc37c18f8472be70b32d6dd9` (`feature/nightbloom-presentation`, preserved) fast-forwarded verified clean main from `c31d4a7f6a16bb0d70889a0d339a70be561e75c6`. The imported 47-bone live model, directional root poses, true left/right release sockets and root-charge effects and private side-by-side Enemy Presentation page are integrated. All nine final feature checks, 17 renderer captures and three actual-main smoke checks passed. See [integration evidence](CONTINUITY_EVIDENCE.md#nightbloom-local-integration--december-6-2026); check actual live remote refs for publication status. The registry now has 403 source suites; preserve previously recorded limitations and keep further visual tuning, model training, additional species art and deeper-run alternatives outside this checkpoint. No release or packaged acceptance is implied.

December 5 origin reconciliation: the owner authorized bringing the existing origin changes into the current game. The local asset checkpoint (`e1dc01e86a54cb02d9dc57fb4edecee05e64a030`) and collaborator PR #2 (`263addd220d880196b3b1124c76809408ccdf6a3`) were reconciled and fast-forwarded into main at source merge `a014d8230d41b67177850877c455b142148f095d` without reverting the botanical redesign or changing ordinary combat balance. All four actual-main smoke checks passed. See [origin reconciliation evidence](CONTINUITY_EVIDENCE.md#origin-neural-framework-reconciliation--december-5-2026). Neural Arena/training pace and temporary guest admission remain separate from ordinary expeditions; the registry has 402 suites. Use live Git status to establish the exact integrated revision. No push, package or retraining. Depth-gated species alternatives and human review remain separate.

Latest owner-approved integration (December 5): [botanical gate elites](BOTANICAL_ELITES_STATUS.md) at `b3d56b44a6d8745f4362484c56689fbec50204ee`, fast-forwarded from main `b5f06c67f7607d32f054f4cf0be7c1cdaa50dcc8`. New gate elites and Testing Arena selections use the real redesigned kits with existing scaling, with no elite-only skill unlock. Existing unmarked suspended leaders retain compatibility. See [local integration evidence](CONTINUITY_EVIDENCE.md#botanical-elite-local-integration--december-5-2026). At that integration, main's 61 pre-existing import-sidecar status entries were preserved uncommitted (subsequently resolved below). The registry now has 400 suites. Depth-gated species alternatives remain open; the owner confirmed Pollenveil remains a non-damaging support/control enemy.

Subsequent owner-approved asset cleanup: [terrain scenery texture acceptance](TEXTURE_IMPORT_REVIEW.md#terrain-scenery-texture-acceptance--2026-12-05) at `e6f9905e5452bd8703aedb7e050f4cda5261d83d` commits exactly the 60 tested VRAM texture settings; the byte-identical Matriarch audio status was cleared. Main is clean following the texture checkpoint. Actual matched rendering and clean-cache import passed; existing-cache editor reconciliation and obsolete M06 preview assertions remain documented limitations. The 400 registered suites and next depth-gated enemy objective are unchanged.

Previous owner-approved integration: [shared boss health HUD](BOSS_HEALTH_HUD_STATUS.md) at `f1619df95a3380845165d9ed755501f92f88b5c9`, fast-forwarded from main `25521d8719d5f8d4e6fb32ccd6a803f5a40e2ea9`. All four meters, encounter-authoritative party discovery and empty future awakening hooks are in local main; the feature ref remains preserved. See [local integration evidence](CONTINUITY_EVIDENCE.md#boss-health-hud-local-integration--december-4-2026). Authored awakening scenes and player-journey assessment remain separate owner decisions.

Run `git branch --show-current`, `git rev-parse HEAD`, `git status --short`, and inspect staged and unstaged diffs separately. Run `git worktree list --porcelain` to identify the primary checkout with `branch refs/heads/main`; paths to external `Evidence/` and `Releases/` resolve relative to **that checkout's parent**, not an isolated worktree's parent. The implementation audit began at primary local main `a92f32680acfe0b34a729b2f7db9d736fadafb2e` (reviewed terrain integration), 343 tracked unstaged status entries, 106 content differences (104 import settings and two formatting edits). This is the historical primary-checkout audit, not the present status. Descendant validation, documentation and approved import checkpoints preceded enemy gameplay development; use actual HEAD and keep unrelated pending user work separate. The integrated redesign adds ordinary host/guest, mixed-party, model, real player-input, native contract, individually guarded restart and all four boss fixtures, bringing the registry to 396 suites before the boss HUD; the integrated HUD adds one (397 total). The original planner failure reproduced at the audit on committed and modified source and has since been repaired. See [evidence](CONTINUITY_EVIDENCE.md), the [enemy checkpoint](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md) and [main integration](ENEMY_INTEGRATION_STATUS.md) for selection, results and remaining faults.

**Build identity:** [release and artifact index](RELEASE_IDENTITY.md) records each archive, source and executable hash. Latest matched candidate is guarded, developer-enabled playtest 10 at `de72a2da110391269e2938431ed3e1a92fb42ff2`; latest verified local approval tag is playtest 5. Neither certifies current main. The installed numbered v0.5.4.1 EXE lacks a matching commit/provenance record and the checked-in v0.5.3.1 manifest is historical. Do not export, substitute a binary, activate migration or publish without the existing gates.

Previous reviewed structure/weapon asset checkpoint: `17d8096f258108b19eafc2e473781a4fe4f6ccc7` (101 VRAM-compressed textures and three explicitly lossless, auto-recompression disabled). The preceding fixture-only Garden/flora correction is `bf5b22cf587bb1e34dfeb50ff951b79a776c02c5`. Main's 104 approved pending imports are committed; the owner subsequently approved resolving the remaining 239 paths after enemy integration. The 237 import entries matched committed Git blobs and needed only index refresh; the two actual formatting edits are committed. No authored source image or gameplay changed. The original byte-verified backup remains retained. See [final exact import verification](TEXTURE_IMPORT_REVIEW.md#approved-exact-input-acceptance--2026-12-01) and [integration cleanup](ENEMY_INTEGRATION_STATUS.md).

## Where to start an implementation

| Change | Runtime owner and current contract | Required reading |
|---|---|---|
| Garden layout, bed and structure placement | `assets/terrain_m02/experimental/experiment_garden.gd`, `garden_development_state.gd`, `assets/terrain_m02/garden_construction.gd`, `garden_layout.gd`; host applies saved layout/transaction, presentation reads it | [Current design](../DESIGN_BRIEF.md), [construction](ARCHITECTURE.md#garden-construction-hg02), [terrain art](ARCHITECTURE.md#terrain-artwork-integration) |
| Research, root and Heart | `heart_progress.gd`, `heart_catalog.gd`, Garden view and root/canopy owners; preserve eight-stage thresholds, saved identities, historical benefits/refunds, immediate purchase | [Architecture](ARCHITECTURE.md), [Heart progression](SEED_PROGRESSION.md) |
| Inventory, seed and settlement | `inventory_model.gd`, `inventory_custody.gd`, `inventory_custody_world.gd`, profile/Garden transaction owners; one spendable copy, deduplicated receipts | [Inventory](INVENTORY.md), [INV01](ARCHITECTURE.md#portable-character-inventory-inv01), [AC-06](ARCHITECTURE.md#ac-06-deployment-boundary) |
| Combat and progression | `weapon_attack_queue.gd`, `weapon_contact.gd`, `outgoing_hits.gd`, `affinity_build.gd`, `affinity_card_ledger.gd`, `expedition_grafts.gd`; captured actions and actual applied receipts, stable loadout/class IDs | [Modern cutover](ARCHITECTURE.md#modern-gameplay-cutover), [weapon redesign](WEAPON_REDESIGN.md), [balance milestones](COMBAT_BALANCE_MILESTONES.md) |
| Network and departure | `network_session.gd`, `network_compatibility.gd`, `expedition_transitions.gd`, `expedition_continuation.gd`, `expedition_statistics.gd`; authenticated owner and report identities, deliberate suspension, parked guest rejoin, durable settlement | [Co-op](ONLINE_COOP.md), [suspension](ARCHITECTURE.md#expedition-suspension-and-guest-rejoin), [current risks](CONTINUITY_QUEUE.md) |
| Developer and enemy interfaces | Solo authorized Developer Garden/Testing Arena, scenario and tuning owners; independent collaborator-owned `neural_arena/`, `mob_sim/`, `ai/`; no training imports or coupled sessions | [Developer architecture](ARCHITECTURE.md), [Neural Arena](NEURAL_ARENA.md) |
| Orchard boss | `boss_encounters.gd`, `orchard_moves.gd`, `orchard_fight.gd`, `orchard_hazards.gd`, Battlefield and roster; modern marker versus historical routes, phase-3 cage, life receipts and no extra reward identity. `orchard_motion.gd` samples the approved baked clips from authoritative travel and attack cues; `orchard_arena_environment.gd` projects the unchanged physical floor, dormant/raised roots, seeded rows and closed-off exterior. | [Motion](ORCHARD_COMBAT_MOTION.md), [Orchard fight](ORCHARD_IMPLEMENTATION_STATUS.md), [arena pass](ORCHARD_ARENA_STATUS.md), [ownership](ARCHITECTURE.md#the-orchard-that-walks) |
| Nameless Bloom boss | `boss_encounters.gd`, `bloom_moves.gd`, `bloom_fight.gd`, `bloom_hazards.gd`, Battlefield and roster; fixed phase-3–5 garden, meeting deadlines and guardian life/restore receipts, old memory route retained. `bloom_arena_visuals.gd` projects the actual six beds, decorative planted paths and committed root accents without collision or a second health owner. | [Bloom status](NAMELESS_BLOOM_IMPLEMENTATION_STATUS.md), [arena pass](BLOOM_ARENA_STATUS.md), [ownership](ARCHITECTURE.md#the-nameless-bloom) |
| Hollow Matriarch boss | `boss_encounters.gd`, `matriarch_moves.gd`, `matriarch_fight.gd`, `matriarch_hazards.gd`, Battlefield, roster and guest motion mask; dynamic raised rows, existing single-contact receipts and bounded bed hatches, old Nest fight retained. `matriarch_arena_visuals.gd` dresses the exact floor, sixteen emergence sockets and acknowledged raised rows; awake tint derives solely from the host phase. | [Matriarch status](HOLLOW_MATRIARCH_IMPLEMENTATION_STATUS.md), [arena pass](MATRIARCH_ARENA_STATUS.md), [ownership](ARCHITECTURE.md#the-hollow-matriarch) |
| Drowned Congregation boss | `boss_encounters.gd`, `drowned_moves.gd`, `drowned_fight.gd`, `drowned_hazards.gd`, Battlefield/`drowned_basin_layout.gd`, roster and guest phase guard; shared-life surfaces, true water topology, shove/contact receipts and final bank, historical water lair retained | [Drowned status](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md), [ownership](ARCHITECTURE.md#the-drowned-congregation) |

Integrated: HG06B/LA01, modern connected classes and grafts, DEV02–DEV04A/VFX02–08 (cooperative arena deferred), ST01, UI01/INV01, redesigned fifteen-weapon arsenal, eight-stage Heart and structures, Seed Pod/Returning Root models, reviewed Garden/Wilds terrain, nineteen ordinary enemy kits, all four playable rare bosses and their current authored environments (Drowned basin and the Orchard, Nameless Bloom and Hollow Matriarch arena passes). The shared first-sighting boss HUD and empty intro hooks are also integrated. Current source is not a release verdict. [Retired patterns and compatibility](CONTINUITY_QUEUE.md#retired-patterns-and-compatibility-records) protects behavior that must not return and historical records that must survive.

## Select validation before editing

Read [validation workflow](VALIDATION_WORKFLOW.md) and generated [mechanics map](MECHANICS_TEST_MAP.md); authority is `tools/test_map.json` and `tools/validation_scope_matches.json`. Example, a Garden configure body change:

```powershell
tools/validate_release.ps1 -Mode Focused -PlanOnly -ChangedFiles 'assets/terrain_m02/experimental/experiment_garden.gd::#configure'
tools/validate_release.ps1 -Mode Connected -PlanOnly -ChangedFiles 'assets/terrain_m02/experimental/experiment_garden.gd::#configure'
```

Include the bare file for a signature change; do not disguise a shared contract as a body edit. Check affected fixture IDs, fingerprint and actual dependencies; select other changed tokens when present. At the commit you intend to close, require strict run/peer identities, zero process exits, valid pass markers, no unexpected engine errors, exact stable inputs and log hashes. Keep failed attempts. Run affected unit plus relevant integration/co-op checks; an expanded stale cache is not authorization for Full. See [scope retirement ledger](VALIDATION_SCOPE_RECONCILIATION.md) and [evidence index](CONTINUITY_EVIDENCE.md). Raw logs remain in their existing storage; preserve the protected backup.

## Next objective and outstanding decisions

The Garden/flora failures are closed at source in [the acceptance follow-up](GARDEN_FLORA_ACCEPTANCE.md). The approved [101/3 texture import policy](TEXTURE_IMPORT_REVIEW.md) is integrated and verified with eight passing targeted source suites and rendered readbacks. The enemy redesign is the prerequisite to player-experience assessment; the owner authorized all nineteen regular base kits on December 3, accepted the exact December 2 collaborator revision **85e6b11**, and subsequently explicitly authorized implementing its missing shared execution capabilities. [Implementation status](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md) records all nineteen stand-ins, reconciliation, native build and evidence. The isolated branch admits **all nineteen ordinary kits: Blightbell, Hookthief, Nightbloom, Brambleknot, Pollenveil, Mouldmass, Wickerthorn, Mantlefern, Rootwrought Colossus, Coilpod, Seamroot, Huskwhorl, Cinderbole, Thornweft, Chorusreed, Lanternmaw, Wiltshade, Sporemidden and Gravegraft**. The [final Gravegraft checkpoint](REGULAR_ENEMY_IMPLEMENTATION_STATUS.md#confirmed-life-reanimation-and-gravegraft-ordinary-admission) verifies actual confirmed-life restoration with source HP expenditure, fresh combat token, no duplicated rewards or defeats, ordinary co-op and guarded restarts. Stalkling is an encounter-only offspring, not a new collectible regular identity. Prior checkpoints preserve the phase shell, wave, sequence, committed motion, escort fields, moving front, tree opening and directional cover. Preserve four-slot observation/intent interfaces and training assets. Existing model weights are not certified against the changed legal masks and geometry.

The approved nineteen-base implementation goal is satisfied at `e9eda06676abf09da765875f8904f4ae95b4d2e3`. The [shared capability queue](ENEMY_FRAMEWORK_CAPABILITY_REQUESTS.md) marks each base resolved. [The Orchard That Walks](ORCHARD_IMPLEMENTATION_STATUS.md) was completed at `b5f83fbd970e4211efdcbfe79f130fca8e325fe6`. Both checkpoints were fast-forwarded into local main on December 4 with explicit owner authorization; [integration status](ENEMY_INTEGRATION_STATUS.md) records the protected references and verified cleanup. From clean main `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`, the owner then authorized [The Nameless Bloom](NAMELESS_BLOOM_IMPLEMENTATION_STATUS.md) on `feature/nameless-bloom`, completed at `e6437f925431bda01db7c726067d31e40e72b3f2`, and [Hollow Matriarch](HOLLOW_MATRIARCH_IMPLEMENTATION_STATUS.md) on `feature/hollow-matriarch`, completed at `3a52ae8f71bbca3e959bdfc99c30104a84553148`. The subsequently authorized [Drowned Congregation](DROWNED_CONGREGATION_IMPLEMENTATION_STATUS.md) descends from that exact Matriarch checkpoint on `feature/drowned-congregation`, completed at `a2e3ca0d9e8bef1331cda47d012d4d0595cb87e8`. The original [Orchard arena pass](ORCHARD_ARENA_STATUS.md) completed at `715159da6d0d7b2dfd3b1cecd95d3fa63adcbcfe`, with 396 registered suites, 22 focused passing source suites and 38 ordinary-camera evidence frames. All these checkpoints are now in local main through the owner-authorized fast-forward to the final Bloom arena source `7c3894aa0b6686ce10cd1325bbaf035f13e33487`; the feature refs remain unchanged. Advanced variants, final meshes and retraining remain separate.

The initial Orchard arena checkpoint is `715159da6d0d7b2dfd3b1cecd95d3fa63adcbcfe`. The creator's follow-up requested that the root wall close from the surroundings and carry idle players inward. The [contracting-wall checkpoint](ORCHARD_ARENA_STATUS.md#contracting-root-wall-follow-up) was verified at `e3817de9d8c16e1ba419861898c15d5f40707393` with 14 focused passing suites, mid-contraction and after-closure rejoin, actual mid-sweep guarded restart and a 46-frame normal-camera sequence. The moving wall uses the host's current accepted radius and preserves the original final-floor fallback. The owner approved the Orchard and authorized the Bloom arena from that exact checkpoint. The [Bloom arena pass](BLOOM_ARENA_STATUS.md) uses the original small connected physical floor, six planted beds, curved dormant branches and actual host-confirmed cut, regrowth and restoration cues. Both are integrated after explicit owner approval. See [main checkout integration evidence](CONTINUITY_EVIDENCE.md#boss-arena-local-integration--december-4-2026). The owner then authorized the [Matriarch nursery environment](MATRIARCH_ARENA_STATUS.md) from exact integrated main `6d66e6bf708b44fd74e54fbdc4d419a96a8d59b9`. Dark tilled beds, worn routes, actual rib-base seams and 2/4/8 phase-driven awakening without changes to gameplay were verified on `f24e23e06711cb9945a13667eabd731cbf1375b9` and are now integrated after owner approval. See [Matriarch main checkout verification](CONTINUITY_EVIDENCE.md#matriarch-arena-local-integration--december-4-2026). The owner subsequently approved the shared first-sighting boss HUD and empty future awakening slots. The [boss health review checkpoint](BOSS_HEALTH_HUD_STATUS.md) on the isolated feature branch was approved and integrated locally at `f1619df95a3380845165d9ed755501f92f88b5c9`. It has not been released. Authored cutscenes, final boss models and human balance remain separate.

Both accepted and merged native terrain geometry checks have the same substantive failure. The unawakened-Heart guarded lifecycle failure and standalone renderer cleanup leak reproduced on pristine main; established DEV02 and dedicated guarded restart checks remain separate evidence. The initial Orchard camera run recorded a 951 ms first-use interval; the follow-up recorded 370 ms cold and 85 ms during final terrain swap. Neither resolves the existing performance issues. Root Shepherd remains reserved but its historical ID and reward remain intact. Do not create a competing executor or edit training. The original numbered tracks, including CB-08 and AC-07/08, are retired from active development. Current rollback/rejoin and human play feedback remain routine QA; major-release Full and packaged acceptance is separately gated. **Do not** implement XP banking at a revivable fall, Archive finale or new observation producers without approval.

[Current risks and decisions](CONTINUITY_QUEUE.md) preserves open defects, evidence gaps and approval boundaries. [Milestone history](MILESTONE_HISTORY.md) explains the disposition of the old IDs without certifying incomplete acceptance. After each checkpoint, update this entry point and the roadmap with the actual new baseline, evidence, approved decisions, pending modifications and next objective. Record source, packaged, human desktop and separate-PC results independently.
