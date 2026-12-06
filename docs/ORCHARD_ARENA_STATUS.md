# The Orchard That Walks — torn orchard environment pass

The [reviewed combat motion pass](ORCHARD_COMBAT_MOTION.md) uses this same arena and contracting wall; its newer camera evidence supersedes the old model and mobile attack motion shown below.

2026-12-04 · Authorized arena pass on `feature/orchard-arena`, descending from the exact verified Drowned Congregation checkpoint `a2e3ca0d9e8bef1331cda47d012d4d0595cb87e8`. Original environment checkpoint: `715159da6d0d7b2dfd3b1cecd95d3fa63adcbcfe`; its evidence below is historical to that revision. The owner's [contracting-wall follow-up](#contracting-root-wall-follow-up) supersedes its stationary wall emergence. Primary main remains `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`. The original [Orchard combat record](ORCHARD_IMPLEMENTATION_STATUS.md) and the Drowned/Bloom/Matriarch records are preserved. This is a source and controlled visual-review candidate, not a release or integration authorization.

## Arena and ownership

The approved `Mystical_Garden_Boss_Arena_Pass_Brief.md` and linked Orchard encounter handoff ask for recognizable torn rows, standing trees, broken roots, soil scars, open movement routes and visible closure. The ordinary marked `walking_grove_v1` encounter now enters through the gap in the outer rows. Native orchard-floor textures B and D produce a broken soil/litter surface, ragged root sockets, two irregular drag furrows and subtle fissures along the future cage. Approved project tree A–D, stump, log, rock and roots models are reused. Tall wood frames the existing exterior bank, using local canopy thinning; uprooted wood and shallow root remnants dress the interior in narrow, broken rows. Standing feet are outside the actual playable outline, rather than introducing unexplained interior collision. This is a flat combat surface with visible, shallow damage to the orchard; hollows are presentation, not pits that trap players. The 22 m circular floor and 8 m wide approaches, connected side routes, open central stride, landmarks and boss movement are unchanged.

The [environment renderer](../orchard_arena_environment.gd) uses deterministic cosmetic records and shared [scenery resources](../assets/terrain_m02/revised/scenery_art.gd). It consumes no gameplay RNG and retains the same cosmetic placement through phases/restarts. The [floor shader](../assets/shaders/orchard_floor.gdshader) reads the row pitch and authoritative cage radius. [WildsBossLayout](../assets/terrain_m02/wilds_boss_layout.gd) supplies the same open and inscribed 48-edge outlines used by the actual terrain. No gameplay layout or hostile capability changes are introduced.

The final warning makes wood emerge at the existing seam from the replicated pose timing (at most step-over height until closure). The unchanged `OrchardFight.close_cage` creates the real 13.8 m final floor and its attached destructible tendrils, safely bringing stranded lives into it. The [intertwined wall](../orchard_arena_visuals.gd) uses the actual closed contour: a continuous root mass and individual curved tapering arches, with lengthwise bark grain. The former outer routes and perimeter remain visibly beyond the wall; only the view is retained, not walking/navigation. Victory removes the wall and restores the old accessible floor. No phase, damage, danger geometry, enemy hurtbox, health, timing, trophy, settlement, save schema or snapshot payload was changed. The original unmarked historical encounter continues to use its historical art; the marked suspended encounter uses this presentation with the same physical layout. The host still owns all gameplay.

## Rendered review

Final capture: sibling folder `OrchardArenaReview03` under `C:/Users/sutte/Documents/Codex`, 38 PNG frames plus `render.log` (SHA-256 `3e321add7a73267e89ec23be5d6f7dc0b927b167f1747e6990252eb47a7a1fb4`). Godot 4.7.2 Compatibility/OpenGL, RTX 5080, 1100 × 720, normal 6.8 m sight, default 120 FPS cap. The fixture opens the actual title, awakens a disposable Garden, enters the ordinary gate, and uses seeded ordinary boss admission at floor 10; it then steps the real combat clock and actual accepted actions/thresholds for comparison. It is not a full human playthrough or a new art-only fight implementation.

| Capture | What to review |
|---|---|
| `00-orchard-entry.png`, `00-broken-rows.png` | Entrance and broken planting rows before engagement; walk from the entrance into the orchard under the normal fog/camera. |
| `drag-00.png`–`drag-11.png`, `02-drag-recovery.png` | Roots plant, boss heaves on the open floor, recovery and clear route. |
| `03-root-slam-lift.png`–`14-finisher-front.png` | Actual broad sweep, traveling crest, dodge, rockfall and finisher against the new ground. |
| `15a-seam-before-cage.png`, `15b-same-route-closed.png` | Same observer and camera; dormant seam versus actual closed route, with matching exterior. |
| `15-future-root-cage.png`, `15-late-emerging-roots.png` | Real inward tell and low emerging roots before the host closes the floor. |
| `16-cage-wall-and-tendril.png`–`20-anchored-slam.png` | Contiguous intertwined wood, separate attackable tendril, warning, its destruction and continuing anchored slam. |

Earlier `OrchardArenaReview01` and `02` are retained iterations: the first ground/straight seam and old fence-like cage gave way to a more muted soil, jagged fractures and lengthwise curved roots. The same-view pair was moved off the gate so the blocked route itself is readable. No final denser boss canopy, source model replacement or new texture artwork is included. Art review and human motion/difficulty judgment remain open. The legacy gate/UI labels, sight model and normal camera are unchanged.

The representative seed `1083275937` uses eight static scenery batches, 107 instances, and 367,866 total instanced source triangles (not all visible at once). The new root wall is a single mesh; its temporary emerging view is cleaned at closure, and the middle phase reuses the existing environment instead of rebuilding. The source CPU `floor_generation` recorded 41.576 ms on opening and 41.546 ms on actual cage closure. The rendered samples are short controlled, capped frame-readback intervals, not uncapped headroom or sustained play benchmarks. At the entry the first-use interval was 951.03 ms (16 frames, median 8.30 ms); warmed broken-row and same-seam captures were median 8.29/8.31 ms, worst 9.23/8.82 ms. Cage closure had a 50.19 ms worst interval (16 frames, median 8.34 ms), late emerging warning 8.52 ms worst (12 frames), and the subsequent wall/tendril view 8.41 ms worst (6 frames). Visible frame monitor counts ranged from 177,628 primitives / 390 draws at entry to 290,760 / 437 at the anchored slam; the wall lash sampled 443 draws. The historic first-use rendering stalls are not resolved; this additional measured cold stall is retained without attributing its cause. No lower-end hardware, rendered four-player, package or separate-PC acceptance is asserted.

## Validation and exact input identity

New `orchard_arena` exercises the same opening and final collision, deterministic visible rows, seven representative seeds using actual tree-mesh height bands (not just center positions), exact wall outline, four independent actual movement escapes from the old perimeter during the real committed warning, actual queued Warden melee after each closure, no transition HP loss, legacy marker distinction and phase/rebuild cleanup. Fixture-controlled threshold/anchor setup is separately complemented by the complete ordinary rotation in `orchard_live`. The original `orchard_arena-draft01` failed on three projecting tree root bands inside the authority; placement was corrected and `draft02` passed. The seven-seed `draft03` then passed. Existing pair/party, guarded restart and DEV02 fixtures now independently require the modern environment, real wall, cleanup and released view, as appropriate to their existing duties. No expected failure was waived.

Final executable checks use the self-verifying disposable validation roots under `.godot/vd/`. The run group is `orchard-arena-acceptance-01` at `.godot/validation/runs/orchard-arena-acceptance-01/<fixture>/`; immutable per-peer logs, `*.json` and `verdict.json` identify exits and exact fixture hashes. The exact parent recorded during execution is `a2e3ca0d9e8bef1331cda47d012d4d0595cb87e8`, with these working-file SHA-256 values subsequently committed:

All 22 predeclared suites passed strict completion checks, with zero process exits and no unexpected engine errors. This includes an actual disconnected guest parked at the old perimeter and rejoining the closed floor, four-player admission plus fifth refusal, ordinary rewards and boss defeat/release, guarded Save & Quit and window close (including a verified failed-write rollback), and ordinary Developer Testing Arena effects reset.

| Suite | Seconds | Process exits |
|---|---:|---|
| `orchard_arena` | 10.812 | 0 |
| `orchard_model` | .360 | 0 |
| `orchard_live` | 7.766 | 0 |
| `orchard_coop` | 10.328 | 0, 0 |
| `orchard_party` | 27.266 | 0, 0, 0, 0, 0 |
| `orchard_suspend` | 28.015 | 0 |
| `dev02_lifecycle` | 77.110 | 0 |
| `boss_roster` | 12.485 | 0 |
| `boss_lairs` | 24.297 | 0 |
| `boss_phase_fights` | 7.844 | 0 |
| `boss_coop` | 14.766 | 0, 0 |
| `world_presentation` | 3.219 | 0 |
| `modern_terrain_cutover` | 12.469 | 0 |
| `world_snapshot_codec` | 6.187 | 0 |
| `combat_readability` | 6.750 | 0 |
| `content_validation` | 5.640 | 0 |
| `network_presentation` | 7.844 | 0 |
| `network_contract` | 5.547 | 0 |
| `drowned_basin` | 3.219 | 0 |
| `drowned_live` | 6.844 | 0 |
| `bloom_live` | 7.469 | 0 |
| `matriarch_live` | 10.625 | 0 |

Exact working-file hashes:

| File | SHA-256 |
|---|---|
| `orchard_arena_environment.gd` | `b15e06a230aebd0a319c9d3ca5a0993439262e64d0c055b5bae7b7c387ff80a4` |
| `assets/shaders/orchard_floor.gdshader` | `882d2164b4635cfec5d832864909e13baf20dc2ab955f2e7dc01277f9fca8817` |
| `orchard_arena_visuals.gd` | `bf8e32c54b0dab5f187688644a147d4fb6d586044944bca50d898a0a642ce50e` |
| `assets/terrain_m02/wilds_boss_layout.gd` | `2602c23926fdd49df0f63e6d2289810f513d9e66dbec0b6b5fa1d36ba5f3cc21` |
| `stage.gd` | `80a50bc3e35ef2e30c0cb1e27bb6a3dda66dece888777f05cf4390f70a6676cc` |
| `boss_lair_visuals.gd` | `bf3b1a42b8b55996169be00751a3edbb5b62ea0f684332b89493bbd6c3ae61ae` |
| `tests/orchard_arena.gd` | `e0cc14fd3a958378db1580ec1f5361484ff95cfbb19daa98c071c4e667ee4ddc` |
| `tests/orchard_coop.gd` | `c85c2e156d2dc1bec1c173ac602767b021e83f9c11783b0a3754632dffe589c9` |
| `tests/support/orchard_practice_case.gd` | `26d6abf9ee11892c206a1d3a52496db05a6c6ec2bd0e2cf3938a024bfbba85f4` |
| `tests/support/orchard_render.gd` | `d10a7dab6ab459164422bb490da810f356252703ff5fc195c0aa59a425ad8c99` |
| `tests/support/orchard_suspend_process.gd` | `63537767381a1d7ff6cc5666062198e4093049e57d417a504b052a2d438bc1fd` |
| `tools/test_map.json` | `941a59bb33a0e08abff6cf27734fb4554bb75ea3a58ab85985c4ed69ff054ef8` |
| `tools/validation_scope_matches.json` | `5927295465c8bcf4195dad1ccc1686a8cf49c62a4e80cc3b3f8f3517ee7a39a5` |

The first compound preview explicitly refused the proposed manual-only `tests/support/orchard_render.gd` as an automatic fixture input. It is retained as manual render evidence; excluding that non-executed preview path and including the actual runtime and registered fixture consumers yields an unblocked, certain plan. The snapshot reported zero scope warnings. The regenerated map contains 396 suites. Final plan files and hashes in `.godot/validation/`:

| Preview | Selected | SHA-256 |
|---|---:|---|
| `orchard-arena-scoped-focused-plan.json` | 166 | `d987bb9fc795d3a97c025358e0a991bb2d67760aec7279aa01b69757332e20cc` |
| `orchard-arena-scoped-connected-plan.json` | 280 | `621813a653b831f65cccfa2bdcd5c345f8d0419133f488740e0e4c9afa0a56f4` |
| `orchard-arena-compound-focused-plan.json` | 261 | `213688da672dead8e4afb7bdb3c7854d1f789cc88d5164b4302c9dc5fd91e4c3` |
| `orchard-arena-compound-connected-plan.json` | 388 | `7d179a41baf37d0fcd99e523ce038c1021298ed86afb38d7ca2f373cfb5359db` |

These are previews, not blanket passing evidence. The approved test policy limits this pass to the affected Orchard and representative shared/boss/ordinary networking suites. The 714 tracked import-status entries were compared individually to their normalized index blobs; all equal, only index status refreshed. The ignored native navigation DLL was copied from the verified Drowned worktree (`E40720C8718A5818F12DAB354539F9259AAFF90ED6548DF3652701B49138BDA4`); no collaborator framework/training changes or new production save writers.

Tooling: the initial 117-test run had 116 passes and one failure in `test_network_fixture_lock_excludes_an_independent_process`: its independently launched child received the legitimate global-network-lock timeout while the game campaign was also running. After all game fixtures released that lock, the exact unchanged test passed in isolation (0.336 s). All 117 distinct tooling checks have passing evidence; the original concurrent run is not relabeled as clean, and neither the test nor its timeout was modified. Existing Garden layout, native geometry, guarded unawakened-Heart, renderer, and separate-PC limitations remain documented in [continuity queue](CONTINUITY_QUEUE.md).

## Manual review

Open the isolated `OrchardArena` Godot project. Settings → authorized Developer Garden → Enter Testing Arena → F4 → Enemies → Boss → The Orchard That Walks (Single). The opening and final floor match ordinary expeditions. Enable movement and attacks; use invincibility only when concentrating on art. Ordinary eligible rare-floor selection also uses the scene. Review the entrance, sweep height and root cage from both the side and gate approach. The Bloom and Matriarch environment passes, final Orchard boss canopy, human balance and local integration are separate approval gates.

## Contracting Root Wall follow-up

Owner clarification, December 4: the root wall should itself push everyone inward, including anyone who remains at the edge. The previous safe final relocation prevented stranding but occurred at the moment of closure. The new host-controlled 26.5 m → 13.8 m contracting root wall moves throughout the existing committed cage timeline. Its initial contour encloses even the corners of the original approaches. Movement uses the current scaled 48-edge contour and root/foot clearance, not a fixed central circle applied after the event. `Battlefield.slide` and `dash` cannot cross the moving front. Every host tick carries the affected players ahead of the roots without damage or a voluntary action; the final small-floor swap remains authoritative and retains its legality fallback. The final seam is still shown as the inward destination, with a specific non-damaging Root Cage prompt. Both the opening and final arena bounds and the boss's attacks, damage, rewards and tendril budget are unchanged.

Guest prediction and root presentation read the existing compact campaign active-radius sample. No new RPC, packet field, or permanent storage is introduced. The Orchard compatibility capability is bumped to 2; different semantics cannot silently mix in ordinary multiplayer. Parked players returning during the sweep join safely inside the current wall; those returning after closure still use the exact final surface and existing tendril-safe fallback. Mid-closure guarded suspension reconstructs the moving boundary from the saved committed plan and clock. Developer attack cancellation clears the temporary constraint; no additional production writer or collaborator changes.

The initial movement checks in `orchard-closing-draft01` passed, including a completely stationary actor at `(0,0,-24.3)` and an actor holding outward movement and attempting an outward dodge. The largest individual 60 Hz displacements were 0.087 m and 0.097 m respectively, with full starting HP and no end-of-sweep relocation. Two other approach angles still use actual voluntary walking and all four actual melee contacts succeed. The initial lifecycle run `orchard-closing-lifecycle01` passed pair, party and DEV02. Its guarded fixture failed because the previous real heavy crest had already applied 16 HP loss (diagnostic `damage_applied` precedes `orchard_cage_rise`); the new assertion measures HP from the precise start of the wall and preserves that HP on restart. The unchanged gameplay then passed `orchard-closing-suspend02`, including a real additional mid-sweep Save & Quit and subsequent guarded restarts. The failed attempt is retained; no damage check was removed.

**Final exact acceptance:** `orchard-closing-final01` passed all 14 predeclared suites with strict per-peer zero exits and no unexpected engine errors: `orchard_arena`, `orchard_live`, `orchard_coop`, `orchard_party`, `orchard_suspend`, `dev02_lifecycle`, `world_guidance`, `network_contract`, `world_snapshot_codec`, `network_movement_coop`, `modern_terrain_cutover`, `boss_lairs`, `drowned_live`, `matriarch_live`. In four-player tests, the parked guest rejoined before closure and the other idle guests were pushed into the same accepted moving boundary. The pair retained the after-closure rejoin case. The guarded fixture now includes three real process restarts (one while the wall is still moving, the others preserving the existing final-phase wave and destroyed tendril). The new non-damaging guidance and legacy lairs also pass. Logs and exact per-fixture script hashes are in `.godot/validation/runs/orchard-closing-final01/<fixture>/verdict.json` and its peer log files. The preceding committed input was `715159da6d0d7b2dfd3b1cecd95d3fa63adcbcfe`; the tested runtime hashes before this follow-up commit are:

| File | SHA-256 |
|---|---|
| `orchard_moves.gd` | `c3710bc0f994f37442a357b4342b74b0084f835bd6b263a1c2fc283ad292aff3` |
| `orchard_fight.gd` | `99d4d7a969c57b37529dfb8fccc8e9632adb03c778a0669a913eeec31d8b6d9d` |
| `battlefield.gd` | `44d5dcd7481d48a70e31e62b9cc542bf202fbd2e0711bc44ced7a0b7904e1c14` |
| `game.gd` | `8d21f2b25d63736c33d67ed565139e742eef44665d972629452285401ce227af` |
| `stage.gd` | `d824b89056ff85193ae364b2ba0d39002a04ce902fc94c4d867e98c6491444be` |
| `orchard_arena_environment.gd` | `35cd26041d87e4cf5e0eba88b0204475b7cdb8bfcc6dcf7f12f8be2f7546e683` |
| `guest_replication_world.gd` | `85f75a748c28c6618ec53097a07c16b59ef35250d2323f5cc48dd92ba32b1226` |
| `expedition_continuation.gd` | `e5906778f3d88cdf2a017aff159c9f3af56d6a401fffa7edd26e1fda2529a645` |
| `network_contract.gd` | `64c0f898ae03e6218b65d6d6e0abde608e5b39e0049e6c09d6e5696102d57f3c` |
| `ui/gameplay/world_guidance.gd` | `be349c364494393a74dea33ebb62fc2042070bf6aa1ad63254b3b3d45c0a2934` |
| `developer_arena/practice_world.gd` | `ca140e6f10ad71e07677494d06737aad03e17f201bd716db1e6bb6beceaccbba` |
| `assets/terrain_m02/wilds_boss_layout.gd` | `a60db9b1bb561088d72c41bc3e5a93737aebefec51f6cad0b2eba99ed3c5c640` |
| `tools/test_map.json` | `33749f670d16343f466085d03c7ae0aa2307360c89c5ecfb9bd4adb727c7bce9` |
| `tools/validation_scope_matches.json` | `255f80fcc2808b3481e1ea8b1007eccef656cae1548bd3bafe909da2fa2148d8` |

Official planner snapshot: no unmatched scopes, 396 registered suites, Focused 263 / Connected 390 unblocked (conservative shared-owner preview, uncertainty retained; not a Full run). Final plan hashes: Focused `7e6ab57a4e081d5aa33cd7c389954e110373a0c073f41df823f167c1bb9b6703`, Connected `16c892f830de71f748254ac7edc3c15febf4a169962dda92ed729259289d128c`. The three focused tooling checks for additive adapters, missing matches and scoped signatures pass. No broad release campaign.

**Current visual review:** `OrchardRootWallReview02` (46 frames, `render.log` SHA-256 `620fa62bc880f00b0ef6127a5ca654d23758c995821963f5c97ac41cb05f5c89`) supersedes the original stationary-rise sequence. `cage-contraction-00.png` through `06.png` follow the actual stationary player as the wall emerges from the surroundings and travels through the broken rows. `15c-carried-player-inside.png` shows the same player and 100/100 HP after the final floor swap, with no fixture repositioning during contraction. The separate fixed-position before/after seam pair and anchored combat captures remain. On the RTX 5080 short 120 FPS-capped samples, the seven contraction capture intervals had medians of 7.82–8.30 ms and worst intervals of 8.37–8.84 ms. Initial cold-entry and actual final-swap intervals included 370.18 and 85.07 ms spikes; the prior performance finding remains open. There is no per-tick terrain reconstruction, no rendered four-player/low-end verification, no package or release, and main remains untouched. The feature is ready for owner review.
