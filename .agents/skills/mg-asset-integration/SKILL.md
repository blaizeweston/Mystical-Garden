---
name: mg-asset-integration
description: Author, review, import, or replace Mystical Garden props, scenery, character or enemy art, animations, and GLBs using the existing reproducible asset pipeline and production-camera checks.
---

# Mystical Garden asset integration

Find the existing asset owner, source, and exporter before changing the runtime asset. Work with the editable files under [assets/source](../../../assets/source) and the relevant [art scripts](../../../tools/art). Existing examples include [canopy asset export](../../../tools/build_garden_canopy_assets.py), [Orchard motion export](../../../tools/export_orchard_motion.py), and [Orchard integration](../../../docs/ORCHARD_IMPLEMENTATION_STATUS.md). Use the production scripted GLB export for the asset family. Keep experimental models, bake jobs, and candidate exports isolated until accepted. Blender MCP is deferred and is outside the production pipeline.

## Preserve the production contract

1. Record the editable source, provenance and rights for models and textures, exporter and settings, and resulting runtime paths. Update [art credits](../../../assets/source/ART_CREDITS.md) when appropriate. Keep exports reproducible from their accepted sources.
2. Apply [TheMarco's prop checklist](references/themarco-prop-checklist.md) where relevant. Inspect scale, axis, origin, transforms, geometry cost and integrity, texture maps and color spaces, material sharing, and import settings. For animated assets, check skeleton and bone naming, clip names and playback, root motion, morphs, and any runtime sockets or contact markers against the existing contract.
3. Keep established scene ownership and interaction/placement anchors. Preserve collision layers, shape coverage, openings, navigation clearance, and gameplay callbacks when replacing placeholders. Remove duplicate collision only when verified. If gameplay geometry or animation contracts change, identify affected consumers in the [mechanics map](../../../docs/MECHANICS_TEST_MAP.md). Follow [cosmetic GLB validation boundaries](../../../docs/VALIDATION_WORKFLOW.md#cosmetic-glb-boundaries) for narrowly scoped art changes.
4. Import with the pinned Godot build. Review `.import` changes, resource links, and the actual GLB/scene diff. Verify representative assets before integrating a batch. Inspect an isolated view and the actual production camera and lighting, plus relevant animation, placement, or collision interactions. Use existing fixtures, such as [the botanical render fixture](../../../tests/support/botanical_render.gd), and keep native captures distinct from headless import checks.

## Reference provenance

[TheMarco/godot-game-skills](https://github.com/TheMarco/godot-game-skills/blob/06c2366a90ed6f5a286583e069c8358a351696d8/skills/godot-3d-prop-integration/references/prop_checklist.md), commit `06c2366a90ed6f5a286583e069c8358a351696d8`, `skills/godot-3d-prop-integration/references/prop_checklist.md`, MIT. The checklist is copied verbatim with its [license](references/themarco-MIT.txt). The steps above connect it to Mystical Garden's exporter, ownership, and existing verification.
