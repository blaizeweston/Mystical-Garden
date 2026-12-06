# Look Lab — comparing lighting and shaders

A standalone developer scene for trying visual overhaul options on a live, moving scene. **Lighting** (environment, sun, fill, shadow quality) and **Shader** (unit overlay, ground, post-process, spell styles) are chosen from separate dropdowns, and the selected shader's uniforms can be tweaked live. It is presentation-only: no encounters, damage, saves, networking or shared simulation.

## Open it

Open `res://developer_arena/look_lab/look_lab.tscn` in the Godot editor and press **F6** (Run Current Scene). No menu leads to it. From a terminal:

```powershell
& 'C:/Users/Josiah/Documents/Godot/Godot_v4.7.2-stable_win64_console.exe' --path . res://developer_arena/look_lab/look_lab.tscn
```

The scene contains the authored Nightbloom (wanders, faces the traveller and casts at random: charge, release, flight, landing burst), a walking traveller, Blightbell and Hookthief stand-ins and four scenery props on the Garden soil tile. The cast uses a fixed seed, so a given moment always looks the same.

| Control | Action |
|---|---|
| Lighting dropdown, **Z / X** | Switch lighting |
| Shader dropdown, **Q / E** | Switch shader |
| Shader settings panel (right) | Live sliders, checkboxes, colour pickers and number boxes for the selected shader |
| Reset / Copy shader settings | Restore the style file's values / copy the current values as `.tres` lines |
| hold **Tab** | Show the game look (Production · Garden, no shader) while held |
| **Space** / **.** | Pause / step one frame |
| **1–3**, Camera dropdown | Gameplay camera (16.5 m, game angle), close on Nightbloom, low angle |
| **R**, Refresh styles | Re-scan style files after saving (resets live shader settings) |
| **H** | Hide the panels |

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
| Renderer | Directional shadow atlas size, soft-shadow filter quality, MSAA (global renderer settings while selected) |

**Shader style** (`shader_style.gd`)

| Field | Controls |
|---|---|
| `lighting` | Optional lighting style that belongs with this shader |
| `unit_overlay` | Material drawn over every unit and prop (`material_overlay`: rim light, outline, tint) |
| `ground_material` | Replaces the soil material |
| `post_shader`, `post_parameters` | A `canvas_item` shader over the whole frame (`hint_screen_texture`) and its starting values |
| `spell_shader_style`, `spell_particle_style` | Optional `enemy_style.gd` resources from `developer_arena/enemy_styles/` |

## Making shaders tweakable

The settings panel reads the uniforms of the shader materials in use (overlay, ground, post-process) and builds controls automatically:

| Uniform | Control |
|---|---|
| `float` with `hint_range(min, max[, step])` | Slider |
| `float` / `int` without a range | Number box |
| `bool` | Checkbox |
| `vec3`/`vec4` with `source_color` | Colour picker |
| other `vec2`/`vec3`/`vec4` | One number box per component |
| `group_uniforms name;` | A heading |

Textures and matrices are not shown; set them in the `.tres`. **Copy shader settings** produces `shader_parameter/<name> = <value>` lines for overlay and ground materials and a `post_parameters = {…}` line for the post-process, ready to paste into the style file.

Examples in `collaborator/`: lighting `moonlight.tres` and `dusk.tres`; shaders `rim_glow.tres` (no lighting of its own) and `painted_dusk.tres` (brings Dusk lighting, banded post-process with grouped uniforms, Sparse drifting spores spell style).

## Renderer limits

The project uses **GL Compatibility** (`project.godot`). SSAO, SSIL, SSR, SDFGI, VoxelGI and volumetric fog are Forward+ features and do not render here. To preview under Forward+ without changing the project, add `--rendering-method forward_plus` to the command above. Switching the game's renderer is a separate, shared decision.

The lab keeps one environment copy per lighting until Refresh: replacing a sky on every switch leaks its radiance textures in GL Compatibility.

## Validation

- System `look_lab`, asset rule `developer_arena/look_styles/**` and unit suite `look_lab` are registered in `tools/test_map.json`. New style files in the author folders need no map edit; a new script outside them does.
- `tests/look_lab.gd` checks discovery and author isolation in disposable storage, the seeded cast and random casts, independent lighting and shader selection, bundled lighting, live settings (private copies, survive lighting changes, copy, reset), Tab comparison, the Production restore, and that no saves are created.
- `tests/support/look_lab_render.gd` is manual visual evidence (windowed; `MYSTICAL_LOOK_LAB_CAPTURE_ROOT` and an APPDATA under `.godot/vd/`): each lighting with no shader, each shader with its default and another lighting, and one live tweak.
