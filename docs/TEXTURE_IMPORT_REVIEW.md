# Structure and weapon texture import review

2026-12-01 · Historical review baseline `4d4cafc314ebd69dad7828900c2b03bfd44b91d6`. The original 104 pending texture sidecars were distinct from two formatting-only edits and other newline-only status entries. **Approved and integrated** at `17d8096f258108b19eafc2e473781a4fe4f6ccc7`; see the final exact-input acceptance below.

## Inventory and recommendation

The source pixels and UIDs are unchanged. All 104 switch from lossless imported texture data to desktop VRAM-compressed S3TC/RGTC output with mipmaps. The 33 normal maps also carry detected normal-map and roughness-normal import flags; their two encoded tangent components are preserved with small angular differences, and the material normal path reconstructs the third component. The import inventory records every exact sidecar, original source and cached texture SHA-256, dimensions, changed settings and cache bytes.

| Texture class | Count | Recommendation |
|---|---:|---|
| Ordinary structure/weapon color and other material images | 35 | Keep the pending VRAM-compressed imports |
| Packed material maps (occlusion/roughness/metallic) | 33 | Keep compression; reviewed channel errors are small |
| Normal maps | 33 | Keep the detected normal-map imports and VRAM compression |
| Special-purpose assets | 3 | Retain the committed lossless imports |

**Approved by the user on 2026-12-01.** The three lossless exceptions are:

- `assets/weapons/bark_bolt_redesign_ranger_bark_bolt_palette.png.import`: 16×4, only 64 texels. Compression changed every texel on readback, with negligible savings (189 bytes of texture data).
- `assets/weapons/briar_disc_sprite_redesign_ranger_briar_disc_sprite.png.import`: 512×512 flight silhouette. Compression changes fine RGBA edges; 59 texels cross the 50% alpha threshold. Keep exact transparency/edges for the low-cost projectile (1 MiB of texture data saved if compressed).
- `assets/weapons/omen_lantern_redesign_lantern_panel_emission.png.import`: 2048×2048 functional mask. Compression modifies 370,827 texels, mostly small differences; preserve the authored boundaries and exact mask. Lossless retains a smaller on-disk cache (335,166 vs 2,796,268 compressed bytes) even though decoded texture data uses about 13.33 MiB more.

The recommended 101/3 split retains essentially the same GPU-memory benefit as all 104 settings and keeps all three special decoded PNGs byte-identical to the baseline. It was actually rendered and verified in the isolated worktree; not merely estimated.

## Matched source-render comparison

Godot 4.7.2, RTX 5080, GL Compatibility, 1100×720, same authored models, legal Garden layout, normal 16.5 m camera for Garden and weapon lineup, fixed Wilds seed. Existing `structure_heart_art` performs actual Garden awakening, legal structure placement and all gate/Heart checks. Supplemental inspection loads all 104 imported textures and reads back 13 native-size representative samples, and shows prepared Spear, Disc and Omen Lantern on production avatar/weapon helpers. The latter is a visual lineup, not damage/flight or a live expedition. The frozen gameplay fixture's HUD and ambient timing may differ from live play. No headless-only artistic claim. Each configuration passed the full existing structure-art assertions, with zero reported engine errors; selected model captures and raw samples remain in the external evidence store.

| Metric (MiB) | Committed | All 104 pending | Recommended 101 |
|---|---:|---:|---:|
| Actual 104 imported texture payloads including mipmaps | 895.83 | 200.42 | 214.75 |
| Starting Garden texture-memory monitor | 1119.90 | 490.20 | 504.53 |
| Developed Garden texture-memory monitor | 1248.09 | 562.01 | 576.34 |
| Weapon lineup texture-memory monitor | 1251.12 | 565.04 | 579.37 |

Recommended configuration reduces developed Garden reported texture memory by 671.75 MiB / 53.8% relative to the committed configuration. The full pending cache size for these 104 resources is 210,159,472 bytes vs 284,357,858 lossless (about 26% smaller); this is cached resource byte count, not final packaged EXE size. The three exceptions add about 14.33 MiB of decoded texture data relative to compressing every image.

| Scene | Capped p95 baseline → all pending → recommended (ms) | Two uncapped p95 windows, baseline → recommended (ms) |
|---|---|---|
| Starting Garden | 8.372 → 8.368 → 8.357 | 1.132 / 1.108 → 1.080 / 1.066 |
| Developed Garden | 8.505 → 8.388 → 8.374 | 1.258 / 1.288 → 1.398 / 1.303 |
| Weapon lineup | 8.360 → 8.349 → 8.355 | 1.179 / 1.094 → 1.167 / 1.107 |

Each window lasts 2.5 s after a short warm-up. Capped case is 120 FPS with VSync disabled. Uncapped values are process-frame cadence, not synchronized GPU completion or actual game FPS. Similar geometry/draw counts and modest variance do not establish a meaningful FPS improvement. Developed Garden first capped windows still reach ~64 ms (both treatments); the bulk-construction acknowledgement/stall investigation remains open.

### Appearance

Comparison of the actual rendered Garden and gate images shows no clear adverse change at gameplay distance; ambient pulse and water animation phase vary between captures. At native-size texture readback, representative color channel p95 absolute differences are generally 4–11 values out of 255; packed material examples 0–4; representative normal RG angular p95 about 1.01–2.89°. Blue on two-channel compressed normal readback is not the reconstructed normal Z and must not be compared as a color. Fine texture changes are expected from block compression; full per-sample metrics are retained. Review the special palette and alpha sprite magnified rather than treating normal-camera similarity as pixel identity.

## Evidence and next action

Stable root: `Evidence/Validation/garden-flora-20261201/import-review/` (parent of primary main checkout). Includes `import-inventory.json`, `import-comparison.json`, the probe scripts, all three `results.json`/logs, sampled PNGs and paired JPEG comparisons including `comparison-selective-developed.jpg`. Exact sidecar and imported cache hashes show what was tested; all isolated changes were restored after each rendered run. Source-render evidence only: no current packaged export, lower-end GPU, separate-PC or four-player rendered benchmark.

## Approved exact-input acceptance — 2026-12-01

Final asset commit `17d8096f258108b19eafc2e473781a4fe4f6ccc7`, based on the then-current main `b9540d288ab5642cf9aabe5225291008f5994459`. The 101 reviewed VRAM imports retain their exact approved settings. All three special lossless sidecars set `compress/mode=0` and explicitly lock `detect_3d/compress_to=0`, rather than retaining the old automatic 3D conversion flag. Original source pixels and UIDs are unchanged. All original pending sidecars were backed up before integration; the other **239** pending paths remain byte-verified, with only the two unrelated formatting changes representing substantive differences. Main's 208 affected generated cache artifacts match the freshly imported candidate; no real save or release was touched.

Fresh isolated Godot editor import, rendered source test and headless editor reopen each preserved the 104 exact canonical sidecar hashes, with no unexpected content edits. All 104 textures loaded and 101 reported compression; the three final special readback PNGs match the original lossless PNGs byte-for-byte. The RTX 5080 rendered fixture passed all existing structure/Heart/gate assertions, no engine errors. Reported developed texture memory was 576.34 MiB, versus 1248.09 MiB original (53.8% reduction); capped p95 8.368 ms. The roughly 65 ms first developed-Garden stall remains.

Graphical editor reopen using the automatic GL Compatibility import/quit command exited with Windows access violation `-1073741819` before loading the editor; the unchanged pre-policy control reproduced the same exit. This is not evidence of an import-policy regression, but graphical editor startup remains unresolved. Do not claim it was fixed or claim a successful graphical editor import. Actual graphical **game** render and both headless editor imports succeeded.

Exact changed-sidecar official planner previews: 104 Focused / 163 Connected selected, neither blocked. Run group `texture-policy-20261201-114602`, runtime raw input SHA-256 `cd8546bfa3121d6170942cd26404434f82459a393ee5c45515de778360f9eb94`; recorded Git base plus actual 104 approved sidecar hashes, later committed identically. Strict focused source results:

| Suite | Run ID | Peer exits |
|---|---|---|
| structure_heart_art | `575a7088198b41e893982f8d34bffbe2` | 0 |
| weapon_presentation | `82a9b6d6a30549a28eceed59c2aa750f` | 0 |
| reviewed_weapon_attacks | `6c344c6e6b99487a9cf3274cb2068f85` | 0 |
| briar_disc_attacks | `fc38051575254ef9990adf2d37e9b1b3` | 0 |
| omen_lantern_attacks | `b31eccb3dd1e45518c8de167e31b0805` | 0 |
| garden_living_infrastructure | `305c00829b04441fbd07c4677283ed82` | 0 |
| wild_flora_coop | `edff9580cb6f420b99ea47bbd890fdd9` | 0,0 |
| four_players_coop | `963fd1e561d248a79b56ea99ab4d7d35` | 0,0,0,0,0 |

All 8 passed, including fifth-client refusal. Raw evidence and original pending-sidecar backup: `Evidence/Validation/texture-policy-20261201/` (primary checkout's parent); `approved-inputs.json`, `source-checks.json`, `main-asset-commit.json`, `main-cache-verification.json`, fresh/reopen logs, `final-render/results.json`, capture images and per-peer fixture output. Scope is source and rendered verification, not a Full-suite or packaged-release verdict. Next current-build package acceptance remains separately authorized; no historic CB-08 reimplementation or release is implied.

## Terrain scenery texture acceptance — 2026-12-05

Owner approved testing and committing the 60 pending terrain texture sidecars on main `f7a90e7bcda5fd9bc749eef2e6953f93ea8d1bb5`; exact verified settings committed at `e6f9905e5452bd8703aedb7e050f4cda5261d83d`. These are the three generated 512 × 512 textures for each of the twenty integrated scenery GLBs (20 pigment, 20 packed material, 20 normal). Compression is desktop S3TC/RGTC with mipmaps, `detect_3d/compress_to=0`; normal maps retain detected normal/roughness processing. The original PNG pixels, GLBs, UIDs and source paths are unchanged. The unrelated byte-identical Matriarch audio entry was normalized/cleared and not committed.

### Actual rendered comparison

Godot 4.7.2, RTX 5080, GL Compatibility, 1100 × 720, normal 16.5 m camera. Matched runs used the isolated botanical-elites checkpoint `b3d56b44a6d8745f4362484c56689fbec50204ee` (main differed only in documentation); the exact main pending sidecars and actual cached resources were temporarily copied into that checkout, then restored. Each run loaded all 60 imported textures, checked the active pigment/packed/normal bindings for all 20 production scenery materials, and captured 16 frames: two Garden, entry/clearing/gate for each of three fixed Wilds seeds, and five controlled model lineups. Every draw count and all three layout digests matched. Both renders passed without engine errors. Inspection showed no obvious degradation of botanical silhouettes, bark, rock relief, foliage detail or crossings at gameplay distance; water/Heart ambient motion varies by frame. These are not identical pixels or a live combat/performance benchmark.

| Metric | Lossless | Exact cached compressed candidate |
|---|---:|---:|
| 60 texture mip payloads | 96.00 MiB | 21.33 MiB (-77.8%) |
| Cached texture files | 46.03 MiB | 21.34 MiB |
| Godot render texture memory monitor | 515.70 MiB | 441.03 MiB (-74.67 MiB) |

Per-texture native-size readback p95 RGB absolute differences are 6–11/255 for pigment, 1–3/255 for packed channels, and reconstructed normal angle p95 2.78–5.67°. A fresh clean-cache headless editor import also passed (60/60 settings retained, all 60 caches created, zero errors); its actual graphical load/render again passed all 60 textures, 20 active materials, 16 frames with matching layouts. Fresh compressor output is not byte-identical to the original cached compressed images: fresh p95 values are 9–14/255, 4–6/255 and 3.63–8.38° respectively. Normal-camera fresh-render comparison remains satisfactory. Do not infer FPS improvement or lower-end/package performance from these memory/readback results.

### Control results and limits

Existing-cache headless editor reconciliation remains unreliable: initial compressed reopen had file-access errors, 57/60 exact sidecars and unrelated metadata resets; the later **lossless** control also produced 37 `get_multiple_md5` file-access errors and unrelated sidecar drift; compressed repeat produced 45 errors and five terrain sidecars reset to fresh lossless defaults/new UIDs. The five exact diffs and all logs remain in evidence. These are not successful reopen verdicts; do not characterize this as a confirmed fix of the editor importer. The clean-cache import and fresh graphical load above establish that the committed settings work from a fresh cache. No editor reimport was performed on real main; both isolated settings and original cache were restored.

Focused main source `structure_heart_art` and `terrain_generation` passed. Historical preview-only `terrain_botanical_art` returned 988 vegetation-name assertions and 126 rock-name assertions in both the candidate and unchanged lossless control (identical error output and layout digests). It still expects old M06 procedural mesh keys after the scenery replacement. This is not a compression regression; retain both failed verdicts and review the obsolete preview fixture separately. No expected results, gameplay or test assertions changed.

Evidence under `Evidence/Validation/terrain-vram-import-20261205/` relative to the primary checkout's parent: `inventory.json` SHA-256 `cae67b2e0cd18c9a3ab98ccd6698aadfc650a6dd22668f62d43590642b301d37`, `comparison.json` SHA-256 `dd66f5de75d52f0c9c96f76d21bc9cacd0f8532957b05d3241f87d743822fe66`, `lossless/`, `compressed/`, `fresh-import/` (results SHA-256 `fadebedd8412e19cd4cf3faf8c2d84e2abe29a913f0e6403cac4ae78d0e7adcf`), comparison sheets, raw readbacks, editor controls and source fixture logs. Package, separate-PC and full release acceptance remain separate. No release or push.
