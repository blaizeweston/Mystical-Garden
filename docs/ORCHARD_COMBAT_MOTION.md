# The Orchard That Walks — reviewed combat motion

## Root Cage and tendril follow-up

December 18, 2026 · Owner-approved presentation pass on `feature/orchard-root-spin` after `e7803f9`. The Testing Arena reproduced an edge hit 2.71 m beside the lash center line. The previous single pivot missed the player visually while the marked sector correctly dealt 15 damage. The shared scout mount also applied a 0.73 scale to geometry authored in metres.

[OrchardModel](../orchard_model.gd) now compensates for the mount and shares one seven-finger mesh across the sprouts and combat actors. Each instance owns its [deformation material](../assets/shaders/orchard_lash.gdshader). It coils, fans and recoils using the committed turn and signed time from the existing warning and recovery. The 5.1 m reach, 1.65 radian span and 1.30 s windup still come from OrchardMoves. Sprouts use the warning's actual sites. A player can only target the existing live scouts.

[The wall](../orchard_arena_visuals.gd) uses one cached mesh and the [moving radius](../assets/shaders/orchard_cage.gdshader). Soil and leaves come from OrchardEarth. The closed wall continues to use the playable rim. Defeat opens routes immediately. [Withering wood](../orchard_arena_environment.gd) is a short local visual remnant of a displayed transition, with no collision, reward or saved life. Defeated tendrils fold for 0.79 s and the wall recedes for 1.01 s. Existing project bark and GLB textures are unchanged. The provisional crown and root finish uses muted olive and warm wood on local material copies.

### Review and verification

Open `Incoming_Models/Enemies/The Walking Orchard/Root spin review/Rootwork.html` in the local Asset Review library. Press B for the previous view, or step with the arrow keys. The 60 fps movie and 20 fps reference use 1100 × 720 GL Compatibility renders from solo practice. Positions and HP were staged between views, including two scripted lethal contacts through the existing hit owner. At 10.20 s the revised outer finger reaches the player on the damage frame. The flank dodge cleared the fan with 100 HP. The player near the perimeter moved from 20.8 m to 13.0 m without damage. The ring has 27,648 triangles and each shared tendril mesh has 6,066. These are geometry counts. The stepped capture does not measure live frame rate. Zero orphan nodes on return, with the pre-existing renderer resource diagnostics still present at shutdown.

All ten focused fixtures passed from the feature worktree. Inspect `.godot/validation/executions/og18-twig1-<fixture>/<fixture>/verdict.json` for `orchard_model`, `orchard_arena`, `orchard_live`, `orchard_suspend`, `orchard_coop`, `orchard_party`, `actor_presentation`, `world_presentation`, `boss_health_hud` and `dev02_lifecycle`. These include four push and melee routes, closure and recovery checks, actual two- and four-player host/guest processes, fifth refusal and a parked guest rejoin. Co-op checks establish synchronized state. Human multiplayer visual review remains open. This is direct fixture evidence on an isolated checkout with no reusable suite cache. The previews selected 288 Focused and 419 Connected suites. They are kept in `cage-Focused.txt` and `cage-Connected.txt` next to the movie. No broad campaign, package or integration.

## Three-pulse follow-up

December 18, 2026 · The previous partial pose kept the island at a constant 0.34 m and the mean crown height at 2.92 m. Ground rings could appear to launch by themselves. [OrchardMotion](../orchard_motion.gd) now samples a short full-body lift, downward stroke and recoil from each existing crest's signed time. A different root pair leads each plant while four tips stay braced. The [soil burst](../orchard_earth.gd) starts at contact. Its geometry carries no gameplay state.

In the local Asset Review library, open `Incoming_Models/Enemies/The Walking Orchard/Root spin review/Pulses.html` for the previous and current sequence or `Three Pulses.mp4` for the new 60 fps take. Testing Arena, normal 1100 × 720 camera, solo invincible practice, staged HP. In `Pulse60/run.txt`, frames 57/201/345 show the island at 1.16/1.25/1.35 m. Frames 78/222/366 show all three body contacts at 0.15 m on their respective wave releases. The finisher retains the higher 2.04 m lift at frame 501 and contact at 522. Zero orphan nodes on return. Previous native GL shutdown diagnostics remain.

Direct fixtures `og18-pulse-orchard_model`, `og18-pulse-orchard_live` and `og18-pulse-orchard_coop` passed with disposable storage. Inspect `.godot/validation/executions/<run-id>/<fixture>/verdict.json` in the feature worktree. These cover mobile and anchored poses, the live warning and release clocks, and independent two-player synchronization. No changes to damage, geometry, wave timing or network data.

## Root spin and ranged response

December 18, 2026 · `feature/orchard-root-spin` from local main `4fcea58782b08d78d438ce8e53cacf983e3fef85`. Follow-up to the [four-boss comparison](BOSS_ENCOUNTER_REVIEW.md). The December 6 source and evidence below describe the original motion pass.

### What the camera showed

The Bloom commits its flower and guardians together. Matriarch's ribs plant and then recoil. The Congregation gathers its whole body before a slam. In the Orchard, the crown and rim turned together, the low roots released almost in unison and the base slid sideways at the brake. The damage tell did most of the work. Keep the reviewed walking and body-contact clips and let the roots carry the turn.

| Sample from spin commitment | Original | Revised |
|---|---|---|
| 0.50 s, body yaw | about 0° | −6° |
| 1.50 s, body yaw | −16° | −38° with weight over one side |
| 2.65 s, front left terminal joint height | 0.67 m | 0.28 m |
| 2.65 s, horizontal body offset | 0.29 m | below 0.01 m |
| 4.95 s, horizontal body offset | 0.30 m | below 0.01 m |

The [motion owner](../orchard_motion.gd) retimes the inside of the coil and samples all poses from the existing warning and recovery clocks. A 60 Hz rig trace puts peak lift of the six terminal joints between frames 88 and 129 and the recovery lows between 212 and 246. Crown flex follows each tree's radial position. Root hooks catch before the crowns finish moving. These measurements describe joints rather than mesh bounds. The circular strike still resolves once at 2.65 s, radius 4.20 m. The opening starts 878 ms later. The heavy wave still starts at underside contact. No gameplay collision comes from the skeleton.

The [earth effects](../orchard_earth.gd) reuse a surface for broken soil and leaves and one for the low dust at the sampled root tips. Rockfall tumbles toward the fixed mark with satellite clods and a growing shadow. The near rim has lower arches during contraction and after closure. The 48-sided collision outline and continuous inward push are unchanged.

### Encounter decisions

- [Host selection and checks](../orchard_fight.gd) retain the opening slam, mandatory middle sequence and return to center. When another ranged slam would repeat, the Orchard can commit to a furrow fan. The provisional sector spans 0.92 radians from 2.55 to 10.50 m with a 1.80 s warning and 2.20 s base recovery. Party escape checks must pass. Sidestep either edge or close inside its inner arc.
- The entire announced sector resolves once through [existing life receipts](../orchard_hazards.gd). Five branched roots lift together, then settle for 0.86 s without more hits. [The shader](../assets/shaders/orchard_furrow.gdshader) clips against the observer in fan-local space, including the translated Arena. A surviving tendril may turn up to 1.15 radians before lock. Existing reach, arc, recovery, one-at-a-time commitment and hazard exclusions remain. Destroying a tendril removes its attack.
- Use matching builds with `orchard_walking_grove=4`. No added packet words, new reward owner, model export or save writer. Existing pre-redesign encounters keep their original route.

### Comparison and verification

The four-boss player in `Four.html` uses this revision beside prior captures of the other three encounters. The local Asset Review library has `Incoming_Models/Enemies/The Walking Orchard/Root spin review/Review.html`. Compare spins frame by frame, play the second angle at 60 fps or jump to the fan and wall lash. `Gameplay/` has 665 frames, `Motion60/` has 398. The comparison uses the first 120 frames from the preceding review. Both new recordings use solo Testing Arena, the 1100 × 720 gameplay view and Godot 4.7.2 Compatibility on RTX 5080. Positions, HP threshold and practice invincibility were staged. Playback rates are capture sampling rates. No GPU benchmark. Both recordings returned to title with zero orphan nodes. Existing native GL shutdown leak diagnostics persist. The canopy can still pass under the HUD at some angles.

See `before.txt`, `third.txt`, `chains.txt` and the accompanying rig probes. The matched `turn-physics.gd` sample repeated nine 45 s floor-10 Warden circling runs on seed 1083275937. Six medium/far traces now mixed fans and slams. The three melee traces retained their move order, total incoming damage and exposure windows. For the farther orbit, opening/middle/final incoming damage changed from 88/147/198 to 66/114/160. Middle-phase exposure rose from 3.70 to 6.50 seconds. The probe tops up HP. This measures pressure under a specific input pattern. Test real ranged play before considering further timing changes.

Focused and Connected previews completed with 288 and 419 selections on this cold worktree. Direct verification only. Inspect `.godot/validation/executions/<run-id>/<fixture>/verdict.json` in the feature checkout.

- Passed `og18-spin-<fixture>` for `orchard_arena`, `orchard_suspend`, `boss_pressure`, `network_contract`, `boss_health_hud`, `orchard_coop` and `orchard_party`. Both independent-process sizes checked the committed sector, guest damage and host escape. The guarded restart sample covered the existing committed spin, cage and wave receipts. It did not suspend during the new fan.
- The first model assertion measured only the X component of tilt. The first solo flank setup sampled a tendril 750 ms before its cooldown ended. The corrected tests measure actual inclination and use the tendril's ready tick. Passed `og18-check-<fixture>` for `orchard_model` and `orchard_live`. No production timing changed between these runs.
- `og18-check-dev02_lifecycle` stopped on Brambleknot in the new worktree because the ignored navigation binary was absent. After restoring the verified main copy of `mob_nav.dll` (SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`), `og18-native-<fixture>` passed for `dev02_lifecycle`, `orchard_live`, `orchard_coop` and `orchard_party`. The library remains untracked.

## Original motion pass

December 6, 2026 · isolated `feature/orchard-combat-motion` from local and origin main `21baa7f678259c19ebb823793e160f90a928ce8e`. Owner approved the rendered review and local integration of source `f64deae733af75139c5926a3f77789a43e22b08b`; see [actual-main verification](CONTINUITY_EVIDENCE.md#orchard-combat-motion-local-integration--december-6-2026). No package or push was authorized. The owner-approved **Orchard Combat Motion Handoff** supersedes the original prototype's walk, mobile sweep and slam art; the [original encounter](ORCHARD_IMPLEMENTATION_STATUS.md) and [arena pass](ORCHARD_ARENA_STATUS.md) still own progression, root-wall movement, reward identity and historical compatibility.

## Source, calibration and ownership

The supplied editable `Orchard Canopy Study.blend` is preserved in the owner's Asset Review collection under `Incoming_Models/Enemies/The Walking Orchard/Animation Review/Canopy Study/`. [The export script](../tools/export_orchard_motion.py) combines the three reviewed scene actions on one assembly without writing the source or exporting the review floor/camera/lights. It emits one GLB with the island's six four-joint root chains and body bone, ten tree rigs, eleven skins, eleven meshes (92,558 source triangles), and three animations: `OrchardWalk` (1.75 s), `OrchardSpin` (4.958 s), `OrchardSlam` (4.333 s). Godot imports at authored 24 fps. All textures come from the supplied and existing project-authored source; 12 extracted texture maps preserve source appearance. The 34,115,204-byte GLB SHA-256 is `64f72727e632a3a69266bae7bf0d3caa1d2b8c54fee35d7644aede13be695505`. No new external asset acquisition.

Measured source body radius at the reference pose is 0.74446; the low spin extends up to 1.16872. A uniform 3.56× runtime scale fits the existing 2.65 m body clearance and a 4.20 m circular strike. Blender local -Y maps to the imported Godot +Z facing. The source slam underside rises from 0.063 m to 0.508 m and touches the floor at frame 62 (before scaling); the imported rig test independently measures the airborne and contact positions.

| Event | Host / presentation contract |
|---|---|
| Mobile walk | 1.35 m/s provisional; 1.7088 m authored stride after scaling, visual gait sampled from actual traveled distance. Normal full-body ground travel, Frost motion scale, roots, stagger, practice movement control and locked attack/recovery holds. No attack counter or damage from walking. |
| Mobile spin | Circular 4.20 m disk, 2.650 s coil/tell, one committed contact at frame 65, 2.300 s recovery. Brake frame 86 opens the existing melee exposure after 878 ms. Warning and hit use the same geometry. Full-radius fading contact receipt, not an expanding wave. |
| Opening slam | 2.542 s tell mapped to frame 62 (underside contact), then existing heavy wave 2.8→23.5 m in 2.6 s. Root replant and canopy recoil follow the imported clip. |
| Middle/final sequence | 1.300 s first root-strike warning, small waves launch at 0/2.4/4.8 s, final heavy wave at 7.4 s. Distinct root-pair presentation remains fixed through each small impact; full body-contact beat reserved for the final wave. Delayed, separately warned rockfall at the existing timing and accepted locations. Actual damage, wave receipts and their attribution remain with the existing hazard owner. |
| Final Root Cage | Walk to center before transitioning; fixed authoritative boss position after closure, shorter directional root sweep (4.20 m outer / 2.55 m inner, 2.05 rad span) and original tendril lashes. Outer root-chain tips stay grounded through the full finisher's lift/contact. Wall contraction, player displacement, destructible tendrils, and reopening on defeat retain the existing owners. |

[OrchardFight](../orchard_fight.gd) owns selection, movement and timestamps; [OrchardHazards](../orchard_hazards.gd), the existing incoming-hit and expanding-wave owners own actual contacts. [OrchardMotion](../orchard_motion.gd) samples imported animation from host pose cues; it is not a physics, collision or damage authority. Old scheduled drag and historical captured sector/wave geometry still resolve as saved. Unmarked historical encounters remain on their existing lair route. The modern encounter marker, catalog slot, scaling, trophy/seed rewards, save and terrain owners are unchanged. Capability `orchard_walking_grove=3` requires both ordinary peers to support the revised motion/geometry; there are no new RPCs or increased snapshot widths.

## Verification — source and actual rendering

All six final source runs passed without process errors or unexpected engine diagnostics, after the last correction binding the first root-strike tell and release to the same sequence ordinal. Earlier direct tests also passed. Evidence is retained in `Evidence/Validation/orchard-combat-motion-20261206/` relative to the primary project parent (the original isolated execution directories are under `.godot/validation/executions/`). Each row uses run ID `orchard-motion-confirm-<fixture>`.

| Fixture | Verdict SHA-256 |
|---|---|
| `orchard_model` — imported rig, contact frames, movement-driven gait, grounded final tip | `116a795c95dc24024fcea38eb62193a7d7f056dc0c374750f2dc13d4207e28e4` |
| `orchard_live` — ordinary approach/roots/stagger, circular hit and escape, brake recovery, all phases, rewards | `33bb19b97613a65d7f39dd438ff1fa7b09bf932d8b734b1cfa9daf7648c8c202` |
| `orchard_arena` — movement and attack controls, arena round/rebuild | `878b1d55588b40071248d483e85cbeec4de20939add5458fcfd2fac91f02e210` |
| `orchard_coop` — independent host and guest | `d05776a5a93533725d98b53c940c6890f755e62ca8bcc8d1068caf7b512e1e21` |
| `orchard_party` — independent host/three guests and fifth-client refusal | `9bbb4f3f3d7787b07c1474ec143e03edc06dc52a5d3191ce73703b0648a3750a` |
| `orchard_suspend` — four real process restarts including mid-spin coil, moving cage, pending wave rollback and single receipt | `8595714ea3bba38afd081dd638be3ce557ad7891a79ebd05e60c846d42f82436` |

The preceding exact candidate (`orchard-motion-exact-<fixture>`) passed all eleven tests: those six plus `network_contract` (`938893d8a996276b71be3ef67ef1a5acff55d8c63dff7a54b6904fb034d5a381`), `boss_lairs` (`d44b0d3705eebdce513454efa9d41e306fae539afb0feab9dab29413f14ddb54`), `boss_roster` (`4912781decdbd478e3c2bce2080a90d5ef902c242658f6680db2d4e622a043a2`), `boss_coop` (`646f8b5264214368c95959d20b6f02727ab5133c8a8690b54ab35f8c76d96e51`), and `boss_health_hud` (`ed36042f80400658a3dd05804c87aa0458a062bba102d247a5f4ac498874ac80`). The final six repeat the Orchard-specific consumers; the last ordinal change does not modify the shared legacy routes or network handshake. No failed game assertion was waived.

Final runtime SHA-256: fight `b304add2750da0d735fda5a77ce194e07fb5e6d9b7710614609669afb1bdea48`, motion `8ef2f0981a853b3ab72f0304ba5c7f5595c61ebd32952cab699f22deb33d4b71`, rules `999add858e566fbbe094d60cb6da9b1bbbeda6527238e802fe88803c21657963`, hazards `b3f82f4ee77254da58a32282c30493d2ebe1c1d376c718f9e0141d0373f876dd`, model `c4f2e35d5b49fe1cb2e6bdc3eb674b66536684db25b62716d26958200bea4626`. Import at 24 fps verified. The first planner attempt correctly stopped for a missing new script UID; the next reported four unmatched historical normalization scopes in `boss_encounters.gd` and `boss_lair_visuals.gd`. Generated the UID, added narrowly scoped normalizations for the new spin balance/disk/warning/receipt/audio without deleting old coverage, and regenerated the mechanics map. All 83 planner self-tests passed. The official focused preview selects 265 of 403 suites, `blocked=false`, `uncertain=false` (preview SHA-256 `20fe215b7e909cb9820d410853d7b394b138740c7789b60ddd0d4eba00533da4`). This is selection evidence, not a claim that all 265 suites ran.

Final actual rendered evidence: `OrchardMotionReview03` in the development chat workspace contains 179 full-size PNGs and four stepped normal-camera GIFs (`walk-and-spin.gif`, `body-contact-slam.gif`, `small-waves-and-finisher.gif`, `root-cage.gif`). The fixture uses ordinary title/Garden/gate entry, the real host encounter, a fixed observer between related frames, and fresh self-verifying storage; it ends the expedition and returns to title. Final `render.log` SHA-256 `e7815e6852ba8df048f0e228d61817999fd718daea30b1d9621aac238e4798c3`. The GIFs are sampled gameplay frames, not continuous human input recordings.

At 1100×720, GL Compatibility, RTX 5080, 120 FPS cap, short warmed samples had p95 8.40 ms at body contact, 8.34 ms at finisher front, 9.51 ms at the anchored short sweep and 8.69 ms with the anchored slam. Whole-frame primitive counts during combat were approximately 363,000–395,000 (includes arena, shadows and UI; not boss-only triangles). Significant intervals were cold entry 379.80 ms, spin first release 17.78 ms, rockfall-in-flight 22.59 ms, final boundary swap 54.17 ms and tendril removal 31.55 ms. These capped, short intervals do not measure uncapped rendering headroom, and do not close known first-use or performance issues. Rendered co-op, low-end and separate-PC performance are unverified.

Primary main and origin/main were rechecked at `21baa7f678259c19ebb823793e160f90a928ce8e`, with no pending paths. The new worktree's status-only import entries are byte-normalization artifacts, not authored edits; only the explicitly reviewed new model/runtime/scopes/docs belong to the feature checkpoint.

## Review procedure

Launch the isolated project and open Settings → Developer Garden → Enter Testing Arena. In the Workbench (F4) select Enemies → Boss → The Orchard That Walks. Start outside close range and observe the walk-to-coil stop, dodge outside the complete circular warning, then close during the brake. Test the single heavy slam, middle three-pulse and finisher pattern, and the final moving Root Cage. Toggle enemy movement independently: walking should stop, but legal stationary attacks still work. Reset the practice round to replay the opening. Normal Wilds entry retains the rare, original boss selection and reward path.

The pace, reach and choreography are provisional for human visual review; no other boss, balance model, neural training, save migration or release changes are included. Previously documented persistence, validation, rendering stalls, lower-end hardware and internet compatibility limitations remain outstanding.
