# Botanical art direction · Moonwater study

December 15, 2026 · The owner approved the [Moonwater](LOOK_LAB.md#moonwater) pass. Local main now includes `feature/botanical-art-continuity` at `d78175d744069b9aa6f6da47a4b1ff64b92c9608`. See [continuity](CONTINUITY.md#establish-the-actual-baseline) for the post-merge checks. Further art recommendations remain provisional.

## One world, three roles

| Role | Shape and movement | Material and light | Readability check |
|---|---|---|---|
| Scenery | Group leaves into overlapping masses. Let exposed roots follow the ground. | Broken bark grain, broad leaf highlights and subdued stone. | Can I see a route, the player and a nearby plant as I approach a foreground tree? |
| Cultivated and wild plants | Repeat a recognizable cup, hook, frond, seed or crown as the plant matures. | Let the strongest color live at a growing tip, flower or fruit. Keep the stem related to the surrounding understory. | At normal distance, can I tell what is collectible and what stage a crop has reached? |
| Hostile flora | Echo a familiar plant form, then exaggerate its direction, asymmetry or movement. Preserve each attack's loaded pose and recovery. | Connect roots to the local bark. Reserve intense accents for exposed sap, living tissue and readable actions. | At the first warning, can I find the source, dangerous edge and a safe route? |

**Family references.** Compare Thorn Bloom's hook to Thornweft's recurved crown and Brambleknot's canes. Compare Moon Lotus with Pollenveil and the Nameless Bloom. Follow the amber carried by Lantern Moss through Hookthief's golden accents and the ember recesses of Cinderbole. Keep Lanternmaw's intentional disguise and Wickerthorn's host-bark match. These are visual comparisons only. They assign no affinities, drops or encounter rules.

**Place.** Keep warmer bark around the Heart, moss and soil in the Outer Grove, wetter green-blue surfaces in the Sable Mire and cooler mineral shadow in the Hollow Below. Review living actors against each floor. A neutral model sheet alone can hide contrast problems.

## Held weapon finishes

December 15, 2026 · The owner approved the mixed Moonwater study. [Weapon assembly](../weapon_visuals.gd) asks [plant weapon models](../plant_weapon_models.gd) for a finish once per equip. Use the stable form, independent of class position, character rig or animation.

| Finish | Approved weapons | Visual intent |
|---|---|---|
| Original | Heartwood Maul, Vine Bow, Graft Talons, Harvest Scythe, Grave Grasp | Keep the Maul's end grain and the Bow's narrow highlights. Preserve the Reaper's contrast. |
| Soft | Briar Spear, Bloom Bell, Chorus Lyre | Tint the source material and reduce surface relief and glare. |
| Botanical | Living Bulwark, Spore Staff, Threadbloom, Seed Focus, Bark Arbalest, Briar Disc, Omen Lantern | Bring out amber wood, lilac petals, green vines or carved ivory with a cool light behind it. |

The project-authored [shader](../assets/weapons/botanical_finish.gdshader) reuses the GLB pigment, normals and packed roughness. The Lantern uses its original emission mask with a separate material per wearer for the cast pulse. Other finishes share a static material per form. Preserve the single textured surface on the primary model or revise the assignment and tests when replacing it. Keep strings, ammunition, the Disc sprite, spectral overrides and attack effects separate. No texture rebake, new geometry or change to the scene grade.

## Presentation changes

- [Moonwater](../assets/shaders/moonwater.gdshader) retains the four existing controls and nine texture reads. It preserves some amber and green in the middle tones, lifts dark forms selectively and moderates broad, saturated highlights. It still runs below the HUD. World-space effects pass through the grade.
- [Scenery](../assets/terrain_m02/revised/scenery.gdshader) softens specular and normal detail on foliage. The crown cutout projects high growth along the orthographic view ray toward the observer's ground plane. This handles overlapping outer trees whose local height and leaf tint did not match the old mask. Existing `wilds.veil` still controls the ordered cutout. No collision, exploration, targeting, placement or sight rules changed.
- [Orchard](../orchard_motion.gd) shares four local finishes across its eleven meshes, preserving the imported maps and animation. [Drowned](../drowned_model.gd) folds carry a cooler green pigment. The [causeway](../drowned_basin_visuals.gd) reuses the Wilds bank shader, existing soil and moss over the same polygons. No outside assets.
- Future review should focus on the Drowned crossing's straight silhouette, the Matriarch's joint shapes, similar early sprouts and the readability of very dark enemies during motion. Boss models remain prototypes. No automatic model replacements.

## How to review

Open `Documents/Codex/PlantReview/WorldContinuity/Moonwater-Review.html` in the owner's local review folder. Ten original/revised comparisons and twelve closer studies include all 19 regulars, Pollenveil's three strains, the four expedition bosses, 20 scenery models and all four stages of 24 plants. Root Shepherd is reserved. The studies cover the main bodies, not every summoned variant.

Godot 4.7.2, GL Compatibility, RTX 5080, 1100 × 720. Original `flora-e5bc05e34b`, candidate `flora-471eae563f`, detail sheets `flora-e4f379c319`. The Garden beds and three biome groups use staged specimens. The biome groups place real visuals around the player for comparison. They are not natural spawn combinations. The boss captures use scripted encounters. Camera and floor inputs match, while idle poses and shader time may differ.

On generated Outer Grove seed `443188476`, a Thorn Bloom at (−8.58, 17.15) was almost hidden by the outer canopy from (−11.13, 17.15). An exploratory pixel probe incorrectly predicted zero exposed red pixels. There were 14 isolated pixels in the old crop, 707 after the change and 707 with the boundary hidden. See `readability.json` and the original `sight.cjs`. This measures one camera position. `Thorn-Bloom-Approach.mp4` is a six-second scripted movement study over a checked walkable path (`flora-d328e4a4bb`). It shows the approach and retreat. Check other angles and seeds during playtesting.

An early shader used an unavailable camera identifier. The working version uses the existing view matrix. A repeated headless teardown test caught an error on per-surface overrides. Whole-mesh overrides passed six rebuilds (`flora-76998c2ad3`). An external sheet script had a loop naming error before the successful capture.

## Verification scope

The Focused and Connected plans selected 287 and 418 suites with no reusable inputs in this checkout. They preceded the final soil texture and tint selection, which changed no owners. Local execution used the 19 affected checks on the final code, all passing. Verify `.godot/validation/runs/bca-1215-a-<fixture>/<fixture>/verdict.json` in the tvine checkout against each script hash.

- Art and readability — `look_lab`, `terrain_botanical_art`, `wilds_biomes`, `garden_canopy`, `modern_terrain_cutover`, `plant_growth_models`, `wild_flora_harvest`, `enemy_redesign_models`, `world_presentation`, `combat_readability`.
- Encounters — `orchard_model`, `orchard_arena`, `orchard_live`, `drowned_basin`, `drowned_live`.
- Separate local host and guest processes — `wild_flora_coop`, `terrain_generation_coop`, `orchard_coop`, `drowned_coop`.

These results cover local source and solo rendering. The offline gallery was checked at desktop and mobile widths. Performance, packaged builds, remote co-op and lower-end graphics remain unverified in this pass.
