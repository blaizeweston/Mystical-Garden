# Look Lab — comparing lighting and shaders

A standalone developer scene for trying visual overhaul options on a live, moving scene. **Lighting** (environment, sun, fill, shadow quality) and **Shader** (unit overlay, ground, post-process, spell styles) are chosen from separate dropdowns, and the selected shader's uniforms can be tweaked live. It is presentation-only: no encounters, damage, saves, networking or shared simulation.

## Open it

Open `res://developer_arena/look_lab/look_lab.tscn` in the Godot editor and press **F6** (Run Current Scene). No menu leads to it. From a terminal:

```powershell
& 'C:/Users/Josiah/Documents/Godot/Godot_v4.7.2-stable_win64_console.exe' --path . res://developer_arena/look_lab/look_lab.tscn
```

The scene contains the authored Nightbloom (wanders, faces the traveller and casts at random: charge, release, flight, landing burst), a walking traveller, Blightbell and Hookthief stand-ins and four scenery props on the Garden soil tile. Behind the arena stands a row of the game's Wilds trees and shrubs, and a winding river with muddy banks, stones, ferns and a log runs down the left side (`look_lab_scenery.gd`), so each look can be judged on foliage, water and ground as well as units. The river is an opaque glossy material with flowing ripples, so every shader style draws over it like any other surface. The cast uses a fixed seed, so a given moment always looks the same.

| Control | Action |
|---|---|
| Lighting dropdown, **Z / X** | Switch lighting |
| Shader dropdown, **Q / E** | Switch shader |
| Shader settings panel (right) | Live sliders, checkboxes, colour pickers and number boxes for the selected shader |
| Reset / Copy shader settings | Restore the style file's values / copy the current values as `.tres` lines |
| Preset dropdown, Load / Copy / Paste preset, Save preset | Load a saved preset; copy the current settings as preset text / load preset text from the clipboard; save the current settings under the typed name. See [Presets](#presets). |
| hold **Tab** | Show the ungraded reference (Production · Garden, no shader, full resolution) while held |
| **Space** / **.** | Pause / step one frame |
| **1–3**, Camera dropdown | Gameplay camera (16.5 m, game angle), close on Nightbloom, low angle |
| **R**, Refresh styles | Re-scan style files after saving (resets live shader settings) |
| **H** | Hide the panels |
| **[-] / [+]** headers | Collapse the Look Lab panel, the style notes (About this look) or the Shader settings panel to their headers |
| **UI size - / +** | Make the panels smaller or larger (60–250%) |

The panels keep their size in screen pixels when the window is resized or maximized; at high screen DPI they start larger. The 3D view renders at the window's full resolution, as the game does, and fills the window at any shape (no letterbox bars). Each panel scrolls when its content is taller than the window.

**Production · Garden** and **Production · Wilds** lighting are built from `stage.gd` (`make_environment()` and the `focus()` sun, saturation and ambient values). Wilds omits the per-climate sun and sky tint. **None (game materials)** shows the game's own materials with no overlay or post-process.

## Shaders with and without their own lighting

A shader style's `lighting` field is optional:

- **Empty** — the shader works with any lighting; choosing it leaves the Lighting dropdown alone.
- **Set to a lighting style** — choosing the shader also selects **Shader's lighting · <name>**. You can still pick any other lighting afterwards to see the shader under it. Switching to a shader without its own lighting returns to the last lighting you picked by hand.

Live shader settings are kept while you change lighting; switching shader, Reset or Refresh starts again from the style file.

## Add a lighting or shader style

Each author keeps styles in their own folder. Nobody edits a registry or the other person's files. Lighting and shader styles share the folder; the resource's script decides which dropdown it joins.

- `developer_arena/look_styles/collaborator/` — SirDalton2022
- `developer_arena/look_styles/owner/` — blaizeweston (create it when needed)

1. Duplicate an example `.tres` in your folder, or create a new Resource with script `developer_arena/look_lab/lighting_style.gd` or `developer_arena/look_lab/shader_style.gd`.
2. Set a unique `stable_id` (lowercase a–z, digits, `_`, `-`; unique per kind), `display_name`, and `author_namespace` equal to the folder name.
3. Change only what the style needs. Lighting fields default to the Garden production values.
4. Keep the style's shaders in the same folder. Press **R** in the lab.

Invalid or duplicate styles are listed in the panel and skipped; the rest remain available.

**Lighting style** (`lighting_style.gd`)

| Group | Controls |
|---|---|
| Environment | A complete `Environment` (sky/background, ambient, tonemap, glow, fog, adjustments). Empty = Garden production. |
| Sun | Colour, energy, angle, shadows on/off, opacity, bias, blur, angular size, orthogonal or PSSM mode, max distance |
| Fill light | Optional second light; by default it lights only the units (like the game's Wilds actor fill) |
| Surfaces | `cel_shading`: units, props and ground get a hard light/shadow edge and no shine (private toon copies of standard materials); `cel_softness` widens the edge |
| Renderer | Directional shadow atlas size, soft-shadow filter quality, MSAA (global renderer settings while selected) |

**Shader style** (`shader_style.gd`)

| Field | Controls |
|---|---|
| `lighting` | Optional lighting style that belongs with this shader |
| `unit_overlay` | Material drawn over every unit and prop (`material_overlay`: rim light, outline, tint) |
| `ground_material` | Replaces the soil material |
| `surface_material` | A spatial `ShaderMaterial` that replaces the standard materials on units, props and ground (private copies, one per original material). The lab fills `material_albedo`, `material_texture`, `material_uv_scale`, `material_uv_offset`, `material_alpha_scissor`, `material_vertex_colour` and `material_emission` from each original and hides them from the panel; every other uniform is shared, and a live change reaches every copy. Unshaded and blended (semi-transparent) materials keep the game material. Wins over a lighting's `cel_shading`. |
| `outline_material` | Drawn after each unit and prop surface (`next_pass`, not the ground) with the same `material_*` uniforms, e.g. an inverted-hull outline. Needs `surface_material`. |
| `pixel_size` | 1–8. Renders the 3D scene at 1/N size and enlarges it with square, unfiltered pixels; the camera snaps to the pixel grid. Adjustable live. |
| `scene_material` | A spatial `ShaderMaterial` drawn over the 3D scene after solid objects and before transparent effects, at the `pixel_size` resolution. It can read `hint_depth_texture` and `hint_screen_texture` (outlines, edge highlights). Set its `render_priority` to -128 so spells draw over it. |
| `eye_material` | A spatial material drawn as glowing eyes. A unit with its own eye mesh (named `Eyes`, like the traveller's) gets it drawn over that mesh; any other unit gets a small pair of spheres on the front of its head (the highest part on its centre line, so a raised arm or hand orb is not taken for it; a skinned head uses the skeleton's highest bone in the rest pose, through a `BoneAttachment3D`). The eyes follow the animation, are added only while the style is shown and removed again on Tab or when the style changes. |
| `post_shader`, `post_parameters` | A `canvas_item` shader over the whole frame (`hint_screen_texture`) and its starting values |
| `spell_shader_style`, `spell_particle_style` | Optional `enemy_style.gd` resources from `developer_arena/enemy_styles/` |

## Presets

A preset is a small JSON file holding a shader, a lighting and shader settings, so you can try combinations, keep the good ones and pass them between people:

- **Save preset** writes the current shader, lighting and every setting in the panel to `developer_arena/look_presets/<name>.json` (lower case, `_` for spaces and symbols); saving under the same name replaces it. Commit the file to share it.
- **Load preset** applies the preset chosen in the Preset dropdown: it selects the preset's shader and lighting, then sets its values over the style file's. **Refresh styles** re-reads the folder.
- **Copy preset** puts the same JSON on the clipboard, to paste into a message; **Paste preset** loads JSON from the clipboard.
- The status line says what was loaded and lists anything skipped: settings the shader does not have, values of the wrong type (a word where a number belongs) and a lighting that does not exist. A preset whose shader is missing, or text that is not a preset, changes nothing.
- Presets are plain data: loading one never creates objects or runs code. Settings edited by a preset still change only the lab's private copies, never the style files.
- Example: `gloomy_thunderstorm.json` (denser, faster fog, red eyes, frequent lightning).

```json
{
	"format": "mystical-garden-look-preset",
	"version": 1,
	"name": "Gloomy thunderstorm",
	"shader": "collaborator:gloomy",
	"lighting": "shader:bundled",
	"settings": {
		"scene": { "fog_density": 0.75, "wind": [1.4, 0.5] },
		"eyes": { "eye_colour": [1.0, 0.32, 0.22, 1.0] },
		"post": { "lightning_interval": 3.5 }
	}
}
```

| Field | Meaning |
|---|---|
| `shader`, `lighting` | Style IDs as `<author>:<stable_id>`. `production:none` is no shader; `production:garden`, `production:wilds` and `shader:bundled` (the shader's own lighting) are the built-in lighting choices. An empty or missing lighting keeps the shader's default. |
| `settings` | One object per panel section: `surface`, `outline`, `overlay`, `ground`, `scene`, `eyes`, `post`, and `pixel_art` (`pixel_size`). Each lists uniform names and values: numbers, `true`/`false`, and arrays for colours (`[r, g, b]` or `[r, g, b, a]`, 0–1) and vectors. Settings left out keep the style file's values, so a hand-written preset can list only what it changes. |

Presets record the settings the panel shows; textures and matrices stay in the style file. To make a preset's values a style's defaults, use **Copy shader settings** and paste the lines into the style file.

### Moonwater

Moonwater is the default grade in the Garden, Wilds and Developer Testing Arena. The Lab's Moonwater preset uses the same shader. Adjust **Night Wash**, **Shadow Depth**, **Halo Radius** and **Glow Amount** in the Lab. Each preview uses its own material. **None (game materials)** and the held **Tab** comparison still show the ungraded scene. The in-game grade runs below the gameplay HUD and keeps the current graphics quality setting.

### Ten shader packs

In Look Lab, choose a pack in the **Preset** dropdown and select **Load**. Press **1** for the gameplay camera, **2** for the close view, or hold **Tab** to compare with the production Garden. Each pack uses the collaborator's existing shader and pairs it with a lighting choice and editable settings.

| Pack | Shader | Look |
|---|---|---|
| Hearthlight | Rim glow | Production Garden materials with a narrow honey-coloured rim on characters and props. |
| Amberfall | Painted dusk | Amber canopy light, long soft shadows and restrained colour bands. |
| Silverwater | Heavy post-processing | Cool moonlight, raised shadows, a light silver haze and no depth blur. |
| Bramble Dusk | Gloomy | Plum ground mist and muted amber eyes for corrupted areas. Lightning is off. |
| Heartbloom | Soft glow and burn | Gentle rose bloom on bright growth and spell highlights under Garden lighting. |
| Fern & Ink | Drawn artwork | Warm paper, green washes and fine umber hatching. |
| Bark & Brass | Cel shaded | Warm wood tones, three bands of light and slim dark outlines. |
| Stillwater | Minimalist | Muted sage flats, cool water and simplified shapes. |
| Dewdrop Grove | Tilt-shift miniature | A sharp centre band with soft scenery at the edges. |
| Moss Mosaic | Retro 16-bit | Mossy shadows and dithered 3× pixels with colour retained on the spell effects. |

### Botanical shader review

Open the [lab scene](../developer_arena/look_lab/look_lab.tscn) with **F6**. Pick a **Preset** and press **Load preset**. Press **Space** to freeze a cast and **H** to hide the panels. Hold **Tab** for the unfiltered Production Garden comparison. To keep another lighting choice, use the **Shader** menu and compare to **None**. Each preset starts with Production Garden light. The shader itself leaves the current light alone.

**December 12 study — Fern Gouache.** The owner subsequently chose [Moonwater](#moonwater) for gameplay. The Heart, roots and beds already share an arched, knotted silhouette. Fine bark grain and high contrast olive ground compete with the broader, smooth facets of the 24 crops and the traveller. Calm those surfaces before changing the models. Let the warm scar, flowers, charge and warning shapes carry the brightest accents.

| Pack | Appearance and trade-off | Live controls |
|---|---|---|
| [Fern Gouache](../developer_arena/look_styles/owner/fern_gouache.tres) | Four overlapping strokes favor the quieter side of each edge. Sage shade, warmer soil and quieter foliage help the crops and the player read together. Watch fine roots at large brush widths. | Brush width, paint mix, fern pigment, shadow wash |
| [Briar Etching](../developer_arena/look_styles/owner/briar_etching.tres) | A printed value scale and shadow-side ink separate pale ring warnings from soil. High ink density also outlines the Orchard canopy and can compete with fine vines. | Line width, ink density, tonal steps, paper warmth |
| [Moonwater](../developer_arena/look_styles/owner/moonwater.tres) | Slate shade and short pools of reflected color around bright accents suit the flooded basin, pale limbs and Nightbloom casts. Dark costumes and bark lose warmth in the Garden. | Night wash, shadow depth, halo radius, glow amount |

**Model observations.** The Heart fissure, Lantern Moss clusters, Nightbloom's violet vines and Bloom's radial petal layers remain recognizable at gameplay scale. Keep the character, harvestable plants and incoming hazards visually separate from the ground. A future material pass could bring the simple nursery joints and the straight-edged basin crossing closer to the bark and rootwood. The lab's two small stand-ins and simplified river are comparison props. The canopy case shows the player disappearing beneath stippled foliage on the Wilds floor. Revisit the foliage cutaway separately. Color grading cannot recover the silhouette behind the leaves.

**Scope and evidence · December 12, 2026**

- Each pack is a single optional screen pass using the [existing post-process owner](../developer_arena/look_lab/look_lab.gd) and [preset folder](../developer_arena/look_presets/). Fern, Briar and Moonwater sample the frame 9, 5 and 9 times per pixel respectively. This is a shader cost estimate only. Check movement, shimmer, fine warnings, HUD layering and frame times on target hardware before any default rollout.
- The first preview could not trace directory-discovered assets. [The Look Lab fixture](../tests/look_lab.gd) now loads all three native styles and presets explicitly, checks their distinct shader IDs and four settings, edits a live slider and resets each style. The Connected preview for that fixture and all 12 resource files selects only `look_lab`. Run `botany-1212-look_lab` passed under disposable storage.
- Godot 4.7.2 GL Compatibility on RTX 5080 at 1100 × 720. Local review folder `PlantReview/ArtDirection` contains the offline `Compare.html` gallery. Run `flora-dcd076ae8b` supplies the seeded cast, close and low views. Run `flora-6c3a052c2b` supplies the three ready bed previews, Outer Grove entry and canopy on seed `1730928004`, plus the four boss fixtures. The staging script applied each actual shader below the HUD with the same camera and paused simulation per set. The game has no new runtime selector.
- Across 30 style comparisons the sampled menu, floor tracker, boss health and hidden corner regions matched Production. The mean horizontal brightness difference between neighboring pixels in the Garden grass sample (x 552–710, y 85–161) fell from 8.95 to 4.26 of 255 with Fern Gouache. This is a local detail check. It cannot establish motion quality or certify every telegraph. No package or multiplayer performance claim.

### Original shader packs

These presets and native Shader entries load sources in [the owner style folder](../developer_arena/look_styles/owner/). Select them through **Preset → Load** or the **Shader** dropdown. Heartwood and Pollen Drift use the production Garden lighting as their preset starting point. The other packs use owner lighting resources. The treatments run in the Lab's GL Compatibility renderer.

| Pack | Treatment |
|---|---|
| Heartwood | Copper-rose highlights and amber midtones on the Garden's original materials. |
| Warden · Bark & Brass | Matte wood stain and narrow polished edges under an amber key light. |
| Ranger · Fernwake | Fern greens and cool shaded paths, with blue river tones and violet effects retained. |
| Weaver · Moonlit Stone | Slate shadows and a silver haze that increases with distance. |
| Reaper · Bramble Dusk | Blackberry ground mist drifts under the briars and thins higher up. |
| Oracle · Sunveil | Pearl and pale gold soften bright highlights. Saturated pigments retain their colour. |
| Rainstone | Damp materials glisten where rain collects, with small animated ripples. |
| Pollen Drift | Golden seeds move at three heights and disappear behind solid scenery. |
| Rootcut | Warm relief contours and fine diagonal cuts in the shade. |
| Understory | Slowly swaying, world-aligned canopy shadows and sun flecks. |

Moonlit Stone, Bramble Dusk, Pollen Drift and Understory use the lab's scene pass before transparent spell effects draw. Bark & Brass and Rainstone preserve albedo, cutout masks and emission through private material copies.

## Making shaders tweakable

The settings panel reads the uniforms of the shader materials in use (surfaces, outline, overlay, ground, scene pass, eyes, post-process; uniforms named `material_*` are filled per original material and hidden) and builds controls automatically; a style with `pixel_size` above 1 also gets a Pixel size control:

| Uniform | Control |
|---|---|
| `float` with `hint_range(min, max[, step])` | Slider |
| `float` / `int` without a range | Number box |
| `bool` | Checkbox |
| `vec3`/`vec4` with `source_color` | Colour picker |
| other `vec2`/`vec3`/`vec4` | One number box per component, stacked |
| `group_uniforms name;` | A heading |

Textures and matrices are not shown; set them in the `.tres`. **Copy shader settings** produces `shader_parameter/<name> = <value>` lines for overlay, ground and scene-pass materials, a `post_parameters = {…}` line for the post-process and `pixel_size = N`, ready to paste into the style file.

Examples in `collaborator/`:

- Lighting `moonlight.tres` and `dusk.tres`.
- Shader `rim_glow.tres` (no lighting of its own).
- Shader `painted_dusk.tres` (brings Dusk lighting, banded post-process with grouped uniforms, Sparse drifting spores spell style).
- Shader `pixel_art.tres` (brings Pixel sun): low-resolution 3D pixel art at `pixel_size` 3 with `pixel_edges.gdshader` as its scene pass — one-pixel darker outlines where an object stands in front of something farther away, and one-pixel highlights on convex creases. Both come from the depth buffer only (normals are rebuilt from depth), so they work in GL Compatibility. Tune outline darkness, gap and tint, highlight brightness, crease sharpness and which side creases catch the light.
- Shaders `retro_8bit.tres` (brings 8-bit flat light) and `retro_16bit.tres` (brings 16-bit golden hour): two presets of `retro.gdshader` with `pixel_edges.gdshader` outlines. Details below.
- Shader `cel_shaded.tres` (brings Cel key light): toon shading through `cel_surface.gdshader` and ink outlines through `cel_outline.gdshader`. Details below.
- Shader `ascii.tres` (brings Stage contrast): `ascii.gdshader`, a post-process, so spells and everything on screen become characters. Details below.
- Shader `drawn_artwork.tres` (brings Sketchbook light): an ink-and-wash illustration from `drawn_surface.gdshader`, `drawn_outline.gdshader` and `drawn_paper.gdshader`. Details below.
- Shader `minimalist.tres` (brings Minimal daylight): flat design through `minimal_surface.gdshader`. Details below.
- Shader `heavy_post.tres` (brings Cinematic): smoothed surfaces (`heavy_surface.gdshader`), a depth pass (`heavy_depth.gdshader`) and a cinematic post-process (`heavy_post.gdshader`). Details below.
- Shader `soft_burn.tres` (brings Sunlit haze): `heavy_surface.gdshader` with much stronger smoothing, plus the `glow_burn.gdshader` post-process. Details below.
- Shader `gloomy.tres` (brings Gloom): dark, drained surfaces (`gloom_surface.gdshader`), ground fog (`gloom_fog.gdshader`), glowing eyes (`gloom_eyes.gdshader`) and a grim grade with lightning (`gloom_grade.gdshader`). Details below.
- Shader `tilt_shift.tres` (brings Miniature daylight): `heavy_surface.gdshader` with a satin gloss, a tilted-focus depth pass (`tilt_shift_focus.gdshader`) and a toy-colour grade (`tilt_shift_grade.gdshader`). Details below.

### Lighting tuned for each shader

Each of these shaders selects its own lighting, and every one is also listed on its own in the Lighting dropdown, so any shader can be tried under any of them.

| Lighting | Made for | Design |
|---|---|---|
| Pixel sun (`pixel_sun.tres`) | Pixel art | Warm low sun, hard shadows, cool flat ambient, cel shading, MSAA off, so each surface is one lit or one shaded colour. |
| Stage contrast (`stage_contrast.tres`) | ASCII | Dim ground with a near-black background, plus a strong fill on the units only, shining from the camera. Units become dense, bright characters against sparse dark ground; hard shadows give clean edge characters. |
| Cel key light (`cel_key.tres`) | Cel shaded | One warm key light from the side, so every unit has a clear lit side and shade side; cool flat ambient for the shade; no fill, which would add a second band edge; hard, detailed shadows; 4× MSAA for smooth ink outlines. |
| 8-bit flat light (`flat_8bit.tres`) | Retro 8-bit | Bright flat light from almost straight above, so surfaces settle on one or two palette colours instead of dithered gradients. Hard cel shading and small dark drop shadows, like sprite shadows. |
| Sketchbook light (`sketchbook.tres`) | Drawn artwork | One bright neutral sun from the upper left of the picture (the illustrator's convention), so shadows fall down and to the right as clean hatched shapes; paper-coloured background and ambient; no fill, which would wash out the hatching; crisp shadows; 4× MSAA for smooth ink lines. |
| Minimal daylight (`minimal_daylight.tres`) | Minimalist | Two colours of light: a soft lavender ambient sets every shade and shadow tone, and a warm sun from the front left of the picture lights one face of each shape, so forms split into clean warm and cool planes. Flat hard shadows, a plain pale background, no fill, 4× MSAA for crisp edges. |
| Cinematic (`cinematic.tres`) | Heavy post-processing | A strong, warm, low key light from the side with long shadows; a cool teal ambient for the shade; a teal rim light on the units only, from the opposite side, so they separate from the ground (the teal-and-orange film look); filmic tonemapping at raised exposure; high soft-shadow quality. |
| Sunlit haze (`sunlit_haze.tres`) | Soft glow and burn | A bright, high-key, warm afternoon: a strong sun from behind the scene lights the tops and far edges of everything, giving the burn and bloom plenty of light colours; a warm apricot ambient keeps shade light; a warm fill on the units from the camera side; very soft, blurred shadows at 75% opacity; linear tonemapping so highlights can clip. |
| Gloom (`gloom.tres`) | Gloomy | A dim, cold, low light through overcast, raking across the ground so shapes throw long, fully dark shadows; a weak grey-green ambient keeps shade murky; no fill, so units sink into the dark and their eyes do the work; a nearly black background; filmic tonemapping. |
| Miniature daylight (`miniature_daylight.tres`) | Tilt-shift miniature | The clear midday sun of a model photographed outdoors: a bright, slightly warm sun from high on the left throws short, crisp shadows that pin every object to the ground; a blue sky ambient keeps shade colourful; no fill, so shapes stay solid; filmic tonemapping. |
| 16-bit golden hour (`golden_16bit.tres`) | Retro 16-bit | Low warm sun with long, slightly soft shadows (the light dither turns their edges into patterns), a colourful sky ambient, and a cool violet rim on the units for two-tone sprite shading. |

The units-only fill (Stage contrast, 16-bit golden hour, Moonlight and Production · Wilds) reaches every mesh under a unit: the cast puts each unit's meshes, not only its root node, on render layer 20.

### Retro 8-bit and 16-bit

Both render at low resolution (`pixel_size`), add one-pixel outlines through the pixel-art scene pass, and reduce colours in `retro.gdshader`:

| Preset | Pixels | Colours | Dither | Outlines |
|---|---|---|---|---|
| 8-bit | 4× | 4 levels per channel (64 colours) | strong | hard black, no highlights |
| 16-bit | 3× | 8 levels per channel (512 colours) | light | tinted, soft highlights |

| Group | Settings |
|---|---|
| Colour | `colours_per_channel` (2–32), `saturation`, `contrast`, `brightness` |
| Dithering | toggle and `dither_strength`: a fixed 4×4 ordered (Bayer) pattern on the enlarged pixels turns gradients into checkered steps |
| Shade ramp | toggle, `ramp_shades`, `ramp_dark`, `ramp_light`: every colour becomes one of a few shades between two colours (a monochrome handheld look) |
| Screen | `scanlines` toggle, `scanline_strength`, `scanline_width`: darkens the bottom of each enlarged pixel row |

The lab sets the hidden `lab_pixel_size` uniform on post-process and scene-pass materials to the current pixel size, so the dither pattern and scanlines stay aligned when Pixel size changes. Uniforms named `lab_*` are not shown in the panel.

### Cel shaded

Cel (toon) shading replaces smooth light falloff with a few flat bands, the look of hand-painted animation cels. It uses a custom `light()` function, so every light in the selected lighting (sun, fill) is banded.

| Group | Settings |
|---|---|
| Light bands | `bands` (1 = one light/shadow edge, up to 5 steps), `band_softness` (0 = hard line), `light_offset` (moves the light/shadow edge), `hard_shadows` (received shadows get the same hard edge), `light_strength` |
| Shade | `scene_ambient` (how much of the lighting's ambient light remains), `shade_colour` and `shade_strength` (a flat tinted shade, visible on the dark side) |
| Highlight | `specular` toggle, `specular_size`, `specular_strength`: a hard-edged highlight spot |
| Rim | `rim` toggle, `rim_width`, `rim_strength`: a bright edge along silhouettes on the lit side |
| Colour | `saturation` |
| Outline | `show_outline`, `outline_width` (screen pixels, constant at any zoom), `outline_colour`, `surface_tint` (0 = outline colour, 1 = darkened surface colour) |

The outline draws each mesh again inside out and pushed outward along its normals ("inverted hull"); meshes with hard split edges can show small gaps at their corners. Cut-out leaves keep their shape. The ground gets cel lighting but no outline.

### Drawn artwork

An ink-and-wash illustration: tone is drawn with pen strokes rather than shaded smoothly, and everything sits on paper. Three parts work together:

| Part | Group | Settings |
|---|---|---|
| Surfaces | Wash | `paper_colour`; `wash_lightness` (how far colours are lightened toward the paper); `texture_detail` (0 paints each surface as one flat wash of its texture's average colour, 1 keeps the full texture); `saturation`; `granulation` and `granulation_scale` (grainy pigment fixed to the surface, so it moves with the units); `edge_pooling` (darker pigment where a surface turns away) |
| | Tone | `light_strength`; `shade_value` (wash brightness in shade, kept high so the strokes carry the shade); `shadow_tone` (how dark cast shadows are); `light_offset`; `scene_ambient` |
| | Hatching | `hatching` toggle; `hatch_threshold` (shade gets hatching) and `cross_threshold` (deep shade gets crossed strokes); `hatch_spacing` and `hatch_width` in screen pixels (strokes thicken as the tone darkens); `hatch_angle` and `cross_angle`; `stroke_wobble`, `stroke_length` and `stroke_gaps` (wobbly separate strokes that taper at the ends); `ink_strength`; `boil_fps` (0 keeps the strokes still) |
| Outline | Ink line | `show_outline`; `line_width`; `width_variation` and `variation_scale` (the line swells and thins along the shape like a brush); `line_offset` (the line sits slightly off the shape, like a quick sketch); `boil_fps` (redraws the line a few times a second, as in hand-drawn animation; 0 = still); `ink_colour`; `surface_tint` |
| Post-process | Paper | `paper_texture` and `grain_size` (grain and sparse slanted fibres); `bare_paper` (the brightest areas become bare paper); `vignette` |
| | Wobble | `wobble_amount`, `wobble_size`, `boil_fps`: the whole frame drifts by a pixel or so, so no line is perfectly straight |
| | Pencil | `pencil_edges` toggle with `pencil_threshold` and `pencil_strength`: pencil lines wherever brightness changes sharply, spells included |
| | Colour | `saturation`, `contrast` |

The strokes are laid out on the screen, like pen lines on a page, so they stay still while a unit walks through them. Each light adds its own wash, so it looks best under Sketchbook light. A lighting with a fill light brightens the shade and fades the hatching.

### Minimalist

Flat design: every surface is one flat colour, shapes read as clean geometric planes, and the whole scene shares one soft palette. It uses only a surface shader: no outline, post-process or scene pass.

| Group | Settings |
|---|---|
| Colour | `texture_detail` (0 paints each surface in its texture's average colour); `key_colour` and `harmony` (lean every hue toward one key colour, keeping its brightness); `pastel` (lift toward white); `saturation`; `value_steps` (round brightness to a few steps so near-identical colours merge; 0 = off) |
| Shape | `faceted` (shade each polygon flat); `tones` (1–3 hard-edged lit tones); `light_offset`; `light_strength`; `scene_ambient` (how much of the lighting's ambient, the shade colour, reaches surfaces); `shadow_strength` (0 removes cast shadows); `glow` (emissive parts keep their light) |

The shade colour is the lighting style's ambient light, so changing lighting recolours every shadow. Under Production · Garden it gives a pale sand palette; under Minimal daylight, warm and lavender planes.

### Heavy post-processing

A cinematic look built mostly in post-processing. Surfaces keep ordinary, physically based lighting, so every lighting style works as usual.

| Part | Group | Settings |
|---|---|---|
| Surfaces | Texture smoothing | `texture_smoothing` (samples textures this many mip levels blurrier; 1 = half the detail, 0 = as in the game); `speckle_fill` (lifts fine dark speckle toward the average colour). Cut-outs keep their sharp edge. |
| | Surface | `roughness`, `specular`, `sheen` and `sheen_tint` (soft light along silhouettes), `glow_boost` (emissive parts glow harder for the bloom) |
| Scene pass | Depth of field | `depth_of_field` toggle; `autofocus` (focus on whatever is at the centre of the screen) or `focus_distance`; `focus_range` (metres either side that stay sharp); `blur_falloff`; `max_blur` (pixels). On this high camera it reads as a tilt-shift lens. Sharp objects do not bleed into blurred background. |
| | Haze | `haze` toggle, `haze_colour`, `haze_start` (metres beyond the focus), `haze_density`, `haze_max` |
| Post-process | Bloom | toggle, `bloom_threshold`, `bloom_intensity`, `bloom_radius` (pixels), `bloom_tint` |
| | Grade | `exposure`, `contrast`, `saturation`, `shadow_tint` and `highlight_tint` with `split_toning` (cool shadows, warm highlights; 0.5 grey is neutral), `black_lift` (a faded film print) |
| | Lens | `chromatic_aberration` (colour fringes toward the corners), `lens_distortion` (barrel; negative pinches), `vignette`, `vignette_size` |
| | Film | `grain`, `grain_size`, `letterbox` toggle with `letterbox_size` |

The depth pass runs before spell effects, so spells stay sharp; the post-process covers everything, so spells bloom.

### Soft glow and burn

A dreamy, overexposed look in two steps of colour smoothing, with glow and burnt highlights:

- **Surfaces** reuse `heavy_surface.gdshader` with `texture_smoothing` 3.5 and `speckle_fill` 0.75, so textures become soft colour fields; its settings are listed above.
- **Post-process** (`glow_burn.gdshader`), over the whole frame including spells:

| Group | Settings |
|---|---|
| Colour smoothing | toggle; `smoothing_radius` and `smoothing_spread` (patch size). An edge-preserving (Kuwahara) filter: each pixel takes the average colour of whichever neighbouring quarter varies least, so detail melts into painterly patches while silhouettes stay crisp. Radius 6 is the heaviest setting. |
| Bloom | toggle, `bloom_threshold`, `bloom_intensity`, `bloom_radius`, `bloom_tint` |
| Burn | `highlight_burn` toggle with `burn_threshold`, `burn_strength`, `burn_colour` and `blowout`: lighter colours run hot through the burn colour into blown-out white, like overexposed film. `edge_burn` toggle with `edge_burn_strength` and `edge_burn_colour`: darker, warm print edges, as if burnt in the darkroom. |
| Grade | `exposure`, `saturation`, `warmth` |

### Gloomy

Heavy fog, deep shadows and glowing eyes:

| Part | Group | Settings |
|---|---|---|
| Surfaces | Colour | `colour_drain` (1 = grey), `chill` and `chill_strength` (a cold tint), `grime` (darkens surface colours) |
| | Shadows | `light_falloff` (higher = light drops into shade more steeply), `light_strength`, `shadow_depth` (1 = cast shadows fully dark), `scene_ambient` (how much of the lighting's ambient reaches surfaces), `edge_light` (a faint cold rim so dark shapes still read) |
| | Glow | `glow_boost` (glowing parts burn through the dark) |
| Scene pass | Ground fog | toggle, `fog_colour`, `fog_height` (metres), `fog_density` (at the ground), `distance_fog` and `fog_start` (extra fog with distance from the camera). The fog lies in a layer over the ground: each pixel's world position is rebuilt from the depth buffer. |
| | Wisps | `wisp_strength` (0 = an even layer), `wisp_size` (metres), `wind` (drift in metres per second along x and z) |
| Eyes | Eyes | `eye_colour`, `eye_glow`, `pulse` and `pulse_speed` (each unit's eyes pulse slowly, out of step with the others). Unshaded and drawn after the fog, so they shine through it. |
| Post-process | Grade | `saturation`, `contrast`, `crush_blacks`, `shadow_tint` and `highlight_tint` with `tint_strength`, `exposure` |
| | Glow | toggle, `glow_threshold`, `glow_intensity`, `glow_radius`: bloom on bright parts only, so eyes and spells halo |
| | Darkness | `vignette`, `vignette_size`, `grain` |
| | Lightning | toggle, `lightning_interval` (seconds), `lightning_strength`, `lightning_colour`: an occasional double flicker over the whole frame |

### Tilt-shift miniature

The world as a tabletop model. A tilt-shift lens tilts its plane of focus; tilted against a scene seen from above, only a thin band stays sharp and everything nearer or farther blurs quickly, which the eye reads as something tiny photographed up close.

| Part | Group | Settings |
|---|---|---|
| Surfaces | | Reuses `heavy_surface.gdshader` (settings listed above) with `texture_smoothing` 1.5 and a satin, painted-plastic gloss (`roughness` 0.62, `specular` 0.35). |
| Scene pass | Focus | `tilt_shift` toggle; `autofocus` (focus on whatever is at `focus_height`) or `focus_distance`; `focus_height` (where the sharp band crosses the screen, 0 = bottom, 1 = top); `tilt` (degrees: positive narrows the band, the miniature look; 0 is an ordinary lens; negative widens it); `focus_depth` (metres either side of the plane that stay sharp) |
| | Blur | `blur_falloff` (metres to full blur), `max_blur` (pixels), `bokeh` and `bokeh_threshold` (bright points swell into soft discs) |
| | Preview | `show_focus_band` tints the sharp band so its position and width are easy to see |
| Post-process | Toy colour | `saturation`, `vibrance` (raises weak colours more than strong ones), `contrast`, `exposure`, `warmth`, `highlight_lift` |
| | Lens | `vignette`, `vignette_size` |

Each pixel's position is rebuilt from the depth buffer and blurred by its distance from the tilted plane, so an upright unit in the band stays sharp along its height and sharp objects do not bleed into the blur. The pass runs before spell effects, so spells stay sharp everywhere.

### ASCII

- **Character set and cell.** The glyph table covers all 128 ASCII codes. Codes 0–31 and 127 are non-printing control codes and stay blank; the 95 printable characters (space to `~`) each have a distinct 3×5-pixel glyph in a 4×6-pixel cell, the smallest standard cell that holds the whole printable set. The glyphs are drawn as text in `ascii_font.py` next to the shader; run it to print the packed table for the shader. `tests/look_lab.gd` checks the table.
- **Choosing characters.** Each cell samples the 15 glyph pixels under it and picks the character whose ink best matches the bright and dark parts (shape and density at once), after `exposure` and `contrast`.
- **Character scale** (1–6): screen pixels per glyph pixel. 1 is the finest (4×6 screen pixels per character); zoom into a capture to read the characters.
- **Layers** (1–3): extra character grids shifted by a fraction of a cell (`layer_spread`), drawn over the first at `layer_opacity`, so overlapping characters recover detail a single coarse grid loses.
- **Edge detection** toggle: cells on a strong brightness edge (`edge_threshold`) use `-`, `|`, `/` or `\` along the edge instead, optionally tinted (`edge_colour_mix`, `edge_colour`). It works from brightness only (a post-process cannot read depth).
- **Cell background** toggle with `background_opacity`: shades each cell's background with the cell's average colour over `paper_colour`.
- **Colour.** `scene_colours` uses each cell's colour (× `ink_brightness`); turned off, characters use `ink_colour`.
- Each pixel compares all 94 visible characters per layer. Three layers at scale 1 are the heaviest setting.

## Renderer limits

The project uses **GL Compatibility** (`project.godot`). SSAO, SSIL, SSR, SDFGI, VoxelGI and volumetric fog are Forward+ features and do not render here. To preview under Forward+ without changing the project, add `--rendering-method forward_plus` to the command above. Switching the game's renderer is a separate, shared decision.

The lab keeps one environment copy per lighting until Refresh: replacing a sky on every switch leaks its radiance textures in GL Compatibility.

The 3D scene always renders through a `SubViewport` (in the scene's shared world) shown by a `SubViewportContainer`; pixel art sets its `stretch_shrink`. MSAA from a lighting style applies to that viewport. Pixel art in the game itself would need the same arrangement in the game's camera setup — a separate decision.

## Validation

- System `look_lab`, asset rules `developer_arena/look_styles/**` and `developer_arena/look_presets/**`, and unit suite `look_lab` are registered in `tools/test_map.json`. New style files in the author folders and new presets need no map edit; a new script outside them does.
- `tests/look_lab.gd` checks discovery and author isolation in disposable storage, the seeded cast and random casts, the backdrop scenery (river, banks and trees placed clear of the arena and water, flowing ripples, looks reaching the river through private copies), the screen-sized UI (UI size, collapsing panels and notes), independent lighting and shader selection, bundled lighting, live settings (private copies, survive lighting changes, copy, reset), presets (save, list, load, paste; partial presets, skipped names and types, unusable text, broken files, the committed examples, safe file names; in a disposable folder), pixel art (pixel size, scene-pass copy, cel shading on private copies only, camera snapping, live pixel size), the ASCII glyph table and toggles, cel surfaces (per-material copies, outlines, live settings reaching every copy, precedence over a lighting's cel option), the retro presets and their pixel-size alignment, Tab comparison, the Production restore, and that no saves are created.
- `tests/support/look_lab_render.gd` is manual visual evidence (windowed; `MYSTICAL_LOOK_LAB_CAPTURE_ROOT` and an APPDATA under `.godot/vd/`): each lighting with no shader, each shader with its default and another lighting, live tweaks, pixel art under production lighting and ASCII at character scale 1.
