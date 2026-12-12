# Plant models and growth stages

The Garden and Wilds use the same 24 species. In [Blender](../assets/source/plant_growth.blend), each collection is one species, left to right from seed through sprout and young plant to harvest-ready. Select a collection in the Outliner and frame its meshes for a close inspection. `Pigment` holds the editable point colors. One Blender unit is one metre. The object origin is the soil pivot, with Blender Z up and Godot Y up. The layout offsets are only for editing.

## Reading the shapes

| Species | Recognition cue |
|---|---|
| Thorn Bloom | Hooked cane, pointed sepals and a double red corolla |
| Lantern Moss | Cluster of fluted golden lanterns on a cushion of shoots |
| Veilcap | Violet spotted caps with a pale hanging fringe |
| Ember Fern | Serrated flame fans around a coiled fiddlehead |
| Cinder Vine | Paired climbing spirals ending in little flames |
| Dewcap | Upturned cups holding pearls of water |
| Bloodbriar | Arching thorn canes weighted with red fruit |
| Ghost Fern | Fine mint fronds cascading from a pale spiral |
| Storm Reed | Blue seed spikes with forked awns |
| Moon Lotus | Nested pale cups over split round pads |
| Star Orchid | Two asymmetric gold stars with red lips |
| Void Willow | Bent trunk with strings of hanging violet leaves |
| Sun Spire | One tall, twisting spike of gold bracts |
| Eclipse Root | Dark recessed disk with a pink ring and pointed rays |
| Worldseed | A tiny branching tree emerging from a ribbed jade seed |
| Frostbell | Arched stems bearing flared ice bells and pendants |
| Ironroot | Faceted, armored rootstock with a compact leaf spear |
| Whispervine | Two fine tendrils with curled tips and draping bracts |
| Mirror Mint | Stacked, opposing pairs of silver-edged leaves |
| Gravemoss | Pale slanted hoods above the moss |
| Tide Lily | Swept blue petals with dew on the outer whorl |
| Hush Orchid | Folded purple hoods and pendant lips |
| Dream Poppy | Ruffled pink cups, dark stamens and a side bud |
| Crownroot | An open circlet of forked, gold-tipped roots |

## Rebuilding

From the project root with Blender 5.2 and Godot 4.7.2 available, run these in order. Substitute the installed executables as needed.

```powershell
blender -b --factory-startup --python-exit-code 1 -P tools/art/plant_growth/build.py
godot --headless --import --path .
godot --path . --script tools/render_seed_portraits.gd
godot --headless --import --path .
```

The default [exporter](../tools/art/plant_growth/build.py) opens the saved Blender scene, resets layout positions in memory and writes [one GLB](../assets/garden/plant_growth.glb). Keep rotation and scale applied and object names unchanged. To regenerate **both the Blender source and GLB** from the [species recipes](../tools/art/plant_growth/species.py) and [modelling helpers](../tools/art/plant_growth/botany.py), append `-- --author` to the Blender command. This overwrites manual Blender edits. The portrait script needs native rendering. Append `-- thorn_bloom` to it to refresh just one species. The source folder remains excluded from Godot imports.

## Runtime contract

[Stage.build_crop](../stage.gd) takes the catalog index, resolves the [stable species ID](../seed_catalog.gd) and mounts one shared mesh named `<id>_<stage>` through [PlantGrowthModels](../plant_growth_models.gd). In the scene the mesh instance is named `Botanical`. All stages use one shared two-sided vertex-color material. The legacy flowering flag can add the shared `seed_heads` accent to a mature crop. Growth remains a discrete host-owned stage change. There is no new timer, RNG draw, hitbox, light or stored field.

The existing Garden projection supplies the soil height, wet soil, care marker and stage label. Wilds keep the mature and shorter picked presentations, research light and party-wide claim. Lanternmaw borrows the same mature model while concealed. Temporary field visuals reuse young Whispervine, Tide Lily and Dream Poppy. Concealed caches retain their generic seed model. Discovery and affinity rules are unchanged.

## Review evidence

On the isolated branch from `3ed2796944b7301ddc703b6a22cc2b3c571cea5a`, Blender 5.2.3 generated 96 growth meshes and one optional seed cluster. Mature meshes range from 1,120 to 3,044 triangles, with a single surface each. Re-exporting from the saved scene produced the same 2,444,724-byte GLB, SHA-256 `a15622185555cd7153c9671127e8fae3627b98beb2c92a187a35848cba49277b`.

Godot 4.7.2 GL Compatibility, 1100 × 720, RTX 5080. Local review folder `Documents/Codex/PlantReview` includes `Plant-Review.html`, previous captures `flora-46452ab772` and current captures `flora-519e1d19d8`. The Garden series projects three preview crops into the starter beds. The Wilds pair shows an actual Thorn Bloom harvest on generated seed 1831740311. The six detail sheets use a closer camera. All 24 transparent portraits fit inside their 256 × 256 frame. Early sprouts share some family shapes. Dense Wilds canopy can obscure picked plants from some angles.

The Connected preview on the fresh checkout had no reusable results and selected 418 suites. Focused execution used the registered runner with disposable storage. All 12 runs passed under `.godot/validation/executions/flora2412-<fixture>` with one run per fixture.

- Plant projection, species and discovery — `plant_growth_models`, `species_depth`, `seed_template`, `seed_progression`, `progression_ui`.
- Cultivation — `cultivation_growth`, `garden_crop_care`, `garden_living_infrastructure`.
- Wilds — `wild_flora_harvest`, `lanternmaw_live`.
- Host and guest — `garden_crop_care_coop`, `wild_flora_coop`.

All 121 validation-tool tests passed in an isolated run. A sandboxed attempt could not create the test hard link. Running the tools concurrently with co-op fixtures then contended for the Windows network lock. The final run used disposable storage with link support after the game fixtures finished.

These are source checks and rendered previews. Packaged, broad release and separate-PC checks remain outside this art pass.
