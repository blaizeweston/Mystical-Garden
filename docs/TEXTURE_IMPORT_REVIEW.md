# Pending structure and weapon texture import review

2026-12-01 · Primary baseline `4d4cafc314ebd69dad7828900c2b03bfd44b91d6`. Review only; no primary worktree asset settings changed. The 104 substantive pending texture sidecars are distinct from two formatting-only edits and other newline-only status entries.

## Inventory and recommendation

The source pixels and UIDs are unchanged. All 104 switch from lossless imported texture data to desktop VRAM-compressed S3TC/RGTC output with mipmaps. The 33 normal maps also carry detected normal-map and roughness-normal import flags; their two encoded tangent components are preserved with small angular differences, and the material normal path reconstructs the third component. The import inventory records every exact sidecar, original source and cached texture SHA-256, dimensions, changed settings and cache bytes.

| Texture class | Count | Recommendation |
|---|---:|---|
| Ordinary structure/weapon color and other material images | 35 | Keep the pending VRAM-compressed imports |
| Packed material maps (occlusion/roughness/metallic) | 33 | Keep compression; reviewed channel errors are small |
| Normal maps | 33 | Keep the detected normal-map imports and VRAM compression |
| Special-purpose assets | 3 | Retain the committed lossless imports |

**Require explicit approval before changing or committing the original pending files.** The proposed three lossless exceptions are:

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

On approval, integrate **only** the 101 selected VRAM import settings as a dedicated checkpoint; deliberately configure the three special sidecars for lossless import with a verified pending-file backup. Their old `detect_3d/compress_to=1` allows automatic 3D conversion: explicitly disable detection for those three (`detect_3d/compress_to=0`, `compress/mode=0`) and reimport/verify so opening the editor cannot silently repeat this change. The tested selective run retained their prior lossless bytes, not this final detection-lock metadata. Preserve all other pending work. Run the affected asset/render/source checks and require a fresh exact-input package validation during CB-08, not automatic promotion from this visual review.
