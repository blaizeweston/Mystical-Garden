extends Resource
## One shader option for the Look Lab's Shader dropdown. Save a .tres of this
## script under developer_arena/look_styles/<author>/ and press Refresh; no
## registry edit is needed. Leave `lighting` empty for a shader that works
## with any lighting, or point it at a lighting_style.gd resource that the lab
## selects together with this shader (it can still be swapped afterwards).
## Every uniform of the shaders used here appears in the lab's Shader
## settings panel for live tweaking.
const Lighting=preload("res://developer_arena/look_lab/lighting_style.gd")
const EnemyStyle=preload("res://developer_arena/enemy_style.gd")
const ID_PATTERN:="^[a-z0-9][a-z0-9_-]{0,47}$"

@export var author_namespace:String=""
@export var stable_id:String=""
@export var display_name:String=""
@export_multiline var notes:String=""
## Optional lighting_style.gd resource that belongs with this shader.
@export var lighting:Resource

@export_group("Materials")
## Drawn on top of every unit and prop (GeometryInstance3D.material_overlay),
## for rim light, outlines or tints. Shared game materials are never edited.
@export var unit_overlay:Material
## Replaces the lab's ground material.
@export var ground_material:Material

@export_group("Post-process")
## Full-screen canvas_item shader. Read the frame with
## `uniform sampler2D screen_texture : hint_screen_texture;`.
@export var post_shader:Shader
@export var post_parameters:Dictionary={}

@export_group("Surface shading")
## A spatial ShaderMaterial that replaces the standard materials on units,
## props and ground (private copies; the game's materials are never edited).
## The lab fills these uniforms from each original material, and hides them
## from the settings panel: material_albedo (vec4), material_texture
## (sampler2D), material_uv_scale, material_uv_offset (vec3),
## material_alpha_scissor (float, 0 = off), material_vertex_colour (bool),
## material_emission (vec3). Every other uniform is shared and adjustable.
@export var surface_material:Material
## Drawn after each unit and prop surface (next_pass), e.g. an inverted-hull
## outline. Receives the same material_* uniforms. Needs surface_material.
@export var outline_material:Material

@export_group("Pixel art")
## Renders the 3D scene at 1/pixel_size resolution and enlarges it with
## square, unfiltered pixels. The camera snaps to the pixel grid so still
## scenery does not shimmer. 1 = full resolution.
@export_range(1,8) var pixel_size:int=1
## A spatial shader drawn over the 3D scene after solid objects and before
## transparent effects (spells stay on top). It can read the depth buffer
## (`hint_depth_texture`) and the solid colour (`hint_screen_texture`), so it
## suits outlines and edge highlights. It runs at the pixel_size resolution.
@export var scene_material:Material

@export_group("Eyes")
## Optional glowing eyes: a spatial material drawn over units' own eye meshes,
## and on a small pair of eyes added to the front of units without any.
## Shown in the settings panel under Eyes.
@export var eye_material:Material

@export_group("Nightbloom spells")
## Optional enemy_style.gd resources (shader and particle layers).
@export var spell_shader_style:Resource
@export var spell_particle_style:Resource

func key()->String:return author_namespace+":"+stable_id

## Empty when usable, otherwise a short reason.
func issue(folder_name:String)->String:
	var allowed:=RegEx.create_from_string(ID_PATTERN)
	if author_namespace!=folder_name:return "author_namespace must equal its folder name"
	if allowed.search(author_namespace)==null or allowed.search(stable_id)==null:return "namespace and stable_id use lowercase a-z, digits, _ and -"
	if display_name.strip_edges().is_empty() or display_name.length()>80:return "display_name needs 1-80 characters"
	if lighting!=null:
		if lighting.get_script()!=Lighting:return "lighting must be a lighting_style.gd resource"
		var reason:String=lighting.issue(lighting.author_namespace)
		if not reason.is_empty():return "bundled lighting: "+reason
	for material in [unit_overlay,ground_material,eye_material]:
		if material!=null and not (material is BaseMaterial3D or (material is ShaderMaterial and material.shader!=null and material.shader.get_mode()==Shader.MODE_SPATIAL)):return "materials must be spatial"
	if post_shader!=null and post_shader.get_mode()!=Shader.MODE_CANVAS_ITEM:return "post_shader must be a canvas_item shader"
	if pixel_size<1 or pixel_size>8:return "pixel_size must be 1-8"
	for pair in [[scene_material,"scene_material"],[surface_material,"surface_material"],[outline_material,"outline_material"]]:
		var material:Material=pair[0]
		if material!=null and not (material is ShaderMaterial and material.shader!=null and material.shader.get_mode()==Shader.MODE_SPATIAL):return pair[1]+" must be a spatial ShaderMaterial"
	if outline_material!=null and surface_material==null:return "outline_material needs surface_material"
	for name in post_parameters:
		if not name is String and not name is StringName:return "post_parameters keys must be uniform names"
	for pair in [[spell_shader_style,"shader"],[spell_particle_style,"particle"]]:
		var style:Resource=pair[0]
		if style==null:continue
		if style.get_script()!=EnemyStyle or style.layer!=pair[1] or not style.valid(style.author_namespace):return "spell styles must be valid enemy styles of the matching layer"
	return ""

func spell_values()->Array:
	return [spell_shader_style.values() if spell_shader_style!=null else {},spell_particle_style.values() if spell_particle_style!=null else {}]
