# The Nameless Bloom — planted arena pass

2026-12-04 · `feature/nameless-bloom-arena` from verified, owner-approved Orchard checkpoint `e3817de9d8c16e1ba419861898c15d5f40707393`. The commit containing this record is the verified visual checkpoint. Local main remains clean at `b0669fc9a1cf6f83b0de9138fb1a4bc91621e390`. No integration, release, save migration, enemy training or Matriarch arena work is authorized by this pass.

Subsequent owner approval: [local main integration and smoke evidence](CONTINUITY_EVIDENCE.md#boss-arena-local-integration--december-4-2026). The remainder of this record describes the verified isolated checkpoint, not the post-integration main state.

## Playable garden and ownership

- The ordinary gate still lands at `(0, 0, -10.70)` on the same 48-sided 12.4 m arena. From the entrance the two near guardian beds frame a clear walking path. The central flower appears as the player walks inward into current sight; the original 6.8 m sight and landing remain intact. All six radius-8 m anchors and the boss's 2.15 m body radius remain unchanged. There are no decorative collision bodies, new blockers, artificial sight reveals or changed routing.
- `bloom_arena_visuals.gd` places one textured floor over the exact authored playable outline, irregular dark beds and a sparse, pale fallen-petal pattern. A local seed variation supplies 228 low flowers in irregular clusters, 1,140 petals, their leaves, stems and centers in five instanced mesh batches. The original curved petal mesh, bark texture and existing revised soil/litter textures are project-authored/reused; no external asset. Twelve tapered, curved root channels and branching bed rims share one mesh, with no per-frame environmental reallocation and no permanent warning outlines. The central and guardian model silhouettes are unchanged. The shades and density are provisional for artistic review; this is not the final boss-model asset pass.
- `Stage.draw_state` reads existing support-health slots and the modern phase: only the corresponding bed socket darkens on actual guardian death; the live tint returns on actual regrowth, with a distinct enhanced tint on final restoration. No new stats or damage owner. Branch traces illuminate for the actual selected guardian's lane warning; the actual final restore hint lights the same connected geometry. All traces use the established current-sight clip. Restoring or regrowing a guardian never implies damage from a decorative root.
- `Stage.redraw_terrain` retains the same floor and garden resources across the phase-3–5 transitions with the same map identity. Historical phases 0–2 still use their previous unmarked lair, and other bosses retain their own dynamic terrain paths. No changes to combat rules, contact geometry or deadlines, rewards, saved phase/roster compatibility, network schema, collection IDs, or native/neural code. The [original playable prototype record](NAMELESS_BLOOM_IMPLEMENTATION_STATUS.md) remains the mechanics reference.

## Actual camera evidence

Godot 4.7.2 Compatibility, RTX 5080, 1100 × 720; ordinary title, Heart and gate, then the real seeded rare-boss admission with fixture-controlled progression and combat clock. Fresh disposable profile only. Final `BloomArenaReview03/` beneath the Codex worktree parent contains 32 PNG frames and `render.log` (SHA-256 `0c9fae9637cc4985b1268a22dd0c4870547063261a9882346fc4a3844f776074`). This is rendered actual combat, not a standalone effects preview. Earlier `BloomArenaReview01/` (too bright and angular) and `BloomArenaReview02/` (too dark) remain available as comparative iterations.

| Frames | Verified action |
|---|---|
| `01-garden-entry-before-combat.png`, `02-approach-between-guardian-beds.png` | Arrival first, before advancing combat; actual player input moves into sight of the central Bloom between the guardian beds. |
| `07-outer-ring-warning.png`, `07b-crossed-from-outer-bed.png`, `08-melee-recovery.png` | From 10.65 m outside the spent third band, walk into that band before the fourth strikes; take no damage, walk inward to 4 m and land a real spear contact. |
| `cone-00.png`–`cone-06.png`, `09-meeting-impact.png`, `10-two-opposite-cones.png`, `10b-lateral-escape.png`, `10c-return-to-melee.png` | Actual countdown fronts meet; actual lateral walk from the paired threat succeeds without contact and returns to melee. |
| `11-cut-guardian-opens-lane.png`, `12-bud-regrowing.png`, `13-guardian-restored.png` | A real guardian defeat removes its warning, leaves the socket empty, and its own bud subsequently regrows at the fixed anchor. |
| `14-final-network-pulse.png`, `15-common-bud-opening.png`, `16-enhanced-guardian-return.png`, `17-final-three-lanes.png` | Actual final pulse and fresh guardian lives; fixed camera region for restoration comparison, enhanced lanes governed by the existing phase. |
| `22-confirmed-boss-defeat.png` | Final accepted melee defeat; no residual combat hazards. |

The normal-camera sequence evaluates visibility, route clarity and active events. It is not an uncapped, lower-end, four-player rendered performance benchmark; historical cold rendering, multiplayer frame stalls and separate-PC validation remain open. Human balance and final botanical art remain for review. No package or release was made.

## Source and verification

All checks used `tools/validation_execution.py` with disposable roots and strict result validation. Evidence root: isolated worktree `.godot/validation/runs/bloom-arena-01/`, one directory per fixture with `verdict.json` and peer logs. Exact run IDs `bloom-arena-01-<fixture>`, except `bloom-arena-01-live` for `bloom_live`. All 17 executed source suites passed; no failed fixture iterations. The initial shell invocation selected the unused Windows Store Python alias and launched no fixture; the supported project Python runtime then ran verification. Godot import regenerated 714 tracked import files with only line-ending differences (all canonical hashes matched; restored in the disposable checkout). No import policy changes are included.

| Coverage | Passing focused fixtures |
|---|---|
| Ordinary, actual melee, route and bed state | `bloom_live`, `bloom_model` (all six aligned beds, deterministic low decoration, six loop/radial paths, full rings, cone escape and melee return, single-bed opening/regrowth and final enhanced sockets; same scene resources across phase) |
| Ordinary independent process co-op | `bloom_coop` (host/guest), `bloom_party` (host, 3 guests, overflow refusal). Same active warning, exact aligned planted beds, zero-HP socket, enhanced restored beds, parked guest identity/build/pouch and original private rewards after rejoin. |
| Guarded storage and authorized practice | `bloom_suspend` (actual staged write failure, rollback/retry, guarded Save & Quit and repeated independent-process resume), `dev02_lifecycle` (same garden and restored empty socket after Clear Effects; no progression/reward leakage) |
| Terrain, old and neighboring bosses, common presentation | `boss_lairs`, `boss_roster`, `modern_terrain_cutover`, `orchard_live`, `matriarch_live`, `drowned_live`, `world_snapshot_codec`, `world_presentation`, `combat_readability`, `network_presentation`, `content_validation` |

Planner: regenerated `MECHANICS_TEST_MAP.md` by the supported generator, no unmatched scopes, 396 registered suites. The compound preview (including the shared Stage methods and the map owner scope) is unblocked and conservatively selects 269 Focused / 396 Connected. This is a plan, not authorization or certification of a Full run. Targeted source checks above were selected for the actual visual-only ownership change. Three focused planner self-tests passed (named method scopes/signatures, unmatched-scope blocking, overlap of legacy fragments and method declarations).

| Evidence | SHA-256 |
|---|---|
| Focused `.godot/validation/bloom-arena-focused-plan.json` | `d8c112107e70274ce337f004751088cf41043dbf2214afe21c0e0d8e4856adfe` |
| Connected `.godot/validation/bloom-arena-connected-plan.json` | `b2809a13ed3e7bd872e7d256f79f7fefa1a2fd4567d514f6538ca652742ba6a2` |
| runtime fingerprint (`tools/runtime_fingerprint.ps1`) | `04605dc038c7a648e8ce6b34b46a55d98d413159b2ab23f833eaf3d614a32583` |
| `bloom_arena_visuals.gd` | `30b67f7b9f37f091fd452142db9e2915b5bf4af3d9d094aed9208ae30b9d9505` |
| `assets/shaders/bloom_garden_floor.gdshader` | `29d7cd9c603eee010fc90337bdfaf2ad0d4310c3d7b5b28741142d61c58d2db4` |
| `stage.gd` | `c906b3444d65ed7c48807f54b0eedce08c932866909b9ff255c1ff18b842344c` |
| `tests/bloom_live.gd` | `119919442dd3ec849e941d159550bef5c9152b2ecaac711eebc8db794b1c9c12` |
| `tests/bloom_coop.gd` | `fc6a7e838e53aa8e6004d678f445a8b4b9680f8fa4b8d737ae9f9ea4748ff619` |
| `tests/support/bloom_case.gd` | `ff2828b468da6eb92a9bfe2b5b7df9643ed88851a56947ab4ccfcbdf489d77da` |
| `tests/support/bloom_practice_case.gd` | `0c4e54dc4ff7bd3d5af0392fbacaf96364f773c1857ab395064b0f55a3ca95d2` |
| `tests/support/bloom_render.gd` | `c0c8ba13fa058a208fa6880a98b67a9d3b130d68eb706c44259e216c392bcda9` |
| `tools/test_map.json` | `1769040c6001e381e2ea75479a2ac587661a4b084ca9e9971e4e6a9e75efdad9` |

Ready for owner visual review. The subsequent Matriarch arena pass is a separate objective; no automatic progression or integration.
