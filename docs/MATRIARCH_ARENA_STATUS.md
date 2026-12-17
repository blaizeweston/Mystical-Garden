# The Hollow Matriarch — corrupted nursery environment

## Living nursery review

December 17, 2026 · `feature/matriarch-nursery-art` follows the approved living roots on local main. The earlier arena report below records the original prototype.

- [Arena presentation](../matriarch_arena_visuals.gd) lays the new [Blender cradles and growth](../assets/source/ART_CREDITS.md#the-hollow-matriarch-and-nursery-brood) over the existing bed and hatch points. Two, four and finally all eight beds open from the existing phase. The glow indicates a bed is awake. Each committed spawn still has its own warning, and an awake bed may remain empty when the brood cap is full.
- The middle and gate axes stay open. Rootwood follows the warning paths and dips through scuffed soil at the rib banks. The [floor](../assets/shaders/matriarch_nursery_floor.gdshader) uses the same hatch offset and active mask. The [plant material](../assets/shaders/matriarch_nursery_growth.gdshader) varies by plant position. Local sway and light do not feed gameplay.
- Open `Incoming_Models/Enemies/The Hollow Matriarch/Nursery review/Nursery.html` in the local asset review collection. Drag across each of ten matched views or switch between full frames. `Review/Nursery - final.mp4` shows a hatch, a volley and the final awakening in separate controlled shots at 1100 × 720. `Postfix/` covers entry through victory on the final source. The renderer uses fresh disposable storage. The earlier stride photos can already have two living saplings, so the capture fixture starts a fresh encounter for the hatch sequence. It never overrides the brood limit.
- In this review checkout, check `.godot/validation/executions/mr17-beds-<fixture>/<fixture>/verdict.json` for the passing `matriarch_model`, `matriarch_live`, `matriarch_suspend`, `matriarch_coop`, `matriarch_party` and `dev02_lifecycle` fixtures. The four-player run includes rejoin and refusal of an extra client. Initially `mr17-nursery-*` passed the model but failed four checks of the displayed bed state. In headless Godot an unset dormant shader parameter read back as null. Explicit initialization preserves the same rendered value and the same assertions. Plan previews cover selection only. No full suite, package or hardware performance campaign.

## December 4 prototype

2026-12-04 · `feature/matriarch-arena` from the verified integrated main checkpoint `6d66e6bf708b44fd74e54fbdc4d419a96a8d59b9`. The owner separately authorized this nursery pass through the [boss arena brief](<C:/Users/sutte/Documents/Codex/2026-12-01/we-are-continuing-the-artistic-and/Mystical_Garden_Boss_Arena_Pass_Brief.md>) and the Matriarch section of the [prototype handoff](<C:/Users/sutte/Documents/Codex/2026-12-01/we-are-continuing-the-artistic-and/Mystical_Garden_Matriarch_and_Drowned_Implementation_Handoff.md>). The commit containing this record is the isolated visual checkpoint, not integration or a release.

Subsequent owner approval: [local main integration and smoke verification](CONTINUITY_EVIDENCE.md#matriarch-arena-local-integration--december-4-2026). The remainder of this record describes the verified isolated checkpoint, not the post-integration main state.

## Environment and authority

- The actual 17.5 m circular floor and arrival/exit ±15.7 m remain unchanged. The exact eight bed anchors (radius 12.1 m with the existing 22.5° offset), sixteen hatch positions (±.73 m along the bed tangent), cardinal strip rectangles, and all their gaps and end approaches remain authoritative in `matriarch_moves.gd`, `wilds_boss_layout.gd` and `battlefield.gd`.
- `matriarch_nursery_floor.gdshader` uses planar metre UVs on the existing playable outline. It gives the visible nursery irregular turned-earth bed pockets with broken furrows, a broad trampled earth center, radial aisles between the beds and softer walked end/inner/outer routes. The dormant row bases have subdued scuffed seams. The middle gaps and paths around the ends are free of decorative blockers; if a second adjacent strip rises across an approach, the visible raised row still shows that genuine interruption. The shader does not change height, collision, passability, sight or any timing.
- `matriarch_arena_visuals.gd` replaces the isolated little soil pots and angular root sticks with a continuous curved rootwood network and uneven bed rims. There are eight visual bed groups at their actual anchors, each with two small marked emergence sockets, sixteen low seams along the exact split row centers, and seeded low stunted growth on bed flanks. The low flora reuse the existing curved petal and limb resources; 32 instanced fern/fungus scenery models use local material copies of the approved Wilds assets. The existing revised soil/litter and Orchard bark textures supply grain. All decorative scene nodes are nonphysical. Neither the boss rig nor the living sapling models were replaced; no new external assets or licenses.
- The floor's `awake_mask` is a read-only projection of `Rules.active_beds(phase)`: 2/4/8 active beds, no additional simulation or save/network data. Awake soil has a restrained mauve tint and its two small bud tips become rose-pale; the existing actual `matriarch_hatch` hint still alone shows the admitted emergence and warning circles. The final scream sends existing non-damaging light along the curved channels and toward the newly enabled sockets. A newly awake bed does **not** mean an additional life if the host's frozen party cap has no room. The original 2/4/6/8 brood limit, targetable brood and real per-life contacts are retained.
- The existing stage update reuses the same floor, roots and batches through raised/sinking rows and the 3–5 phases. A local map-key check prevents reuse of a previous nursery's seed/dressing. Raised-row meshes are located only by the accepted row mask, not by floor tint or animation. The existing warning, hinge/rise and sink presentation is preserved, including the brief nonblocking sink after collision retires. The historical phase-0–2 Nest does not use this environment. No gameplay mechanic, reward mapping, saved format, transport width, ordinary enemy executor or neural training changes.

## Normal gameplay camera review

Final actual-render evidence: `MatriarchArenaReview03/`, 35 PNGs plus `render.log`, Godot 4.7.2 GL Compatibility on RTX 5080 at 1100×720. Ordinary title, Heart awakening and Wilds gate, followed by seeded normal rare-boss admission. The fixture uses controlled progression and a stepped clock; movement, hazard releases and contacts are actual owners. All storage was disposable. First entry is captured before any combat advancement, then the actor walks normally to the common approach. The comparable warning/raised/after-awakening views deliberately position the same observer in that approach for inspection, not relocate gameplay players in production.

| Evidence frames | Review |
|---|---|
| `00-real-nursery-entry.png`, `00b-nursery-approach-before-cast.png` | Two near beds, clear worn path into the nursery; in these frames one nearby bed is initially awake. The actual entrance and ordinary sight range are retained. |
| `04a-same-approach-warning.png`, `05b-same-approach-raised.png`, `06-live-gap-walk.png`, `06b-walk-around-live-row-end.png` | Same approach before and after snap; visible center gap and end route. Real movement crosses both while the accepted row remains raised. |
| `01-rake-anticipation.png`, `02-rake-contact.png`, `03-melee-recovery.png` | Actual pursuit, broad rake and one confirmed melee recovery strike on the open floor. |
| `07-brood-rising.png`, `08-hatched-saplings.png`, `scream-00.png`–`scream-04.png` | Actual hatch windows, spawned brood and final scream; active cues are separate from the dormant environment. |
| `09b-same-approach-after-awakening.png`, `10-two-raised-strips.png`, `11-confirmed-victory.png` | Both nearby beds awake after the accepted final phase, actual two-strip state and final victory. |

The first art pass (`MatriarchArenaReview01`) completed but its furrows, dark seams and awake state were too flat or uniform. The second (`MatriarchArenaReview02`) exposed a GDScript error attempting to convert an unset shader parameter to `int`, despite the fixture printing a completion marker; it is **not** accepted evidence. The correction explicitly initializes the shader uniform and stores its last applied mask on the existing root. The final third run completed the actual sequence with no script/engine errors. Keep the earlier captures/logs. Final `render.log` SHA-256 `52c2043357a73e8ed07d867518cd8bc7e81b1b54a0c731c25c2f789b1c2bf540`.

These staged, normal-camera frames are evidence for entry identity, legal routes, state and combat readability. They are not a manual human difficulty assessment, lower-end/uncapped or four-player graphical benchmark. The added decoration is bounded, batched and persistent across phase changes, but no headroom claims are made. Existing performance, renderer and separate-PC limitations remain open.

## Focused verification and input identity

Use the isolated worktree `.godot/validation/runs/matriarch-arena-03/<fixture>/verdict.json` and its actual peer logs, run IDs `matriarch-arena-03-<fixture>`. Failed attempts are retained: `matriarch-arena-01-matriarch_model` failed compilation because the new fixture's end-route local needed an explicit vector type; `matriarch-arena-02-model` failed the new scenery-height check because `Vector3` stores .34 m as single precision. The latter assertion now checks the same bound with `is_equal_approx`, not a changed geometry limit. `matriarch-arena-01-matriarch_live` had already passed actual combat, new aligned nursery and phase/resource assertions. The final campaign repeats the affected checks after both fixture-only corrections.

All **17/17** final source suites and every independent peer passed strict verdicts with zero exit codes and no unexpected engine errors.

| Coverage | Passing fixtures |
|---|---|
| Real entry, all eight bed and sixteen hatch anchors; all eleven legal masks, seams/height, gap/end routes, ordinary melee pursuit/rake, exact snap and phase updates, solo cap and defeat | `matriarch_model`, `matriarch_live` |
| Durable guarded rollback/retry, actual Save & Quit/process resume, exact raised/pending row presentation and one contact after resume | `matriarch_suspend` |
| Ordinary host/guest and host plus three guests; actual beds, matching snap collision and visible rows, brood cap, final phase, parked rejoin and reward, overflow refusal | `matriarch_coop`, `matriarch_party` |
| Authorized ordinary nursery practice, same awakened phase/bed presentation after Clear Effects with no surviving active rows and no permanent rewards | `dev02_lifecycle` |
| Historical and neighboring boss compatibility, terrain and shared snapshot/presentation/readability | `boss_lairs`, `boss_roster`, `world_snapshot_codec`, `world_presentation`, `combat_readability`, `network_presentation`, `modern_terrain_cutover`, `bloom_live`, `orchard_live`, `drowned_live`, `content_validation` |

The new Godot resource import was performed under `.godot/vd/` with disposable application data. All 714 rewritten tracked `.import` files had identical Git-normalized content and were restored to index line endings; no unrelated import setting changed. The ignored native library was copied byte-for-byte from the verified integrated main build, SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. No native or collaborator training source changed.

The official previews of the declared nursery art and affected fixture inputs are unblocked, with no unmatched scopes. Registry: 396. Focused selects 107, Connected 193; these are impact previews, not claims that all selected suites or Full were run. The generated mechanics coverage map includes the new shader and UID. Three focused planner self-tests pass: named method scope/signatures, unmatched-scope blocking, overlapping legacy fragment checks.

| Evidence | SHA-256 |
|---|---|
| `.godot/validation/matriarch-arena-focused-plan.json` | `fd96079320fae9bea09aaa9248da84edc0e90eceaaaa443bfc70ea4493db862f` |
| `.godot/validation/matriarch-arena-connected-plan.json` | `6eb867b0a7dd29db3d3be3b8f84d5b2e296912b346ea5de4cf45c18688fa9cf6` |
| runtime fingerprint (`tools/runtime_fingerprint.ps1`) | `1eeb104654700f95cbb3fb3d764b1fe857532fb460dadb7f3f8a3ba3bdb96430` |
| `matriarch_arena_visuals.gd` | `7c69af7b542d14fea5f43c36b695cc26e89f99ae89897d073d4c9b7faaae2f9a` |
| `assets/shaders/matriarch_nursery_floor.gdshader` | `1bddd192b383e9c7a7fa80407c38a452c0e0b145a50b97efc90e68edc8bb80c4` |
| `tests/matriarch_model.gd` | `513ca41c254182871332d4ae6f7de696bad0a55f48650b85cd3efb52ccb19ef7` |
| `tests/matriarch_live.gd` | `9fc22c2cbaf8865c2a4c490bee24faf8614d992f28b4e2c0d7b0d3ce3f7ba253` |
| `tests/matriarch_coop.gd` | `5443bc4a804f60d088e985c1f1c76f69364629e979605500a215e9663c95fe03` |
| `tests/support/matriarch_case.gd` | `e4c578315cca08b3bab614605832f827bfce8ecf392dd6af5f1a9c2cc7510aa7` |
| `tests/support/matriarch_practice_case.gd` | `863702b7506a5b2e7c12901e017fc221fe9eac65f10e350a36497cfa10bea737` |
| `tests/support/matriarch_suspend_process.gd` | `5c6d78432004843a099a493abeda882037d6f841c03550196e019c0b203a952c` |
| `tests/support/matriarch_render.gd` | `b946198e5492a44a11d7d70801f100aa78838ea74a4e93e161908a7e2f21fa02` |
| `tools/test_map.json` | `f0df05b41b6c7d5ff855c6d4bae9141937e9bbadf7b70a052c47ef2c0f51bab1` |

## Later boss presentation direction (design context only)

The shared boss HUD is a separate owner-reviewed iteration: top-center boss name and authoritative current/max HP alongside the floor tracker, revealed for the party when any participant first sees a body at ordinary sight (any surfaced Drowned lobe qualifies). Retain visibility through retreat, submergence, rejoin and same-fight resume; dismiss on confirmed defeat or encounter exit. Use shared encounter HP for the Drowned; distinguish wood/amber sap, violet petals, jade membrane and pale hooked ribs with a clear readable fill boundary. Review guest-first sight, high/low HP and attack readability. The later first-sighting awakening cutscenes should use actual in-engine movement (Orchard uproots, Bloom opens, Matriarch unfolds and strides, Drowned surfaces), with explicit camera/control timing review and the HUD reveal at handoff. No HUD, first-sighting or cutscene changes are included in this arena pass.
