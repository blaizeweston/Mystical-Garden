# Asset credits

## The Hollow Matriarch and nursery brood

The owner approved the original Briar Widow study with its hollow cradle, bent rake and crown fanning behind the face on December 17, 2026. The local editable file is `Incoming_Models/Enemies/The Hollow Matriarch/Blender Study 02/The Briar Widow.blend` in the asset review collection (SHA-256 `0c37c04af4fa8bca44b3008492fec5b906867b9926fc2f66831820ac3062ebff`). Run the [Blender 5.2 exporter](../../tools/author_hollow_matriarch.py) from that scene to rebuild the [runtime pair](../enemies/hollow_matriarch). It bakes one mother and one reusable sapling in place, with vertex pigments and a tissue mask for the project-authored cambium shader. Preserve the mother's AnimationPlayer import override. Dropping key 182 shortens the wrist reach at impact. No external models, materials or animations.

The original [nursery bed exporter](../../tools/author_nursery_beds.py) reuses the rib author's loft and pigment helpers. Run `blender -b --factory-startup -P tools/author_nursery_beds.py` from the checkout with Blender 5.2. The optional `-- path/to/study.blend` saves spaced copies after export. The editable study is `Incoming_Models/Enemies/The Hollow Matriarch/Nursery review/Brood garden 03.blend`. Both Blender scripts reproduced their [bed](../enemies/hollow_matriarch/nursery_beds.glb) and rib GLBs byte for byte in a clean output folder. No external content. The 3,052-triangle cradle and pith pair shares its meshes across the sixteen hatch sites. Five batched meshes supply root rims, undergrowth, the perimeter and litter. Keep +Z facing outward on the rim, and keep the UV mask and tip weights for [Godot's motion](../shaders/matriarch_nursery_growth.gdshader).

The [nursery rib source](../../tools/author_nursery_ribs.py) builds three original forked roots and one planted knot in Blender 5.2. Run it with `blender -b --factory-startup -P tools/author_nursery_ribs.py`. The local study is `Incoming_Models/Enemies/The Hollow Matriarch/Rib study/Hooked Ribs/Nursery 07.blend`. The [runtime GLB](../enemies/hollow_matriarch/nursery_ribs.glb) shares the mother's shader. Each root has 6,522 triangles and a twelve-joint spine. Each knot has 1,476 triangles. Keep the neutral skin in the +Z contact pose with uncompressed width rails. [Godot](../../matriarch_arena_visuals.gd) bends the joints in encounter time. Rebuild and check `matriarch_model` whenever the tapered strike geometry changes. No external assets.

## The Nameless Bloom and bed guardians

Original project-authored Mourning Star study, approved with translucent petal layering on December 17, 2026. The editable source is in the local asset review collection under `Incoming_Models/Enemies/The Nameless Bloom/Blender Study/The Nameless Bloom.blend` (SHA-256 `1f1064e8e5d5f7ae9b6f1fcb524bf907ee8eb10802c2adfacfd3e3942d1d15f2`). [Blender exporter](../../tools/author_nameless_bloom.py) resamples the approved surface grids and pose keys into [runtime meshes](../enemies/nameless_bloom) with vertex pigments and a dedicated translucent layer. The material and motion playback are project-authored. No third-party assets.

## Thornweft · Living weave

Owner-supplied Raised Crown mesh and texture maps, originally generated with Meshy. The revised Blender shape keys, motion study and woven runner geometry are original Mystical Garden work. [Source and runtime details](../../docs/THORNWEFT_PRESENTATION.md#living-weave--december-15-2026).

## Brambleknot · Catch and Cast

The twelve-cane outer weave, thorns, leaves, longitudinal grain and motion are original Mystical Garden work. The existing Open Weave body and its owner-supplied texture maps are unchanged. [Source and bake notes](../../docs/BRAMBLEKNOT_PRESENTATION.md#catch-and-cast--december-14).

## Wickerthorn · Unspool

Original Mystical Garden woven-cane model, motion and procedural bark shader made in Blender 5.2.3 and Godot 4.7.2. No outside model, texture or animation was added. The bind study uses the existing Wilds tree B as a reference. The runtime samples the placed tree's bark. The earlier humanoid and its maps are historical assets.

Under `Incoming_Models/Enemies/Wickerthorn/` the approved `Motion Study 02/Wickerthorn - Unspool.blend` is preserved. `Godot Review/optimize.py` builds the separate `Godot Review/Wickerthorn - Unspool.blend` (SHA-256 `1EAA3F5C1F04B2471400DD56E951EB1447AD73A2844713BEAC0D77DF3A48BE58`). The [runtime GLB](../enemies/wickerthorn_presentation/wickerthorn_unspool.glb) has SHA-256 `957EF4143F89734B805CB13EB4AFB06D81E8A23D7644414FEC3C6E858CD8EAE2`. See [motion and host fitting](../../docs/WICKERTHORN_PRESENTATION.md#unspool-and-live-tree-fitting).

## Nightbloom · folded glide

Owner-approved Motion Study 04. The original [supplied model, rig, maps and socket measurements](../../docs/NIGHTBLOOM_PRESENTATION.md#source-and-import) are unchanged. The added hem is a project adaptation of the original petals with their surface UVs, bound to Stalk 02–04. It uses no additional texture files. The shared [compressed ArrayMesh](../enemies/nightbloom_presentation/trailing_petals.res) has 1,483 indexed vertices and 1,415 triangles, SHA-256 `17CBB1BA7E0AF803942F788F4B90B2A15BB917BEA323521474AAEBB2467F7475`.

The local asset review collection holds `Incoming_Models/Enemies/Nightbloom/Motion Study 04/Nightbloom - Study 04.blend` (SHA-256 `AC65EF87B3B3747046E22486818404A9C3C874BB054DA82B067C3C52072F88D1`). For the approved mesh, run that folder's `layer.py` on the original `Nightbloom Directional Casting.blend` in Blender 5.2. Run `export_petals.gd` against the project with Godot 4.7.2 headless and `NIGHT_STUDY` set to the same folder containing `whorl.json`. It writes the compressed resource. The live pose driver and reviewed Blender bake use the same rig. No new external assets were acquired.

## Sporemidden · The Husk and Stalkling

Owner-approved concept C. Project-authored meshes, pigments, skeletons and animation. No third-party geometry or texture dependencies. The editable master and generator are in the local review collection at `Incoming_Models/Enemies/Sporemidden/Blender Study/Sporemidden - The Husk.blend` (SHA-256 `8B56F8DFDBFB5D7DA3EE759AB7C96077AC72DFFBC49B74ADA306FA24E26EE253`).

Run [the Blender 5.2 exporter](../../tools/author_husk.py) with the master and [runtime directory](../enemies/husk_presentation/) after `--`. It removes studio translation and staging. Keep both UV channels and vertex pigments for [the pleats and silk shader](../shaders/husk.gdshader). Import at 24 fps. Each model has a single skinned surface.

| File | Vertices | Triangles | Joints | SHA-256 |
|---|---:|---:|---:|---|
| husk.glb | 7,779 | 11,593 | 66 | `EC5E4E48DB3540CEA2026E04E68B6CA933C7905B78E5686BF69DA270ADD7BD7E` |
| stalkling.glb | 1,132 | 1,909 | 21 | `1BD15C6A87E25A2012AD0E9C54CE9FC61CDAB8A4DFADB71B3C71C7CF67146A20` |

## Chorusreed · The Cantor

Project-authored geometry, rig, pigments and animation from approved concept C. No third-party meshes or textures. The local review collection holds the editable Blender 5.2.3 master at `Incoming_Models/Enemies/Chorusreed/Blender Study/Chorusreed - The Cantor.blend` (SHA-256 `A190FC19810B950874BCC05525D78E73774D89B908B301A905E995156AD9D088`) with its generator.

Run [the Blender exporter](../../tools/author_cantor.py) with the master and [runtime folder](../enemies/cantor_presentation/) after `--`. The reduction preserves the pleated profiles, with three lip joints for changing apertures. The in-place 24 fps clip has 47 joints. One skinned surface uses 5,608 vertices and 9,125 triangles. Keep both UV sets and vertex pigments for [the shader](../shaders/cantor.gdshader). The [presenter](../../cantor_presentation.gd) compensates for the study's 32° oblique stance and turns singing bells into the actual warning. GLB SHA-256 `2F2F6EA09479AFB682BDC11BC34352F8348B1295F97AA557EEBDE5D9BBA1D1D2`.

## Rootwrought Colossus · The Windfall

Original project geometry, pigments, animation and shader based on the owner's approved concept C. No external meshes or textures. The editable Blender 5.2.3 master and its generator are in the local review collection under `Incoming_Models/Enemies/Rootwrought Colossus/Blender Study/Rootwrought Colossus - The Windfall.blend` (SHA-256 `65D4C7D1CB2CB73654AB736290603806A11A655394A445DC949EB65736A0582C`).

Run [the exporter](../../tools/author_windfall.py) in Blender with the master and [runtime folder](../enemies/windfall_presentation/) after `--`. Per-part reduction keeps the cut face, copper spray, splinters and stone bindings. One surface, 9,365 triangles, 14 joints, origin at floor level, facing Godot +Z. Import the in-place action at 24 fps. Keep growth UVs, tissue IDs in UV2 and vertex pigments for the [bark and amber shader](../shaders/windfall.gdshader). [The presenter](../../windfall_presentation.gd) applies 0.67 scale and moves the wrist endpoint to the captured mark. Studio particles and displacement stay outside the game. GLB SHA-256 `907A78357F1747B8D628928B5EBCC640A8C477E0CE6D4A8C4BD1B3BFD7370CAE`.

## Wiltshade · Widow’s Fan

Project-authored Blender 5.2.3 model, morphs, vertex pigments and shader from the owner's approved C study. No external meshes or textures. Editable source in the local review collection at `Incoming_Models/Enemies/Wiltshade/Blender Study/Wiltshade - Widows Fan.blend` (SHA-256 `1D41D26DEC3A53D610A1C8E788AEF245BE277D0A8BC596B68CDE1CEC8EDC4CA9`).

Run [the Blender exporter](../../tools/author_wiltshade.py) with that master and [output folder](../enemies/wiltshade_presentation/) after `--`. It resamples the original growth strips at 0.85 scale, rooted at the floor, facing Godot +Z. Keep vertex colors, growth and tissue UVs and six morphs each on Fans and OriginalBloom. The [shader](../shaders/wiltshade.gdshader) replaces the fine raised filigree with filtered veins. The three shared single-surface meshes total 6,744 triangles. Copies omit the 810-triangle lily. [The presenter](../../wiltshade_presentation.gd) adds a shared ten-triangle bud during anticipation. Two exports matched SHA-256 `2FCF4F8AC01F3D331EF11BE2C25E4D2E3FD2556508D829CB6FDAA28FCAC9E099`.

## Hookthief · Devil’s Purse

Original Mystical Garden model, pigment, animation and shader based on the owner’s choice of concept C. Editable Blender 5.2.3 master in the local review collection at `Incoming_Models/Enemies/Hookthief/Blender Study/Hookthief - Devils Purse.blend` (SHA-256 `D295A49814700A41CCA1614146F599A22FA3434DFD0BFF5DDAA5C4266D9750C2`). No external meshes or textures.

Run [the background Blender exporter](../../tools/author_hookthief.py) with the master and [output directory](../enemies/hookthief_presentation/) after `--`. The 119,898-triangle study becomes four single-surface meshes totaling 5,142 triangles. Keep both UV sets, vertex colors, the 13 hook and 22 walking-root morphs and WalkingRoots node extras. The floor pivot faces Godot +Z. [Runtime poses](../../hookthief_presentation.gd) sample the body and cargo transforms from the GLB. The [shader](../shaders/hookthief.gdshader) adjusts the hooks to the committed reach. The amber in the pod is a visual proxy for confirmed cargo. The loose trophy remains a world drop until the encounter resolves the grab.

## Gravegraft · Pallveil

Original Mystical Garden geometry, animation, vertex pigments and shader, based on the owner's choice of concept A. The editable Blender 5.2.3 master is `Incoming_Models/Enemies/Gravegraft/Blender Study/Gravegraft - Pallveil.blend` in the local review collection (SHA-256 `F36CCDE76425F3C23DA78C94469BF8C960CEB6B9A743AB098C4C037A1C3478BB`). No external models, textures or third-party licenses.

Run [the exporter](../../tools/author_gravegraft.py) with the master and [output directory](../enemies/gravegraft_presentation/) after `--`. It centers the floor pivot under the fungal mound and converts studio +X to Godot +Z. Three single-surface meshes use 6,936 triangles, down from 264,020. The crook and flower carry ten morph targets and eleven matching socket and compression samples in GLB node extras. The shelves fold separately. Preserve the extras, vertex colors, both UV sets and blend shapes on reimport. One shared [shader](../shaders/gravegraft.gdshader) provides gill striations, veil cutouts and the amber charge with isolated material values per actor. The Blender recipient and thread stay in the study.

## Lanternmaw · Split Husk

Original Mystical Garden Blender 5.2.3 study of the owner-selected concept C. The editable master in the local review collection is `Incoming_Models/Enemies/Lanternmaw/Blender Study/Lanternmaw - Split Husk.blend` (SHA-256 `3E6B844287F22B8C591FE4ACD498CA72F5B0D03853C2BDD2E0CAF3A086C5B36E`). The hidden imitation reuses the game's own mature Lantern Moss. No external mesh or texture licenses.

Run [the exporter](../../tools/author_lanternmaw.py) with the master and [output directory](../enemies/lanternmaw_presentation/) after `--`. Five single-surface meshes retain the separate hinges, rootstock, arch and lamp. Only the arch uses nine morph targets. The [shader](../shaders/lanternmaw.gdshader) uses vertex pigments and two UV channels to keep the lacquered husk, teal margins, hooks and lamp distinct. The runtime mesh uses 8,166 triangles, down from 248,588 in the study. Two exports of `split_husk.glb` matched SHA-256 `0B3CE829D4BF51E2CEA350A4536DAD889BF4F9F08E91955D7CFF94E102B19B28`.

## Seamroot · Copper and Plum

Original Mystical Garden Blender 5.2.3 modeling and animation from the owner-selected concept C palette revision. No outside meshes or textures. The editable study in the local review collection is `Incoming_Models/Enemies/Seamroot/Blender Study/Seamroot - Copper and Plum.blend` (SHA-256 `6981C664D103E3A7B4EB68038CE68B31B34380F57E1E41FA7DA2AEECAF40DA5A`).

Run [the Blender exporter](../../tools/author_seamroot.py) with the study and [runtime destination](../enemies/seamroot_presentation/) after `--`. It samples the growth rings at consistent indices across 17 shapes. The 7,146-triangle surface keeps the loose roots, bark frills and braided lash together. The [shader](../shaders/seamroot.gdshader) uses vertex pigments, grain coordinates and tissue IDs to animate the crawl and fit the sweep to the committed sector. Repeated export produced SHA-256 `CB85711B3E9D330443F5C16265EF4D7921D199F6C3DB51FD06A084A41E18A8AC`.

## Coilpod · Ivory Rift

Original Mystical Garden modeling and animation in Blender 5.2.3. No external textures or third-party assets. The editable master is `Incoming_Models/Enemies/Coilpod/Blender Study - Extended Lash/Coilpod - Ivory Rift.blend` in the local review collection (SHA-256 `A009B7EF11E76ACB5A48321C58F5CA28014C47B1C9DA1509843237753ABEB0A0`). Use this revision for the extended upper and middle lashes.

Run [the Blender exporter](../../tools/author_coilpod.py) with that file and [the runtime directory](../enemies/coilpod_presentation/) after `--`. The single double-sided surface has 6,224 triangles, twelve relative poses, six root feet, overlapping ivory husks, a mulberry kernel and three coiling vines. The [shader](../shaders/coilpod.gdshader) uses the study's point colors, grain coordinates and tissue tags for veins, amber flecks, the seam and a highlight on the active vine.

Local +Z faces the committed aim. [Presentation](../../coilpod_presentation.gd) fits the extended pose to the received sector and folds each vine back during recovery. The third curl never attacks. The shape keys and shader have no collision. [Phase Shell](../../mob_sim/abilities/phase_shell.gd) and the existing encounter own armor and the two actual attacks.

## Mantlefern · Weeping Arch

Original Mystical Garden art, modeled and animated in Blender 5.2.3. No third-party assets. The editable master is in the local review collection at `Incoming_Models/Enemies/Mantlefern/Blender Study/Mantlefern - Weeping Arch.blend` (SHA-256 `049E3DE26CE22EA958EC961BEA9EC5CE381D0A4C707995BC6B76A7BABAF71C47`).

Run [the Blender exporter](../../tools/author_mantlefern.py) with the master and [runtime folder](../enemies/mantlefern_presentation/) as its two arguments. One opaque, double-sided mesh keeps the twisted neck, root feet, 247 hanging fans on 29 stems and 61 small sprig leaves. The 9,376 triangles share the [pigment shader](../shaders/mantlefern.gdshader). UV2 distinguishes the woody parts, the moving feet and the leaves. Seven relative poses sample corresponding vertices from the study. The authoring check samples the held foliage every 5 cm along the 2.7 m projectile line in plan view.

The [presentation](../../mantlefern_presentation.gd) faces local +Z. The planted silhouette is about 2.9 m wide including the leaf tips and 2.6 m high. It follows the locked screen hint during a grasp and folds with recoil when that hint ends. Its mesh has no collision. [Directional screen](../../mob_sim/abilities/directional_screen.gd) and [encounter roster](../../encounter_roster.gd) retain targeting, damage and break ownership.

## Pollenveil · Lace Wake

Original Mystical Garden art and procedural textures, created in Blender 5.2.3. No third-party models or textures. The editable master is in the local review collection at `Incoming_Models/Enemies/Pollenveil/Blender Study/Pollenveil - Lace Wake.blend` (SHA-256 `136AEDBA0B4F1551758D662FB57436239607D5CA124EE4CCB5921CE8C064610C`).

Use [the exporter](../../tools/author_pollenveil.py) with the packed master and [runtime folder](../enemies/pollenveil_presentation/) as its arguments. The grounded model retains four local walking poses on PlantingRoots (2,232 triangles) and the cupped bloom, drifting lace and trailing wake on Corolla (2,918 triangles). The carrier translation stays in Blender. The [presentation](../../pollenveil_presentation.gd) turns the study’s leading edge toward local +Z and samples footsteps from actual travel. All strains share the meshes and [1024 × 1024 mipmapped atlas](../enemies/pollenveil_presentation/pinnae.png). UV2 tags select the tissue and petal. A cutout mask keeps the veil in the opaque pass. One additional shared batch draws 28 pollen grains while active.

## Blightbell · Widow's Veil

Original Mystical Garden artwork and procedural vein maps, authored in Blender 5.2.3. No third-party assets. The editable master is in the local review collection at `Incoming_Models/Enemies/Blightbell/Blender Study/High Cast/Blightbell - High Cast.blend` (SHA-256 `497FA7C74F9151D50BC4937E842F3691D42051F6D78AE9938568E708E95C9296`).

Run [the Blender exporter](../../tools/author_blightbell.py) with the master and [runtime folder](../enemies/blightbell_presentation/) as its two arguments. It resamples the authored grids at matching indices for every pose. The grounded +Z model keeps the braided stalk, leaves and roots on Bast (3,104 triangles, six morphs) and the rotated bell, sepals, silk and droplets on Veil (3,024 triangles, two morphs). One [opaque, double-sided shader](../shaders/blightbell.gdshader) uses vertex pigment, UV2 tissue tags and a 1024² mipmapped atlas for the throat and outer veins.

The 24 fps `HighCast` take is sampled by [Blightbell presentation](../../blightbell_presentation.gd). After editing the bell, check frame 68 against [the local launch point](../../blightbell_venom.gd) with `enemy_redesign_models`. Live arcs use only admitted pool positions and deadlines. The Workbench side view has a single reference bead for inspection.

## Mouldmass · Rootglass

Original Mystical Garden artwork made in Blender 5.2.3. No external generation service or third-party material was added. The dormant skin reuses the Wilds rock A texture. Keep the editable master in the local asset review collection at `Incoming_Models/Enemies/Mouldmass/Blender Study/Mouldmass - Rootglass.blend` (SHA-256 `9C0E6604760590BED9D3E4D76BF1F876F201C742E6BE4464E88EF333EF53E96E`).

Use [the Blender exporter](../../tools/author_mouldmass.py) with that master and [the runtime folder](../enemies/mouldmass_presentation/) as its two arguments. The rest-space 1024² bake captures roots, bubbles and leaf pigment. The shared 3,196-triangle surface has a ground origin and faces Godot +Z. Four shape keys retain the fold, opening buckle, gather and extended rush. If the silhouette changes, remeasure the extended bounds in [the presentation sampler](../../mouldmass_presentation.gd). The [opaque shader](../shaders/mouldmass.gdshader) adds wet highlights and a moving leading band without a screen read or transparent layers.

## Cultivated plants and Wild Flora

The 24 species and four stages are original Mystical Garden models authored in Blender with procedural geometry and per-vertex pigment. No external models or textures were used. The editable [growth studies](plant_growth.blend) supply the [runtime mesh library](../garden/plant_growth.glb) and [Godot-rendered seed portraits](../ui/seeds/). See the [plant model guide](../../docs/PLANT_MODELS.md) for the exporter and regeneration instructions.

## Trophy inventory illustrations

The 24 trophy icons are original illustrations for Mystical Garden. Their editable 64 × 64 SVGs are the production sources. Godot imports each at native size using its adjacent import settings. Filenames follow the inventory's stable item IDs. See the [trophy art](../ui/parts/trophies/) and [current species and grafts](../../docs/GRAFTING.md).

## Open 3D assets

The following sources are published under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

- Quaternius [Universal Base Characters](https://quaternius.com/packs/universalbasecharacters) and [Modular Character Outfits — Fantasy](https://quaternius.com/packs/modularcharacteroutfitsfantasy.html). The field travellers combine the Ranger outfits, heads and three hair meshes with original appearance morphs and palettes. The Blender build script is in tools/build_field_travellers.py.
- Quaternius [Universal Animation Library, Standard](https://quaternius.itch.io/universal-animation-library) supplies the existing idle, walk, jog and sprint. The free Standard editions of that library and [Universal Animation Library 2](https://quaternius.itch.io/universal-animation-library-2) also supply nine selected weapon clips: a spell gesture, paired A/B sword attacks and recoveries, a two-handed chopping motion, an overhand throw, and a hook with recovery. `tools/build_weapon_combat_library.py` extracts their original upper-body rotations into `assets/characters/weapon_combat.glb`; no root motion, leg animation, bone translations or scale tracks are retained. `weapon_combat_sources.json` records source URLs, original GLB hashes, selected names and output hash. No paid Pro/Source content is included. `weapon_pose_catalog.gd` chooses clips and visual timing; class-action poses retain their existing authored driver.
- Quaternius [Ultimate Stylized Nature, May 2022](https://quaternius.com/packs/ultimatestylizednature.html). The Garden canopy uses leaf-only geometry from BirchTree_1, MapleTree_1, MapleTree_2 and Bush_Large, plus three original leaf maps. Complete MapleTree_1, MapleTree_2 and BirchTree_1 now form the forest edge, with separate Trunk/Crown meshes and original bark maps. Tree imports are grounded and normalized to one metre high; collision and animation are excluded. Godot remaps the original yellow/orange leaf palette to muted moss/olive. The publisher's download was quota-limited, so the data files came from a [pinned public CC0 mirror](https://github.com/agentkaerf/FreeModels/tree/db3df04d1e4714298a09510b26fb6de6645138a2/Ultimate%20Stylized%20Nature%20-%20May%202022/glTF). Exact source/export hashes are in `assets/garden/canopy/sources.json`; rebuild with `tools/build_garden_canopy_assets.py` in Blender. Runtime colours/density are in `garden_canopy_catalog.gd`.
- Poly Haven [Leafy Grass](https://polyhaven.com/a/leafy_grass), [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01), [Bark Brown 01](https://polyhaven.com/a/bark_brown_01), [Grass Medium 01](https://polyhaven.com/a/grass_medium_01), [Fern 02](https://polyhaven.com/a/fern_02) and [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01). The Garden uses 1K maps and selected low-geometry foliage variants with cutout masks.
- System G6 [Medieval Weapon Pack](https://opengameart.org/content/medieval-weapon-pack). The Rootblade and Vine Bow use modified meshes with the project's grip and Core sockets. The bow string and nocked arrow are animated separately in Godot.

- System G6's [Medieval Weapon Pack](https://opengameart.org/content/medieval-weapon-pack) also supplies the base meshes for Bark Arbalest, Graft Knives and Thorn Wand.
- Grab3D [Wizard Staff](https://grab3d.com/models/weapons/wizard-staff/), [Hand Bell](https://grab3d.com/models/props/bell/), [Folding Fan](https://grab3d.com/models/props/folding-fan/) and [Poppy Cluster](https://grab3d.com/models/nature/poppy/) provide geometry for Spore Staff, Bloom Bell, Petal Fan and Seed Focus.
- KillGorack's [Fantasy Weapons](https://opengameart.org/content/fantasy-weapons-2) supplies the outer blade mesh for Thorn Ring. [Medieval Censer by 3DAssets.dev](https://3dassets.dev/assets/medieval-monastery-and-scriptorium-censer-01ebee75) supplies the hanging body for Spore Censer.

The new weapon assets combine these donor meshes with original leaves, bark wraps, fungi and thorn geometry. Root Lash uses original braided segments that follow the lash pose in Godot. To rebuild the weapon meshes, run tools/adapt_weapon_models.py in Blender with the donor directory after the `--` separator. The script lists the expected filenames.

The terrain-art integration supersedes the previous clearing-edge and exterior canopy visuals with the twenty user-supplied scenery models and eight seamless Godot ground tiles from the approved Terrain Demonstration handoff. The prepared meshes, extracted textures and overhead tree-group atlas are in `assets/terrain_m02/revised`. The atlas comes from eight arrangements of the four mature models under the matched clearing-edge material. The earlier CC0 resources remain retained for historical reference and the existing grass/reed presentation.

## The Drowned Congregation and shore brood

Original Mystical Garden artwork, sculpture, pigment fields, absolute shape keys, rafts and runners. No external meshes or texture assets. The approved editable Blender 5.2.3 study is in the owner’s asset library at `Incoming_Models/Enemies/The Drowned Congregation/Blender Study/The Drowned Congregation.blend` (SHA-256 `A5E152C05156AA9628614C79407BEE4424F11B10B8EBFA5086412B2F6498A8E3`). Its sibling `Source/` holds the authoring scripts. Keep that dense scene outside the Godot project.

From the project root, run `blender -b "<study.blend>" --python-exit-code 1 -P tools/export_drowned_tide.py`, then `godot --headless --path . --script res://tools/pack_drowned_tide.gd` with the pinned 4.7.2 engine. The [sampler](../../tools/export_drowned_tide.py) retains the attached flowers, selects the animated vertices from the approved topology, checks contact, and writes transient arrays under `.godot/living_tide/`. The [packer](../../tools/pack_drowned_tide.gd) stores these vertex animation textures in two compressed ArrayMesh resources under [drowned_congregation](../enemies/drowned_congregation). Keep the original shape-key topology, object names, UV2 texel addresses and +Z forward, +Y up presentation basis. The [wet surface shader](../shaders/drowned_tide.gdshader) samples half-float positions and unfiltered normals, with linear pigment encoded as square root RGB and lantern strength in alpha. The runtime meshes need no imported Blender scene, skeleton, individual flower nodes or collision.
