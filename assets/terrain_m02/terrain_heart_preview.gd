extends Node3D
## Presents the editable Heart sculpt and retains the M06B meshes for comparison.
const BARK_SHADER = preload("res://assets/terrain_m02/heart_bark.gdshader")
const SCULPT = preload("res://assets/terrain_m02/garden_heart.glb")
const Meshes = preload("res://assets/terrain_m02/terrain_root_mesh.gd")
const Shape = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const STAGES = preload("res://heart_catalog.gd").STAGES
const ASSETS := ["dormant","awakening","rejuvenation","verdant","lifegiver","great_canopy","cathedral","worldheart"]
const Scar=preload("res://assets/heart/scar/scar_art.gd")
var ambient_values := {}
var ambient_motion := true
const COLORS := ["651528","a82c2d","bf442e","ca562f","da7130","e5923c","efab4e","ffbf56"]
var trunk_opacity := 1.0
var canopy_opacity := 1.0
# Hold at most the next imported scene in advance of a milestone.
var _loading_stage := -1
var _prepared_stage := -1
var _prepared: PackedScene
var _displayed := -1
var _outgoing := -1
var _mix := 1.0
const HEIGHTS := [1.67, 2.24, 3.07, 4.12, 4.75]
const ROOT_REACH := [2.1, 2.45, 2.86, 3.16, 3.40]
const CROWNS := [0, 0, 3, 7, 10]
const BARK := Color("#342720")
const GRAIN := Color("#846046")
const MOSS := Color("#666744")
const LEAF := Color("#4b5232")
const CORE := Color("#d23735")
const RESEARCH_HEIGHT_PER_UNLOCK := 0.018
const RESEARCH_WIDTH_PER_UNLOCK := 0.008
const MATURE_SCULPT_GROWTH := 22 # Preserve the previously reserved mature footprint across catalog revisions.
const BUILD_BASE_HEIGHT_M := 0.35 # Ground-level trunk/roots; overhead branches do not reserve land.
const Growth = preload("res://heart_growth_visuals.gd")
const Research = preload("res://heart_catalog.gd")
static var _maximum_base_outline := PackedVector2Array()

var stage := 0
var models: Array[MeshInstance3D] = []
var sculpted: Node3D
var sculpt_models: Array[MeshInstance3D] = []
var ambient_fissure := ShaderMaterial.new()
var sculpt_bark: ShaderMaterial # Shared bark shader for the modular root network.
var use_sculpt := false
var pulse: OmniLight3D
var transition: Tween
var fissures: Array[StandardMaterial3D] = []
var sculpt_only := false # Active Garden; old comparison meshes are never constructed.
var _research_growth := 0.0

func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.91
	var crystal := StandardMaterial3D.new()
	crystal.vertex_color_use_as_albedo = true
	crystal.cull_mode = BaseMaterial3D.CULL_DISABLED
	crystal.roughness = 0.54
	crystal.emission_enabled = true
	crystal.emission = Color("#b81e31")
	crystal.emission_energy_multiplier = 0.29
	for index in (0 if sculpt_only else HEIGHTS.size()):
		var model := MeshInstance3D.new()
		model.name = "HeartStage%d" % index
		model.mesh = _form(mini(index,4))
		model.set_surface_override_material(0, material)
		model.set_surface_override_material(1, crystal)
		add_child(model)
		models.append(model)
	pulse = OmniLight3D.new()
	pulse.light_color = Color("#ff5938")
	pulse.omni_range = 2.4
	pulse.omni_attenuation = 1.3
	add_child(pulse)
	if sculpt_only:
		set_sculpt(true)
	else:
		show_stage(0, false)

func set_research_growth(completed: float) -> void:
	if is_equal_approx(_research_growth, completed):
		return
	_research_growth = maxf(0.0, completed)

static func research_scale(completed: float) -> Vector3:
	completed = clampf(completed,0.0,MATURE_SCULPT_GROWTH)
	return Vector3(1.0 + completed * RESEARCH_WIDTH_PER_UNLOCK,
		1.0 + completed * RESEARCH_HEIGHT_PER_UNLOCK, 1.0 + completed * RESEARCH_WIDTH_PER_UNLOCK)

static func maximum_base_outline() -> PackedVector2Array:
	# Reserve the actual base at maximum research growth, excluding both buried
	# geometry and the canopy. Cache once; placement previews only copy the outline.
	if _maximum_base_outline.is_empty():
		var source := SCULPT.instantiate() as Node3D
		var model := source.get_node("HeartStage5") as MeshInstance3D
		model.position = Vector3.ZERO
		model.scale = research_scale(MATURE_SCULPT_GROWTH)
		var pose := source.transform * model.transform
		_maximum_base_outline = Geometry2D.convex_hull(Shape.project_height_band(model.mesh.get_faces(), pose, 0.0, BUILD_BASE_HEIGHT_M))
		if _maximum_base_outline[0] == _maximum_base_outline[-1]:
			_maximum_base_outline.remove_at(_maximum_base_outline.size() - 1)
		source.free()
	return _maximum_base_outline.duplicate()

func set_sculpt(enabled: bool) -> void:
	if sculpt_only and not enabled:
		return # The live Garden has no alternate Heart geometry to fall back to.
	if use_sculpt == enabled:
		return
	if enabled and sculpted == null:
		ambient_fissure.shader = Scar.CREST
		preload("res://assets/terrain_m02/garden_ambient.gd").configure(ambient_fissure,"heart",{})
		sculpt_bark = ShaderMaterial.new()
		sculpt_bark.shader = BARK_SHADER
		sculpted = Node3D.new()
		add_child(sculpted)
		for index in STAGES.size():
			var holder := MeshInstance3D.new()
			holder.name = "HeartStage%d" % (index+1)
			sculpted.add_child(holder)
			holder.hide()
			sculpt_models.append(holder)
	use_sculpt = enabled
	sculpted.visible = enabled
	show_stage(stage, false)

func _asset_path(index: int) -> String:
	return "res://assets/heart/%s.glb" % ASSETS[index]

func _process(_delta: float) -> void:
	if not use_sculpt:
		set_process(false)
		return
	if _loading_stage >= 0:
		var path := _asset_path(_loading_stage)
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var scene := ResourceLoader.load_threaded_get(path) as PackedScene
			if _loading_stage == stage + 1:
				_prepared = scene
				_prepared_stage = _loading_stage
		_loading_stage = -1
	var next := stage + 1
	if next < ASSETS.size() and _prepared_stage != next:
		_prepared = null
		_prepared_stage = -1
		if ResourceLoader.load_threaded_request(_asset_path(next),"PackedScene") == OK:
			_loading_stage = next
			return
	set_process(false)

func _exit_tree() -> void:
	if _loading_stage >= 0:
		ResourceLoader.load_threaded_get(_asset_path(_loading_stage))

func _load_stage(index: int) -> void:
	var holder := sculpt_models[index]
	if holder.mesh != null: return
	var scene: PackedScene
	if index == _prepared_stage:
		scene = _prepared
	elif index == _loading_stage:
		scene = ResourceLoader.load_threaded_get(_asset_path(index)) as PackedScene
		_loading_stage = -1
	else:
		scene = load(_asset_path(index)) as PackedScene
	_prepared = null
	_prepared_stage = -1
	set_process(true)
	var imported := scene.instantiate()
	for source: MeshInstance3D in imported.find_children("*","MeshInstance3D",true,false):
		var target := holder if source.name == &"Trunk" else MeshInstance3D.new()
		if target != holder:
			target.name = source.name
			holder.add_child(target)
		target.mesh = source.mesh
		var mat: StandardMaterial3D
		if source.name == &"Fissure":
			mat = StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color = Color(COLORS[index]).darkened(.22)
			mat.emission_enabled = true
			mat.emission = Color(COLORS[index])
			mat.emission_energy_multiplier = .30 + index*.075
			mat.next_pass = ambient_fissure
			target.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var imported_mat := source.mesh.surface_get_material(0) as StandardMaterial3D
			var bark_leaf := ShaderMaterial.new()
			bark_leaf.shader=preload("res://assets/heart/heart_surface.gdshader")
			bark_leaf.set_shader_parameter("pigment",imported_mat.albedo_texture)
			bark_leaf.set_shader_parameter("normal_map",imported_mat.normal_texture)
			bark_leaf.set_shader_parameter("roughness_map",imported_mat.roughness_texture)
			target.material_override=bark_leaf
			continue
		target.material_override = mat
	imported.free()
	Scar.install(index,ASSETS[index],holder,holder.get_node("Fissure"))
	_match_bark_and_foliage(index,holder)
	var canopy:=holder.get_node_or_null("Canopy") as MeshInstance3D
	if canopy!=null:
		var opaque:ShaderMaterial=canopy.material_override
		var smooth:ShaderMaterial=opaque.duplicate()
		smooth.shader=preload("res://assets/heart/heart_canopy_blend.gdshader")
		for param in ["pigment","normal_map","roughness_map"]:
			smooth.set_shader_parameter(param,opaque.get_shader_parameter(param))
		canopy.set_meta("opaque_skin",opaque)
		canopy.set_meta("smooth_skin",smooth)

func _match_bark_and_foliage(index:int,holder:MeshInstance3D)->void:
	# Basal strips from the eight Heart textures share the network's chestnut
	# reference (Awakening); upper leaf pigment follows Worldheart.
	var bark=[Vector3(75,50,40),Vector3(84,53,39),Vector3(89,59,43),Vector3(95,67,42),Vector3(112,78,44),Vector3(100,65,34),Vector3(87,59,25),Vector3(89,60,31)]
	var leaves=[Vector3.ONE,Vector3(112,109,17),Vector3(139,138,43),Vector3(120,114,36),Vector3(139,136,40),Vector3(109,108,21),Vector3(88,82,19),Vector3(92,87,31)]
	var gains=[Vector3.ONE,Vector3.ONE,Vector3.ONE,Vector3(1.02,1.06,1.),Vector3(1.12,1.10,1.08),Vector3(1.045,1.035,1.04),Vector3(.93,.93,.94),Vector3.ONE]
	var skin:ShaderMaterial=holder.material_override
	var bounds:=holder.mesh.get_aabb()
	skin.set_shader_parameter("pigment_gain",bark[1]/bark[index])
	skin.set_shader_parameter("match_foliage",index>0 and index<7)
	skin.set_shader_parameter("leaf_median",leaves[index]/255.)
	skin.set_shader_parameter("leaf_light_gain",gains[index])
	skin.set_shader_parameter("height_range",Vector2(bounds.position.y,bounds.size.y))

func _retire(index: int) -> void:
	if index < 0: return
	var holder := sculpt_models[index]
	holder.hide()
	holder.mesh = null
	holder.material_override = null
	for child in holder.get_children(): child.free()

func set_opacity(trunk: float, canopy: float) -> void:
	trunk_opacity = clampf(trunk,0,1)
	canopy_opacity = clampf(canopy,0,1)
	_blend(_mix)

func _paint(holder: MeshInstance3D, amount: float) -> void:
	var mat := holder.material_override as StandardMaterial3D
	holder.layers = 1 if amount > .001 else 0
	if holder.name != &"Fissure":
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if amount > .001 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if holder.name==&"Canopy" and holder.has_meta("smooth_skin"):
		holder.material_override=holder.get_meta("smooth_skin") if amount<1. else holder.get_meta("opaque_skin")
		if amount<1.:holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if holder.material_override is ShaderMaterial:
		holder.material_override.set_shader_parameter("visibility",amount)
		return
	if mat == null: return
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH if amount < .999 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.albedo_color.a = amount

func _stage_alpha(index: int, weight: float) -> void:
	if index < 0: return
	var holder := sculpt_models[index]
	_paint(holder,weight*trunk_opacity)
	for child: MeshInstance3D in holder.get_children():
		_paint(child,weight*(canopy_opacity if child.name==&"Canopy" else trunk_opacity))
		# The additive pulse belongs to the incoming seam only.
		if child.name==&"Fissure":
			child.material_override.next_pass = ambient_fissure if index==_displayed and weight>.5 and trunk_opacity>.001 else null

func _blend(amount: float) -> void:
	_mix = amount
	_stage_alpha(_displayed,amount)
	_stage_alpha(_outgoing,1.0-amount)
	ambient_fissure.set_shader_parameter("visibility",trunk_opacity*amount)
	reclaim_light(sin(PI*amount)*.65)

func reclaim_light(amount: float) -> void:
	pulse.visible = trunk_opacity>.001
	pulse.light_energy = trunk_opacity*(.16 + stage*.045 + amount*.8)

func show_stage(index: int, animated: bool = true) -> void:
	stage = clampi(index,0,STAGES.size()-1)
	for i in models.size(): models[i].visible = not use_sculpt and i == mini(stage,models.size()-1)
	if not use_sculpt: return
	if transition != null: transition.kill()
	if _outgoing != -1: _retire(_outgoing)
	_outgoing = _displayed if animated and _displayed != stage else -1
	if _displayed != stage and _outgoing == -1: _retire(_displayed)
	_displayed = stage
	_load_stage(stage)
	sculpt_models[stage].show()
	apply_scar_ambient(ambient_values,ambient_motion)
	var seam: MeshInstance3D = sculpt_models[stage].get_node("Fissure")
	pulse.position = seam.get_aabb().get_center()+Vector3.FORWARD*-.12
	pulse.light_color = Color(COLORS[stage])
	ambient_fissure.set_shader_parameter("stage_color",Color(COLORS[stage]))
	if _outgoing < 0:
		_blend(1.)
		return
	_blend(0.)
	transition = create_tween().set_trans(Tween.TRANS_SINE)
	transition.tween_method(_blend,0.,1.,.58)
	transition.tween_callback(func(): _retire(_outgoing); _outgoing=-1)

func apply_scar_ambient(values:Dictionary,moving:bool)->void:
	ambient_values=values.duplicate()
	ambient_motion=moving
	if use_sculpt and _displayed>=0 and sculpt_models[_displayed].mesh!=null:
		Scar.configure(_displayed,sculpt_models[_displayed],ambient_fissure,ambient_values,moving)

func _form(index: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 3319
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height: float = HEIGHTS[index]
	var spread: float = ROOT_REACH[index]
	var body := Vector3(-0.40, height * 0.71, -0.33)
	var tip := Vector3(0.22 + index * 0.085, height, -0.36)
	var shoulder := Vector3(-0.75, height * 0.42, -0.23)
	Meshes._tube(bark, [Vector3(0, -0.11, -0.25), shoulder, body, tip],
		[0.70 + 0.09 * index, 0.73 + 0.06 * index, 0.54, 0.12 if index < 2 else 0.08], BARK)
	# Split bark ribs curl around the fissure and visibly pass in front of the core.
	Meshes._tube(bark, [Vector3(-0.42, 0.02, 0.34), Vector3(-0.49, 0.58, 0.90),
		Vector3(-0.45, 1.20, 0.89), Vector3(-0.23, 1.66 + index * 0.11, 0.63), body],
		[0.39, 0.32, 0.25, 0.17, 0.08], BARK.lerp(GRAIN, 0.18))
	Meshes._tube(bark, [Vector3(0.59, -0.06, 0.37), Vector3(0.69, 0.63, 0.81),
		Vector3(0.60, 1.34 + index * 0.10, 0.85), Vector3(0.19, 1.69 + index * 0.18, 0.51), tip],
		[0.38, 0.32, 0.23, 0.14, 0.025], BARK.lerp(GRAIN, 0.31))
	Meshes._tube(bark, [Vector3(-0.63, 0.45, 0.65), Vector3(-0.16, 0.43, 1.02),
		Vector3(0.32, 0.59, 1.02), Vector3(0.70, 0.85, 0.72)], [0.18, 0.14, 0.12, 0.06], BARK)
	# Twisted strands run into the main ribs and interrupt the exposed crystal edges.
	Meshes._tube(bark, [Vector3(-0.68, 0.20, 0.74), Vector3(-0.30, 0.62, 0.98),
		Vector3(-0.08, 0.88, 1.01), Vector3(-0.20, 1.22, 0.93), Vector3(-0.44, 1.41, 0.70)],
		[0.22, 0.13, 0.08, 0.055, 0.014], BARK.lerp(GRAIN, 0.32))
	Meshes._tube(bark, [Vector3(0.63, 0.39, 0.80), Vector3(0.37, 0.83, 0.98),
		Vector3(0.43, 1.13, 0.95), Vector3(0.70, 1.43 + index * 0.08, 0.68)],
		[0.16, 0.10, 0.07, 0.02], BARK.lerp(GRAIN, 0.44))
	for i in 5 + index:
		var angle := i * TAU / (5.0 + index) + random.randf_range(-0.24, 0.24)
		var ray := Vector3(cos(angle), 0, sin(angle))
		var bend := Vector3(-ray.z, 0, ray.x) * random.randf_range(-0.47, 0.47)
		var reach := spread * random.randf_range(0.60, 1.02)
		var end := ray * reach
		Meshes._tube(bark, [Vector3(0, 0.46, 0), ray * reach * 0.30 + Vector3.UP * 0.28,
			end * 0.63 + bend + Vector3.UP * 0.075, end - Vector3.UP * 0.04],
			[0.32, 0.24, 0.12, 0.021], BARK.lerp(GRAIN, random.randf_range(0.11, 0.39)))
		if index >= 1:
			Meshes._tube(bark, [end * 0.48 + Vector3.UP * 0.11, end * 0.72 - bend * 1.12,
				end * 0.89 - bend * 2.05], [0.12, 0.069, 0.012], BARK)
	var branches: int = [2, 4, 5, 8, 11][index]
	for i in branches:
		var angle := i * 2.39996 + 0.48
		var ray := Vector3(cos(angle), 0, sin(angle))
		var start := body * (0.72 + 0.065 * (i % 4))
		var reach := (0.56 + 0.31 * index) * random.randf_range(0.74, 1.16)
		var elbow := start + ray * reach * 0.65 + Vector3.UP * 0.43
		var branch := start + ray * reach + Vector3.UP * (0.41 + 0.12 * (i % 3))
		Meshes._tube(bark, [start, elbow, branch], [0.25, 0.13, 0.019], BARK.lerp(GRAIN, 0.23))
		var fork := branch + ray.cross(Vector3.UP) * (0.20 + 0.11 * index) + Vector3.UP * 0.27
		Meshes._tube(bark, [elbow, branch.lerp(fork, 0.55), fork], [0.10, 0.053, 0.011], BARK)
		if i < CROWNS[index]:
			var width := (0.30 + 0.097 * index) * random.randf_range(0.81, 1.21)
			var leaf := LEAF.lerp(MOSS, random.randf_range(0.18, 0.69))
			Meshes._crown(bark, random, branch + Vector3.UP * 0.17, Vector3(width, width * 0.58, width * 0.94), leaf)
			Meshes._crown(bark, random, fork + Vector3.UP * 0.089, Vector3(width * 0.71, width * 0.43, width * 0.69), leaf.lightened(0.09))
			Meshes._leaf_spray(bark, fork, angle, width * 0.88, leaf, MOSS)
	var mesh := bark.commit()
	var crystal := SurfaceTool.new()
	crystal.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A faceted seam is seated against the trunk, recessed between the two bark ribs.
	var bottom := Vector3(0.17, 0.54, 0.73)
	var lower := Vector3(0.23, 0.83, 0.88)
	var ridge := Vector3(0.11 + 0.04 * index, 1.16 + index * 0.09, 0.81)
	var top := Vector3(-0.04, 1.63 + index * 0.15, 0.63)
	var left := Vector3(-0.27, 1.05, 0.66)
	var notch := Vector3(0.43, 0.84, 0.67)
	var right := Vector3(0.34, 1.31 + index * 0.09, 0.69)
	Meshes._face(crystal, bottom, lower, left, CORE.darkened(0.46))
	Meshes._face(crystal, lower, ridge, left, CORE.lightened(0.16))
	Meshes._face(crystal, ridge, top, left, CORE.darkened(0.11))
	Meshes._face(crystal, top, ridge, right, CORE.darkened(0.58))
	Meshes._face(crystal, ridge, lower, right, CORE.darkened(0.36))
	Meshes._face(crystal, lower, bottom, notch, CORE.darkened(0.25))
	Meshes._face(crystal, right, lower, notch, CORE)
	crystal.commit(mesh)
	return mesh
