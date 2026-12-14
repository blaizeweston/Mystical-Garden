# Brambleknot — Open Weave model and motion study

2026-12-06 · original isolated candidate `feature/brambleknot-presentation` from verified clean local main `c8dd87ac03f669f3ccaa4c52ba41ee7ce505cf06`. The owner approved the supplied Open Weave forms and requested mesh/animation preparation. The owner subsequently approved the corrected midair net motion and both enemy integrations; see the [joint local integration evidence](CONTINUITY_EVIDENCE.md#wickerthorn-and-brambleknot-local-integration--december-6-2026). The original feature evidence below is historical and does not include Wickerthorn.

## Catch and Cast · December 14

The approved Motion Study 04 supersedes the original brake and air-spread visuals below. The small and elite Brambleknots still use the same ordinary roll. The longer hold and airborne net remain exclusive to **Developer Garden → Testing Arena → F4 → Enemy Presentation → Brambleknot**. No new gameplay attack, collider, status, network field or save data.

### Production assets

From the owner’s review collection, open `Incoming_Models/Enemies/Brambleknot/Motion Study 04/Brambleknot - Catch and Cast.blend` (SHA-256 `052cbe76cd358ac07e5d2223f7b25a231f68b4a99c60978b1dd45fa41df0a91e`). Use Blender 5.2.3 in background mode with that source open and [the cane baker](../tools/bake_brambleknot_canes.py), passing `assets/enemies/brambleknot_presentation/canes.glb` after `--`. Reimport with Godot 4.7.2. Keep the generated grain PNG and both import sidecars alongside the GLB.

- The original 7,999-triangle, four-morph body and support samples remain shared and unchanged. The 12-vine outer layer drops from 24,648 to 5,784 triangles and from 252 to 132 joints. Combined geometry is 13,783 triangles in two surfaces per full-detail actor. The in-place cane GLB is 2,024,296 bytes.
- The baker samples alternate joints and remaps the weights of the omitted joints. Each cane retains its twisted outer strand, thorns and leaves. It removes the study’s planar travel and scale, retaining the local rock and compression. The original model is never replaced by a flat mesh.
- The 30 fps clip has three ranges, 0–86 (small brake), 96–199 (long hold) and 207–315 (net). The [presentation owner](../brambleknot_presentation.gd) samples only the first range in combat. Folded canes turn with the knot between actions. Travel, heading and remaining brake time come from the existing captured cue. The six tips plant relative to the floor, with recoil on the knot. The [exhibit](../developer_arena/brambleknot_exhibit.gd) alone supplies the preview trajectories. The net peels apart over the flight, then its tips fold back to rest.
- [Motion checks](../tests/brambleknot_presentation.gd) inspect the shared body and independent skeletons, headings and shortened rolls, staggered plant, actual vine reach and individual return positions. The live, co-op and suspension fixtures remain separate.

The review folder holds `Brambleknot-GameMotion.mp4` (two angles of the three Godot studies) and `Brambleknot-GameArena.mp4` (scripted player positioning in a real practice encounter). [Continuity](CONTINUITY.md) records verification status.

## Original asset preparation and editable source

Both original downloads remain unchanged in `MysticalGarden_AssetReview/Incoming_Models/Enemies/Brambleknot/`. The rolled source SHA-256 is `a6a54127ce122fd3cd399e1867c1c90c8c917e55ce3dd3659858a632527aa060`; spread source `25b6774423d75d3d5c372653ebbe77b977b31e50f2fd087c8f23cf4441936feb`. In Blender 5.2.3 the former measured 44,659 vertices / 48,558 triangles, the latter 8,985 vertices / 7,902 triangles, each with one material and three 2048² textures. Their topology is independent.

[The reproducible preparation script](../tools/author_brambleknot_motion.py) reduces the rolled source using UV-preserving collapse decimation to **7,999 triangles** (83.5% fewer) and uses it for both sizes. At import Godot reports 10,531 runtime vertices, one surface, one textured mesh, four morphs. The owner's earlier 12-view 97% silhouette-overlap estimate belongs to their separate ~8k sample; no new pixel-overlap measurement is claimed. The original bark, normal and ORM textures are retained. The derived neutral GLB (11,521,140 bytes, SHA-256 `153b923f0649a196b042c49263a05c0d9ccdd3a893ddddc0d3fa0391ddb4a107`) and 93 extremal support vertices (SHA-256 `4ee681d93259c5be8db4350e93e7c7dee85fa54d8cdeabfeaab2c983046c6aca`) are under `assets/enemies/brambleknot_presentation/`.

The editable `Brambleknot Motion Study.blend` is alongside the original intake files, containing both hidden original reference bodies, the optimized body, paired morphs, packed textures, and marker-labeled roll and mat review timelines. The runtime GLB retains the neutral geometry and all four compatible morphs rather than shipping the animated whole-object translation. The separate flat download is only an artistic/dimension guide, never swapped into the animated mesh.

| Compatible morph | Motion intent |
|---|---|
| Tighten | Whole knot compacts before the committed roll. |
| Brake | Outer hooks splay and the mass catches; held during the actual brake. |
| Unwind | Opposing cane courses untwist as the same vertices widen into a shallow woven mat. |
| Bow | Spread body arches before a single connected spring. |

The neutral model is approximately 0.885 × 0.977 × 0.863 m (X, Y up, Z). The spread is 2.120 × 0.227 × 1.257 m, matching the guide's width/depth/thickness ratios. Texture coordinates and vertex identity remain unchanged across morphs. Planted support is reconstructed using sampled extrema of the actual shaped mesh and quaternion, with fixture checks against the imported triangles and bounds. Both sizes share the mesh and textures; each instance owns the morph values and hit-tint material.

## Authoritative live roll

`brambleknot_presentation.gd` reads visible planar motion and effective radius (0.48 m × existing actor scale), and samples the imported surface rather than an independent time-loop. Ordinary walking and committed travel rotate the entire woven surface, including its textures and thorns. A captured roll's wind-up clock samples Tighten. The `bramble_pose` detail projects existing `framework_motion` origin, actual accepted point, heading and remaining brake ticks. Stage uses the rendered position clamped within that accepted segment; the same state reconstructs the turn during resumed or guest display. Braking splays and then retracts over the actual stationary recovery. No roll/launch geometry is generated by the presentation. The cue is omitted from danger geometry and rejected across stale floor details. The network handshake advertises this presentation capability; no new RPC or packet format is introduced.

Ordinary scouts retain the original .73 root scaling, growth remains the original 7%/tier, and elites retain existing depth/guardian scaling. Both use the exact same imported body. Existing `rootbound` ID, native/shared brain, captured roll endpoint and 0.83 m warning/contact radius, per-life receipts, admission, damage, recovery durations, avoidance, rewards and continuation state remain unchanged. Legacy unmarked encounters are not silently converted.

## Developer Testing Arena

In the ordinary isolated Developer Garden, enter Testing Arena and spawn Brambleknot or Elite Brambleknot in Enemies. Enable movement and attacks. Sidestep the actual capsule and watch it overshoot and brace. The larger form uses the normal encounter scale and actual recovery; no balance edit was made.

For the independent larger-form motion, open Workbench (F4) → **Enemy Presentation → Brambleknot**. Choose Early roll / hook brake, Large knot / longer brake study, or Large net · compact leap, airborne spread, land and recoil. The latter samples the same compatible model at the larger preview scale, launches as a compressed knot, opens and bows in the air, becomes fully spread before touchdown, lands flat, and coils back. Use normal or close camera, Play, repeat, step and rewind. No damage, statuses, reward, statistics, synthetic combat actor or save mutation. The baked material has no independently supported VFX style layer; Nightbloom's style discovery and comparison are unchanged.

**Gameplay boundary:** the current ability table defines `rootbound_sweep` (committed roll), plus later Bark Guard and Bark Sweep. It does not implement the proposed spread launch or extra post-miss recovery for a later large variant. Those two mechanical decisions remain open. The mat and longer brake are expressly visual-only studies, not substitutions for the existing live later actions, and no collaborator definitions were changed.

## Rendered comparison

Matched 1100×720 Compatibility renderer, RTX 5080, VSync disabled during measurement; each of six real practice Brambleknots uses ordinary scripted attacks, 60 discarded warm-up frames and 240 measured frames, same 737 active roll/brake actor-frames in each paired run. Actual FPS cap explicitly selected.

| Measurement | Original stand-in | 7,999-triangle candidate |
|---|---:|---:|
| 120 cap p50 / p95 / p99 / max ms | 8.336 / 8.911 / 9.185 / 10.467 | 8.328 / 8.984 / 9.261 / 9.910 |
| Uncapped p50 / p95 / p99 / max ms | 5.634 / 6.441 / 6.900 / 8.774 | 5.251 / 6.144 / 6.542 / 7.961 |
| Peak full-frame draw calls | 1,475 | 875 |
| Peak full-frame primitives | 1,164,418 | 1,198,318 |

The one textured surface reduces draw submission despite a modest increase in full-frame triangles. These are matched samples, not a statistical proof of faster hardware performance; they support retaining the approximately 8k mesh for review rather than prematurely reducing to 4k. Graphical first-use, lower-end, cooperative rendering and packaged performance remain unverified. The candidate normal-camera rest, load, turn and hook brake are visually distinct from the prior primitive ball. Small field scale makes fine thorns and subtle opening hard to inspect; the close lab view is provided for human approval.

Raw renders and stepped GIFs: `BrambleknotMotionReview/` in the Codex review workspace, backed up with the strict local evidence. The ordinary generated 3.6 m pass, flat practice pass and later-depth actual Elite pass (depth 3) all end at their exact captured endpoints; sidestepping keeps HP at 100 in each. Captured stationary brake times were 82, 86 and 85 remaining ticks respectively. Those are the existing Director-controlled timings, not a newly tuned longer elite brake. The ordinary sequence has the nearest gate/tree canopy occasionally obscuring the body; the clear practice and larger elite captures complement it. The final repeat also logged 875 peak draws and 1,198,318 peak primitives; its 120/unlimited p95 values were 8.849/6.622 ms, measured alongside other source verification and not used as an exclusive performance comparison. Detailed mat motion samples are separately labeled.

## Verification and evidence

All eleven strict disposable source checks on the final runtime and fixture inputs passed with zero peer errors. Both actual ordinary co-op and scaled-elite co-op used independent processes. No release package or remote latency claim.

| Fixture | Exact run ID | Evidence |
|---|---|---|
| brambleknot_presentation | bramble-verified-brambleknot_presentation | Imported triangle/vertex count, four morphs, ground contact at rotated views, actual target extents, separate material/weight state, reversible full-body mat. |
| brambleknot_live | bramble-verified-brambleknot_live | Ordinary generated capture, fixed warning, evasion, real contact, once-per-life receipts, actual rolled distance/radius, stationary visible brake, blocked lane/reward. |
| brambleknot_live_coop | bramble-verified-brambleknot_live_coop | Exact replicated endpoint, distinct actual host/guest contacts, live angle/recovery on guest. |
| brambleknot_suspend | bramble-verified-brambleknot_suspend | Guarded rollback, independent process restart mid-travel and in stationary brake, actual reconstructed presentation and unchanged time/receipts. |
| botanical_elites_coop | bramble-verified-botanical_elites_coop | Actual later-depth enemy on host/guest with imported scaled form and existing health/commitment. |
| dev02_lifecycle | bramble-verified-dev02_lifecycle | Actual temporary practice admission, disabling controls, lab selection and same-frame rewind, no progression/stat outcomes, cleanup. |
| enemy_redesign_models | bramble-verified-enemy_redesign_models | Existing nineteen models; neutral restoration and per-instance pose isolation. |
| network_contract | bramble-verified-network_contract | Existing content compatibility and new roll projection capability. |
| nightbloom_presentation | bramble-verified-nightbloom_presentation | Previous imported Nightbloom and independent preset comparison. |
| mouldmass_live | bramble-verified-mouldmass_live | Existing shared moving front and wake/recovery. |
| world_snapshot_codec | bramble-verified-world_snapshot_codec | Existing snapshot contract. |

Earlier `bramble-study-art-01` passed; first `bramble-final-*` passed art, ordinary and co-op, but the new restart visual assertion called the full world redraw before Save & Quit and consumed the synthetic 1,750 ms leader warning budget. The fixture now samples only the actual Stage owner with current captured snapshot hints, avoiding terrain generation. The original remaining-time assertion and all guarded timing/receipt checks are preserved; the corrected restart and all subsequent checks passed. Blender authoring attempts 1 and 2 failed a vector-property access and the pack operator respectively; full logs retained, final attempt succeeded without writing either downloaded original.

Final candidate changed non-doc paths (36), SHA-256 `a141c5e6e9876b628e61f31b29b091225ad36162636efb87d5fe400e84b538cb` (sorted path/tab/lowercase SHA-256 records joined by LF, no final LF); copied verified native binary baseline SHA-256 `cbf16757a3a447652e290f7f16b57ab407e6ce987136b0a35c98402ae8c22edb`. Archive: primary main checkout's sibling `Evidence/Validation/brambleknot-motion-20261206/` (including failure records, tool plan and source/test/raw render evidence); original disposable run folders are `.godot/validation/executions/` and `.godot/validation/runs/bramble-verified-models/`. Tooling self-tests: 83 passed; generated mechanics map regenerated after mapping the transferred Stage scope and presentation-only hint/guest binding consumers. Final explicit Focused preview was unblocked, 228 selected of 404 registered suites, zero reusable evidence in the isolated worktree; SHA-256 `65e0ca98bec6f360b5ea8756d99e2c159b9fb0e4e1b01b94af889c902d39560c`. That broad shared-resource impact is a selection, not 228 passing suites. The eleven targeted checks above are the actual review evidence; no release campaign is authorized.

## Owner follow-up — airborne opening (December 6)

Parent candidate `536e96e1c3f7ad0ad01c6beca8ad796895cd1d35`. The owner rejected the flat takeoff and constant flat flight. The revised private net study retains the same mesh and four morphs, but gathers on the ground, leaves in a compact knot at 1.28 s, starts opening after the first 14% of the 0.78 s flight, bows and expands across the apex, fully spreads before 92% of flight, and touches down flat at 2.06 s. A slight nose-up/down pitch and the same exact grounded-support calculation make the release and arrival readable. The recoiling body returns to its knot after the landing pause. The 2.7 m study trajectory is not a chosen gameplay mechanic. All actual roll behavior, mesh and support bytes, combat and balance are unchanged. The updated editable `Brambleknot Motion Study Midair.blend` uses the same motion curve sampled at 24 fps; the prior source study and both downloads remain unchanged.

All three narrow follow-up suites passed: `bramble-midair-brambleknot_presentation` (actual imported takeoff, apex, descending width, exact ground touch and deterministic rewind), `bramble-midair-dev02_lifecycle` (authorized lab and no mechanical/statistical outcomes), `bramble-midair-nightbloom_presentation` (prior independent style/animation comparisons). No validation ownership changes. The actual renderer captured 146 frames, 73 per camera at a 20 fps presentation step, without engine errors. The updated GIFs and Blender study are linked in the intake review document. Source delta for this pass, five non-doc paths, SHA-256 `5124cb4bc291aa59dae693cfb8426ebf0664ad97496c59c79c312b47cc71a2a2` using the same record format above. Evidence: `Evidence/Validation/brambleknot-midair-20261206/`. The original six-enemy performance comparison remains the earlier recorded measurement, not a new benchmark. No local main integration yet.
