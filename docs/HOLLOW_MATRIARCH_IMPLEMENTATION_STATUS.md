# The Hollow Matriarch — playable nursery prototype

2026-12-04 · `feature/hollow-matriarch` descends from the verified Nameless Bloom feature checkpoint `e6437f925431bda01db7c726067d31e40e72b3f2`; the integrated primary main remains `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`. The commit containing this record is the Matriarch source checkpoint. No integration, export, migration, training or Drowned implementation is included.

The later [nursery environment pass](MATRIARCH_ARENA_STATUS.md) is the current art reference; this original checkpoint remains the fight, geometry, and historical acceptance record.

## Approved direction and ownership

The December 4 Matriarch/Drowned prototype handoff and companion Boss Concepts review specify a witchlike mobile nursery keeper, real temporary paired rib obstacles, visibly hatching pale saplings, and a final scream/rising tendrils while keeping the brood limit. This checkpoint deliberately omits the optional sequential bed eruption, Drowned basin and later Orchard/Bloom arena passes.

- Ordinary Wilds selection preserves catalog kind 22 (`matriarch`), eligibility, rarity, scaled HP, class progression and original trophy/lineage seed mappings. New admission sets `hollow_nursery_v1` and phases 3–5; historical unmarked phase-0–2 suspensions keep the old Nest layout, attacks and brood. No catalog, trophy or profile ID is recycled.
- `matriarch_moves.gd` declares geometry and tuning; `matriarch_fight.gd` locks pursuit/cast/bed choices through existing EnemyTactics; `matriarch_hazards.gd` reuses existing encounter hazard storage and current-life pending-contact receipts. Rake and snap contact are sampled only once, at their deadline. The strip raises real collision only when captured damage outcomes can finish; no passive repeated damage is assigned to raised rows. The original guarded incoming-hit and departure settlement owners handle rollback, durability and statistics.
- Battlefield and WildsBossLayout are the authoritative movement/nav owners. Authored center gaps and outer approaches are certified for all permitted sets of raised rows. The Matriarch uses the same base arena with only her temporary row bodies omitted from her stride; players and saplings use ordinary collision/navigation. A late player/fallen body or scout overlapping a new row base is moved the shortest sampled legal retreat rather than being trapped or dealt extra damage. Parked guests are checked on rebind. The low raised rows block walking and melee line clearance, not ranged sight; the boss cannot brace on a row while striding across it.
- The initial participant count fixes the live brood budget. Reused encounter-only Stalkling kind 24 carries a distinct `matriarch_sapling` tag. Actual HP and confirmed defeats use the ordinary roster and ER01; summoned saplings do not award collection, trophy, seed, XP or familiarity. They use normal existing pursuit and pounce execution, with the discretionary skill/vault approach disabled so the raised route changes matter. A killed sapling frees capacity; a newly hatched life receives a fresh token. Confirmed boss defeat retires remaining brood and temporary hazards without extra defeat/reward events.
- Dynamic terrain is reconstructed from the validated raised entries on resume. The existing campaign phase word packs the modern phase and four-bit row mask for Matriarch only; the guest unpacks phase and masks independently and pauses prediction if its terrain has not caught up. Wire size is unchanged and the handshake includes `hollow_nursery`. The visible ribs and awake beds update without rebuilding the entire rendered floor; nonblocking root decorations never write collision. Solo Developer Arena uses the identical ordinary scripted repertoire; clearing effects preserves phase/current brood but removes pending attacks and raised temporary rows, while Reset Round starts opening. No new save writer or collaborator-owned neural behavior is introduced.

## Initial values, subject to playtest

| Feature | Initial prototype |
|---|---|
| Nursery | Circular 17.5 m arena, gates at ±15.7 m; eight beds 12.1 m from center, spaced at 45° with a 22.5° offset. Two hatch positions per bed, ±.73 m tangential. Open middle for melee/pursuit. |
| Matriarch | Ordinary catalog base speed 1.3 m/s; new 1.28 m body radius. Pursuit to within 5.8 m, except when recovering or otherwise mechanically restrained. No special speed penalty on her own ribs. |
| Rake | A 164° sector, 6.8 m radius from captured body center, 1.9 s tell, 2.45 s braced recovery. One hand plants while the other extends through the locked arc; uses normal phase-scaled boss damage. |
| Snap | Four stable strip sites at cardinal directions, 6.8 m from center. 8.0 × 4.16 m warned/contact rectangle, two 0.46 m thick separated rows with 2.20 m center gap and open outer approaches. 2.05 s tell, 12.5 s raised lifetime and .65 s visual sink. 1.8 s recovery earlier / 1.15 s final. At most two distinct strips pending or raised. |
| Opening | Alternates rake, snap, single-bed hatch and rake. Two active beds, groups of up to two. Hatching 1.85 s tell plus 1.7 s recovery. No arbitrary unrelated opening escorts. |
| Middle | ≤65% boss HP at a safe boundary; four active beds. Preserves pursuit and attack rotation. At least one committed middle cast precedes the final transition. |
| Final scream | ≤30% after the middle. 2.7 s charge with lifted independent hair tendrils, progressively exposed fissures and the nursery root channels lighting toward the beds; no damage merely from scream or awakening. 1.35 s recovery. All eight beds become active. |
| Final rotation and brood | Ribs, rake, ribs, hatches; more frequent route changes, plus up to two beds per hatch. With enough free capacity, four saplings across two beds; small available capacity uses one per selected bed. Cap remains 2/4/6/8 for 1/2/3/4 initial participants. A bed site occupied or blocked at actual release is not forcibly filled. |

The schedule certifies a nominal walking escape with added clearance for each committed danger against current rows; the proof does not guarantee a route for a deliberately slowed or immobile actor. The final gap and ends can provide usable movement even when two strips overlap in time. Exact speed, warning duration, caps, damage and recovery remain unapproved human difficulty tuning.

## Art, audio and camera evidence

The pale witch and sapling use project-authored simple jointed meshes, independent leg/arm endpoints and hair tendrils. The rake hand braces/extends/withdraws; cracks increase from opening through final. Curved tapered rib meshes rise, hinge inward and retain their row-base silhouette, then sink. Nursery beds use textured soil and paired emergence sites. The low root paths and final light trace are decoration. No imported replacement boss or third-party scenery was used. The existing Orchard bark normal and ground texture supply grain and soil. The project-authored 1.8 s mono scream is `assets/audio/cues/matriarch_scream.wav` (SHA-256 `ef275850791237ff23554ead13e14a668c1f4d12c8a2d3e85fd4bbbc6a1f3532`); editable deterministic synthesis at `assets/audio/source/generate_matriarch_scream.py`. Its cue travels through the existing spatial SFX event, priority and deduplication owner, with peak and mixer gain restrained. No new external license.

Actual Godot GL Compatibility, NVIDIA RTX 5080, 1100×720 normal camera and ordinary title/Garden gate entry, seeded floor 10. Three rendered sequences (29 active PNG frames each) under the Codex Documents folder:

- `MatriarchFixture_20261204_120427`: initial pale/hard-edged stick limbs, white bed surfaces and fence-like rib posts.
- `MatriarchFixture_20261204_120836`: curved ribs, softened articulated pale body, saplings, dark soil, root channels and new scream cue.
- `MatriarchFixture_20261204_121038`: final corrected outward tube winding, curved solid roots and connected soil; no engine errors. Capture log SHA-256 `471f5bd58ed0a9d02d399cd610a1b3a79eeb443a2ce974c34043c84fb9b11313`.

Representative frames: `pursuit-00..04`, `01-rake-anticipation`, `02-rake-contact` (actual contact/HP), `03-melee-recovery` (accepted attack), `04-rib-strip-warning`, `ribs-rising-00..03`, `05-closed-ribs`, `06-live-gap-walk`, `stride-00..03`, `07-brood-rising`, `08-hatched-saplings`, `scream-00..04`, `09-final-cracks-and-tendrils`, `10-two-raised-strips`, `11-confirmed-victory`. These are controlled gameplay frames, not representative completed human playtests. Sequential frames show pose changes rather than merely idle renders. The rough pale silhouette and curled rows read against the terrain, and the gap remains visible; the bed/soil/root language needs final organic art, and the extended rake limbs and hair are intentionally simplified rather than final rig animation. Visibility outside the ordinary sight radius is not expanded. Actual manual difficulty/readability tuning, lower-end graphics and frame-time acceptance remain unmeasured.

## Verification and retained initial attempts

`matriarch-initial-matriarch_model` passed all eleven permitted mask combinations, the initial `matriarch_suspend` passed verified lethal rollback and guarded process restart with a raised and a pending strip, and `matriarch-initial-dev02_lifecycle` passed the actual Developer Arena path. The initial solo reached the final rake but failed its endpoint/HP check. The subsequent version added a .40 m escape margin, tested exclusion from the exact sector and read the actual rake receipt; final escape was 100 → 100 HP and zero rake contacts. It also verifies a live sapling routes around an actual blocking row. `matriarch-revised-matriarch_model`, `matriarch-revised-matriarch_live` and `matriarch-revised-matriarch_coop` passed. The move from a raster scan to authored candidate routes avoids a full grid rebake; no unmeasured speedup is claimed (whole-model fixture wall times 6.375 s vs 7.468 s are not a controlled per-transition benchmark).

The first four-player attempt (`matriarch-revised-matriarch_party`) passed four-player admission, fifth refusal, synchronized warning/collision, all eight initial brood and the final scream tell, then failed a fixture expectation of exactly four living after the final scream. The retained host journal at `.godot/vd/3ffaaebdaabd/Mystical Garden Prototype/diagnostics/session-20261204T170256-29904-d853261b/events-000001.jsonl` proves an ordinary middle hatch produced two saplings (seq 247); the final scream spawned four more (seq 316: active 6, limit 8). The assertion is now the exact prior live count plus captured admitted sites, still bounded by the original party cap. The host and waiting guests' failed verdicts remain retained. No production cap was changed or failure waived.

The final art/audio campaign `matriarch-final-*` exercised 23 distinct suites. Twenty-one passed. The four-player repetition passed the brood assertion, reconnect and two live strips, but failed the final ranged boss contact. The fixture had selected an ordinary melee-clear approach without checking the actual projectile lane against six living brood; earlier logs do not establish the precise reason for the missed shot. The revised fixture explicitly measures clear projectile geometry and prospective interceptors. In the independently repeated four-player run it selected (4.589935, 0, 7.65) instead of the former (0, 0, 10.3), and the actual queued Ranger hit reduced boss HP 462 → 452. It then verified real melee victory and all private rewards. The other failure was `network_presentation`: the initial nursery guard assumed a tactics property in a non-nursery movement-only fixture. The guard now first checks the actual field is Matriarch's; its new regression verifies prediction pauses on a stale row mask, resumes on the matching mask and stops at actual collision. Ordinary terrain assertions remain unchanged.

The exact final `matriarch-exact-*` follow-up repeated seven affected suites after the one-line movement guard and deterministic test changes; all seven passed with no reported engine errors. Taken together, every one of the 23 focused suites has a passing result. The other runtime/presentation inputs did not change between the final and exact campaigns, and the refined normal-camera captures predate only the nonvisual guest guard and fixture correction.

| Coverage | Passed fixture suffixes |
|---|---|
| Nursery geometry, combat, party and guarded restart | `matriarch_model`, `matriarch_live`, `matriarch_coop`, `matriarch_party`, `matriarch_suspend` |
| Authorized practice and historical bosses | `dev02_lifecycle`, `boss_roster`, `boss_coop`, `boss_phase_fights`, `boss_lairs`, `modern_terrain_cutover`, `bloom_live`, `bloom_coop`, `orchard_live` |
| Snapshot/presentation, existing audio and statistics | `world_snapshot_codec`, `network_presentation`, `event_audio`, `world_presentation`, `combat_readability`, `expedition_statistics`, `monster_rewards`, `content_validation`, `enemy_framework_live` |

Evidence: `.godot/validation/runs/<run>/<fixture>/verdict.json` and peer logs, including all failed attempts. The seven exact results are `network_presentation`, `matriarch_coop`, `matriarch_party`, `boss_coop`, `bloom_coop`, `world_snapshot_codec` and `world_presentation`. Each used disposable storage and the existing strict execution checker. No Full-suite, separate-PC, migration, packaged-build or graphical frame-time certification is implied. The existing documented native geometry, unrelated guarded Heart, renderer and performance limitations remain separate.

Final mechanics map: 390 active suites; zero unmatched scopes. Both official previews for the new five modules and exact guest-mask region succeeded (Focused 257, Connected 382; no blocked/uncertain inputs). A broad dependency selection is not a Full-suite authorization. All 117 tooling self-tests passed. Plan evidence in `.godot/validation/matriarch-focused-plan.json` SHA-256 `82fb3aacc5b5676d0c96bd158dc0b8fdcb80b344f7fcdac7302fc572dc68e176` and `matriarch-connected-plan.json` SHA-256 `4047f7310c7fe3b0c71103ac2a5873ce7b6c5844331e5ced0e671aaa33986795`. The initial compound preview included the conservative bare dispatcher/body scopes; the final exact preview does not hide those shared dependencies. Only the focused cases listed above were executed. The 713 tracked Godot import status entries generated by the new worktree were byte-normalized and verified against their existing index blobs, then refreshed without content changes; only the newly authored scream and its import settings are committed.

Source fingerprints (SHA-256, final rendered and gameplay inputs):

| File | Hash |
|---|---|
| `matriarch_moves.gd` | `8294a161aab6e81781d73c32dda43622c84ff7986398dc5ff1ab2b705ae3657d` |
| `matriarch_fight.gd` | `acdd1996d3c9641aa31d51d388a8d623d0b5f74d5b82719d5985b29fb52a7b87` |
| `matriarch_hazards.gd` | `89edaf1def7172995cab6eeee562a8410d5ac8aefc0349571358434261d6420a` |
| `matriarch_model.gd` | `b8703206bb0c148bceb1152f7aae697eab686855897aa13e6e3ea76651da648b` |
| `matriarch_arena_visuals.gd` | `46a2a7eb31ba8612eec34868dbc13ba14ac57bf847c693639f2e10b0dc969f45` |
| `game.gd` | `9ddc05c7cee958630babead26615d444d4516cf9a6fc298d0cd1e975662d2c7d` |
| `battlefield.gd` | `e146009f63c00d53e4bcc51041bf787d2b42ec7694c83ac4a9ae229da734d8a0` |
| `assets/terrain_m02/wilds_boss_layout.gd` | `1f31ec6145458a3119ef64acfc4433d69fdf18e25f0519efce3d27a25f98bfa0` |
| `combat_audio.gd` | `6426145f231524eb7c8e46d55a02d7527c9b47af5096a9e68cb2db8959382b89` |
| `network_movement.gd` | `81e246c550db17323ac7110378d472100e243a14d35d4ba5886f7c3d5e9662c0` |
| `world_snapshot.gd` | `dd001846515d9734ef55883e7ef934a4c0d83b442e55ca8366139bb6511b7fb7` |
| `guest_replication_world.gd` | `3c237aac85f143a4a6e971195721e56c288aadafe42176dc0415342103f4ddaa` |
| `tests/matriarch_live.gd` | `7c59c9eb8e8b7a9fa724b2e3cbadd630fe5703a1520b71a9ac796b8981d946ff` |
| `tests/matriarch_coop.gd` | `54c01404a961294d575bd74ef81246ab21de95b46fb520729d943c4b7acb6281` |
| `tests/network_presentation.gd` | `709d9db980f5e1824b05ce1d68ef977316e6ed30c4103d1ac31e3c97bf895657` |
| `tests/support/matriarch_render.gd` | `d93482827fb9e702807512b2c9dd19bb656fa22b327c903f79f27a9c76ae0131` |

## Next action

Use the authorized solo Developer Garden → Testing Arena → Enemies → Boss → The Hollow Matriarch, with ordinary attacks and movement enabled. Ordinary Wilds boss selection also uses the same fight. Review the pursuit/close-in opening, actual rake punish, timed snapping strip, movement through its gap, visible bed hatches and final wake-up. Subsequent Drowned and Orchard/Bloom arena work is separate; integration requires explicit approval.
