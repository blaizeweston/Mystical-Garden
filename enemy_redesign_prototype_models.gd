extends RefCounted
## Presentation-only botanical stand-ins. Their pivots accept a resolved phase;
## they never choose targets, advance attacks, apply damage or alter collision.
## The approved source model can replace a stand-in without changing the kit.

const INITIAL_IDS := ["rootbound", "nightbloom", "orchid", "bellcap"]
const REMAINING_IDS := ["gallhorn", "thornmaw", "willow", "colossus", "wasp", "broodmother",
	"hollowback", "lantern_lure", "seamroot", "spore_widow", "pallbearer", "graft_thief",
	"ashen_hart", "glasscap", "root_choir"]
const ROSTER_IDS := INITIAL_IDS + REMAINING_IDS
const BARK := Color("#523a27")
const ROOT_TIP := Color("#9c774b")
const THORN := Color("#c7ab7a")
const SPORE := Color("#c9ed79")
const PETAL := Color("#c88346")
const PALE_PETAL := Color("#edc88f")
const TOXIC := Color("#859940")
const BELL := Color("#604d32")
const NIGHTBLOOM_CROWN := Vector3(0,2.48,0)
const NIGHTBLOOM_EMITTER := Vector3(0,.05,.08)

# Mesh/material resources are cached by primitive parameters. Actors own only
# their own transforms; no per-frame material or mesh creation is necessary.
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}
static var _wicker_bark_patches:Dictionary={}


static func supports(identity: String) -> bool:
	return identity in ROSTER_IDS or identity=="stalkling"


static func make_model(identity: String) -> Node3D:
	if not supports(identity):
		return null
	var model := Node3D.new()
	model.name = "BotanicalPrototype"
	model.set_meta("prototype_enemy_id", identity)
	match identity:
		"rootbound": _brambleknot(model)
		"nightbloom":
			if not _nightbloom(model):
				model.free()
				return null
		"orchid": _blightbell(model)
		"bellcap": _pollenveil(model)
		"gallhorn": _mouldmass(model)
		"thornmaw": _wickerthorn(model)
		"willow": _mantlefern(model)
		"colossus": _rootwrought(model)
		"wasp": _huskwhorl(model)
		"broodmother": _sporemidden(model)
		"stalkling": _stalkling(model)
		"hollowback": _coilpod(model)
		"lantern_lure": _lanternmaw(model)
		"seamroot": _seamroot(model)
		"spore_widow": _thornweft(model)
		"pallbearer": _gravegraft(model)
		"graft_thief": _hookthief(model)
		"ashen_hart": _cinderbole(model)
		"glasscap": _wiltshade(model)
		"root_choir": _chorusreed(model)
	return model


static func _material(tint: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s/%s" % [tint.to_html(), glow]
	if not _materials.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = tint
		result.roughness = 0.92
		if glow > 0.0:
			result.emission_enabled = true
			result.emission = tint
			result.emission_energy_multiplier = glow
		_materials[key] = result
	return _materials[key]


static func _sphere_mesh() -> SphereMesh:
	if not _meshes.has("sphere"):
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 10
		mesh.rings = 5
		_meshes["sphere"] = mesh
	return _meshes["sphere"]


static func _box_mesh() -> BoxMesh:
	if not _meshes.has("box"):
		_meshes["box"] = BoxMesh.new()
	return _meshes["box"]


static func _block(parent: Node3D, label: String, at: Vector3, dimensions: Vector3,
		tint: Color) -> MeshInstance3D:
	return _mesh(parent, label, _box_mesh(), tint, at, dimensions)


static func _taper_mesh(base: float, top: float) -> CylinderMesh:
	# Radius values are normalized; each segment supplies its own dimensions.
	var key := "taper/%s/%s" % [base, top]
	if not _meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = base
		mesh.top_radius = top
		mesh.height = 1.0
		mesh.radial_segments = 6
		mesh.rings = 0
		_meshes[key] = mesh
	return _meshes[key]


static func _pivot(parent: Node3D, label: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = label
	parent.add_child(node)
	node.position = at
	return node


static func _mesh(parent: Node3D, label: String, shape: Mesh, tint: Color,
		at: Vector3, dimensions: Vector3, glow: float = 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = shape
	part.material_override = _material(tint, glow)
	parent.add_child(part)
	part.position = at
	part.scale = dimensions
	return part


static func _oval(parent: Node3D, label: String, at: Vector3, dimensions: Vector3,
		tint: Color, glow: float = 0.0) -> MeshInstance3D:
	return _mesh(parent, label, _sphere_mesh(), tint, at, dimensions, glow)


static func _segment(parent: Node3D, label: String, a: Vector3, b: Vector3,
		radius: float, tint: Color, tip_scale: float = 0.72) -> MeshInstance3D:
	var span := b - a
	var part := _mesh(parent, label, _taper_mesh(1.0, tip_scale), tint,
		(a + b) * 0.5, Vector3(radius, span.length(), radius))
	# Rotation is applied outside the nonuniform scale, preserving the taper.
	part.quaternion = Quaternion(Vector3.UP, span.normalized())
	return part


static func _cane(parent: Node3D, label: String, points: Array[Vector3],
		radius: float, tint: Color) -> void:
	for i in range(points.size() - 1):
		var taper: float = lerpf(1.0, 0.42, float(i) / maxf(points.size() - 2, 1.0))
		_segment(parent, label + str(i), points[i], points[i + 1], radius * taper, tint)


static func _brambleknot(model: Node3D) -> void:
	# The rolling mass is separate from the ground-bracing canes.
	var knot := _pivot(model, "RollingKnot", Vector3(0.0, 0.46, 0.0))
	_oval(knot, "EnemyCore", Vector3.ZERO, Vector3(0.62, 0.60, 0.60), ROOT_TIP)
	for loop in 4:
		var loop_node := _pivot(knot, "CaneLoop%d" % loop)
		loop_node.rotation = Vector3(0.55 * loop, 0.81 * loop, 0.40 + 0.38 * loop)
		var points: Array[Vector3] = []
		for step in 9:
			var angle := TAU * step / 8.0 + 0.25 * loop
			var radius := 0.37 + 0.025 * sin(angle * 3.0 + loop)
			points.append(Vector3(cos(angle) * radius, sin(angle) * radius, 0.07 * sin(angle * 2.0)))
		_cane(loop_node, "Cane", points, 0.061, BARK if loop % 2 == 0 else ROOT_TIP)
		for index in [1, 4, 6]:
			var at: Vector3 = points[index]
			_segment(loop_node, "Thorn%d" % index, at,
				at + at.normalized() * 0.12 + Vector3(0.02, 0.0, 0.04), 0.04, THORN, 0.0)
	var brace := _pivot(model, "BraceRoots", Vector3(0.0, 0.17, 0.0))
	for n in 3:
		var angle := TAU * float(n) / 3.0
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		_cane(brace, "Brake%d_" % n, [Vector3.ZERO, dir * 0.25 - Vector3.UP * 0.08,
			dir * 0.50 - Vector3.UP * 0.16], 0.074, ROOT_TIP)
	brace.scale = Vector3(0.45, 1.0, 0.45)


static func _nightbloom(model: Node3D) -> bool:
	# The existing editable asset is assets/source/enemies/nightbloom.blend.
	# Preserve the original scene and add a replaceable tell/emitter assembly.
	var authored := load("res://assets/enemies/nightbloom.glb") as PackedScene
	if authored == null:
		return false
	var original := authored.instantiate() as Node3D
	if original == null:
		return false
	original.name = "OriginalFlower"
	model.add_child(original)
	var crown := _pivot(model, "SporeCrown", NIGHTBLOOM_CROWN)
	for i in 2:
		var spore := _oval(crown, "Spore%d" % i, Vector3(-0.22 + i * 0.44, 0.0, 0.0),
			Vector3(0.24, 0.24, 0.24), Color("#bd92ff"), 0.65)
		spore.visible = false
	_pivot(crown, "ProjectileOrigin", NIGHTBLOOM_EMITTER)
	return true

## Ground-space presentation origin of the model's named crown socket.
## The actual damaging footprint is the captured landing, not this arc.
static func nightbloom_emitter(origin:Vector3, target:Vector3, growth:int) -> Vector3:
	var facing:=Vector3(target.x-origin.x,0,target.z-origin.z).normalized()
	if facing.is_zero_approx():facing=Vector3.BACK
	var scale_factor:=1.0+maxi(0,growth)*.07
	return origin+(Vector3.UP*(NIGHTBLOOM_CROWN.y+NIGHTBLOOM_EMITTER.y)+facing*NIGHTBLOOM_EMITTER.z)*scale_factor


static func _root_base(parent: Node3D, count: int, radius: float, tint: Color) -> Node3D:
	var base := _pivot(parent, "PlantingRoots", Vector3(0.0, 0.14, 0.0))
	for i in count:
		var angle := TAU * float(i) / count
		var root_offset := Vector3(cos(angle), 0.0, sin(angle))
		var leg := _pivot(base, "Root%d" % i)
		_cane(leg, "Root", [Vector3.ZERO, root_offset * radius * 0.55 - Vector3.UP * 0.07,
			root_offset * radius - Vector3.UP * 0.125], 0.075, tint)
	return base


static func _blightbell(model: Node3D) -> void:
	_root_base(model, 5, 0.48, BARK)
	_cane(model, "Stalk", [Vector3(0, 0.1, 0), Vector3(-0.08, 0.55, -0.12),
		Vector3(-0.05, 1.15, -0.04), Vector3(0, 1.32, 0.09)], 0.15, BARK)
	var crown := _pivot(model, "BellCrown", Vector3(0.0, 1.34, 0.08))
	_oval(crown, "EnemyCore", Vector3(0, -0.12, 0), Vector3(0.52, 0.55, 0.52), BELL)
	for i in 6:
		var seam := _pivot(crown, "Rim%d" % i)
		seam.rotation.y = TAU * float(i) / 6.0
		var petal := _pivot(seam, "Valve", Vector3(0, -0.10, 0.12))
		var rim := _oval(petal, "BellLeaf", Vector3(0, -0.24, 0.15),
			Vector3(0.28, 0.53, 0.22), TOXIC if i % 2 == 0 else BELL)
		rim.rotation.x = -0.36
		_oval(petal, "Droplet", Vector3(0, -0.49, 0.18), Vector3(0.09, 0.15, 0.09), SPORE, 0.18)
	var throat := _oval(crown, "SpitCharge", Vector3(0, -0.42, 0), Vector3(0.26, 0.30, 0.26), SPORE, 0.28)
	throat.visible = false
	_pivot(crown, "ProjectileOrigin", Vector3(0.0, -0.34, 0.23))


static func _pollenveil(model: Node3D) -> void:
	_root_base(model, 4, 0.54, ROOT_TIP)
	_cane(model, "Stalk", [Vector3(0, 0.12, 0), Vector3(0.08, 0.68, 0),
		Vector3(0.02, 1.30, 0)], 0.115, BARK)
	var flower := _pivot(model, "PollenCrown", Vector3(0, 1.35, 0))
	_oval(flower, "EnemyCore", Vector3.ZERO, Vector3(0.40, 0.26, 0.40), PETAL)
	for i in 8:
		var hinge := _pivot(flower, "Petal%d" % i)
		hinge.rotation.y = TAU * float(i) / 8.0
		var blade := _pivot(hinge, "Leaf", Vector3(0, 0, 0.12))
		_oval(blade, "PetalBlade", Vector3(0, 0.05, 0.27),
			Vector3(0.25, 0.11, 0.61), PALE_PETAL if i % 2 == 0 else PETAL)
		_oval(blade, "Stripe", Vector3(0, 0.11, 0.27), Vector3(0.075, 0.04, 0.31), ROOT_TIP)
	var pollen := _oval(flower, "PollenCharge", Vector3(0, 0.19, 0), Vector3(0.24, 0.20, 0.24), SPORE, 0.4)
	pollen.visible = false
	_pivot(flower, "FieldOrigin")


static func pollen_strain(model:Node3D,strain:int)->void:
	if strain<0 or strain>=3:return
	var flower:=model.get_node("PollenCrown") as Node3D
	var colors: Array=[Color("#80c987"),Color("#e1ae55"),Color("#9494e0")]
	for i in 8:
		var blade:=flower.get_node("Petal%d/Leaf/PetalBlade"%i) as MeshInstance3D
		var stripe:=flower.get_node("Petal%d/Leaf/Stripe"%i) as MeshInstance3D
		# Same silhouette, three stable contrasting petal/stripe patterns.
		var alternating:bool=(i%2==0) if strain==0 else (i%4<2) if strain==2 else true
		blade.material_override=_material(colors[strain] if alternating else colors[strain].lightened(.38))
		stripe.visible=alternating
		stripe.scale.x=.075 if strain==0 else .13 if strain==1 else .095
		stripe.material_override=_material(colors[strain].darkened(.45))
	var pollen:=flower.get_node("PollenCharge") as MeshInstance3D
	pollen.material_override=_material(colors[strain].lightened(.18),.4)


## Remaining roster. Models are deliberately simple and grounded at the actor
## origin. Emission sockets and articulation are not collision or attack shapes.
static func _mouldmass(model: Node3D) -> void:
	var mat := _pivot(model, "MatBody", Vector3(0, 0.20, 0))
	var slime := Color("#797a3f")
	var pale := Color("#b8a65a")
	_oval(mat, "EnemyCore", Vector3.ZERO, Vector3(1.24, 0.40, 1.02), slime)
	for i in 8:
		var angle := float(i) * TAU / 8.0
		var at := Vector3(cos(angle) * 0.50, -0.035, sin(angle) * 0.42)
		_oval(mat, "Lobe%d" % i, at, Vector3(0.47, 0.25, 0.40), pale if i % 3 == 0 else slime)
		_cane(mat, "Vein%d_" % i, [Vector3(0, 0.15, 0), at * 0.6 + Vector3.UP * 0.13,
			at + Vector3.UP * 0.09], 0.033, Color("#d5bd66"))
	var gather := _pivot(mat, "GatherCore", Vector3(0, 0.10, 0.22))
	_oval(gather, "DenseFront", Vector3.ZERO, Vector3(0.62, 0.25, 0.42), pale)
	_pivot(mat, "FrontOrigin", Vector3(0, 0, 0.60))
	var stone:=_pivot(model,"DormantRock",Vector3(0,.26,0))
	_oval(stone,"RoughStone",Vector3.ZERO,Vector3(1.05,.72,.9),Color("#575248"))
	_oval(stone,"StoneShoulder",Vector3(-.28,-.05,.16),Vector3(.55,.43,.62),Color("#716a58"))
	_oval(stone,"MouldSeam",Vector3(.35,-.1,-.08),Vector3(.32,.27,.66),Color("#777645"))
	stone.hide()


static func _wickerthorn(model: Node3D) -> void:
	var body := _pivot(model, "Canes", Vector3(0, 0.58, 0))
	_oval(body, "EnemyCore", Vector3.ZERO, Vector3(0.27, 0.66, 0.33), BARK)
	for i in 4:
		var dir := Vector3(cos(i * TAU / 4.0 + 0.30), 0, sin(i * TAU / 4.0 + 0.30))
		var leg := _pivot(body, "Root%d" % i)
		_cane(leg, "AngularCane", [Vector3.ZERO, dir * 0.45 + Vector3.UP * 0.40,
			dir * 0.58 - Vector3.UP * 0.17, dir * 0.46 - Vector3.UP * 0.56], 0.061, ROOT_TIP)
	var needle := _pivot(body, "NeedleArms", Vector3(0, 0.04, 0.07))
	for sign_value in [-1.0, 1.0]:
		_cane(needle, "Stab", [Vector3(sign_value * 0.08, 0, 0),
			Vector3(sign_value * 0.29, 0.28, 0.38), Vector3(sign_value * 0.13, 0.18, 0.65)],
			0.055, BARK)
		_segment(needle, "NeedleTip", Vector3(sign_value * 0.13, 0.18, 0.65),
			Vector3(sign_value * 0.06, 0.06, 0.81), 0.037, THORN, 0.0)
	_pivot(needle, "StabOrigin", Vector3(0, 0.06, 0.76))
	var wrap:=_pivot(model,"PerchWrap")
	for i in 4:
		var cane:=_pivot(wrap,"Wrap%d"%i,Vector3((i-1.5)*.14,.1*i,0))
		_cane(cane,"BarkCane",[Vector3(-.18,-.35,-.09),Vector3(-.09,-.06,-.24),Vector3(.13,.21,-.2),Vector3(.21,.46,.02)],.055,BARK)
	wrap.hide()


## Reuses the exact host tree asset's pigment and the same climate/instance
## darkening. No imported texture or shared scenery material is modified.
static func wicker_bark(model:Node3D,prop:Dictionary,weights:Vector3)->void:
	const Scenery=preload("res://assets/terrain_m02/revised/scenery_art.gd")
	var scenery:=Scenery.new();scenery.env_key="wilds";scenery.weights=weights
	var asset_id:=scenery.choose(prop,"tree")
	if not _wicker_bark_patches.has(asset_id):
		var asset:=scenery.asset(asset_id)
		var surface:Mesh=asset.mesh
		var arrays:Array=surface.surface_get_arrays(0)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if uv.size()!=vertices.size():return
		var bounds:AABB=asset.bounds
		var patch_uv:=PackedVector2Array()
		var best:=0.0
		var count:=indices.size() if not indices.is_empty() else vertices.size()
		for i in range(0,count-2,3):
			var a:int=indices[i] if not indices.is_empty() else i
			var b:int=indices[i+1] if not indices.is_empty() else i+1
			var c:int=indices[i+2] if not indices.is_empty() else i+2
			var height:float=((vertices[a].y+vertices[b].y+vertices[c].y)/3.0-bounds.position.y)/bounds.size.y
			if height<.10 or height>.28:continue
			var area:=absf((uv[b]-uv[a]).cross(uv[c]-uv[a]))
			if area>best:
				best=area;patch_uv=PackedVector2Array([uv[a],uv[b],uv[c]])
		if patch_uv.size()!=3:return
		_wicker_bark_patches[asset_id]={"texture":asset.material.albedo_texture,"uv":patch_uv}
	var patch:Dictionary=_wicker_bark_patches[asset_id]
	var selected:PackedVector2Array=patch.uv
	var center:Vector2=(selected[0]+selected[1]+selected[2])/3.0
	# Only the four immutable atlas patches are cached. Each actor owns
	# its current skin, including the floor climate and tree instance tone.
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/wicker_perch_bark.gdshader")
	material.set_shader_parameter("pigment",patch.texture)
	material.set_shader_parameter("bark_color",scenery.skin(asset_id,"tree",false).get_shader_parameter("bark_color"))
	material.set_shader_parameter("local_tone",lerpf(.86,1.06,clampf(float(prop.tint),0,1)))
	for i in 3:material.set_shader_parameter(["uv_a","uv_b","uv_c"][i],center.lerp(selected[i],.90))
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.name in ["EnemyCore","NeedleTip"]:continue
		if not mesh.has_meta("wicker_base_material"):mesh.set_meta("wicker_base_material",mesh.material_override)
		mesh.material_override=material
	model.set_meta("wicker_bark_asset",asset_id)


static func wicker_reset_bark(model:Node3D)->void:
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.has_meta("wicker_base_material"):mesh.material_override=mesh.get_meta("wicker_base_material")
	model.remove_meta("wicker_bark_asset")


static func _mantlefern(model: Node3D) -> void:
	_root_base(model, 5, 0.55, BARK)
	_cane(model, "FernStalk", [Vector3(0, 0.10, 0), Vector3(0, 0.67, 0),
		Vector3(0, 1.28, 0.08)], 0.16, ROOT_TIP)
	_oval(model, "EnemyCore", Vector3(0, 0.83, 0), Vector3(0.52, 0.66, 0.44), Color("#4e623b"))
	var screen := _pivot(model, "FrondScreen", Vector3(0, 1.28, 0.70))
	for i in 9:
		var hinge := _pivot(screen, "Frond%d" % i)
		var spread:float=lerpf(-1.21,1.21,float(i)/8.0)
		var rib := _pivot(hinge, "Rib")
		_cane(rib, "Spine", [Vector3.ZERO, Vector3(spread*.38, -0.32, -.03),
			Vector3(spread*.76, -0.80, .015), Vector3(spread, -1.23, .0)], 0.042, ROOT_TIP)
		for leaf_index in 5:
			var t:=float(leaf_index+1)/5.0
			var y := -1.13*t
			for side in [-1.0, 1.0]:
				var leaf := _oval(rib, "Leaflet", Vector3(spread*t+side*.09, y, .025 if side>0 else -.025),
					Vector3(0.31, 0.24, 0.08), Color("#597843") if leaf_index % 2 == 0 else Color("#819b54"))
				leaf.rotation.z = side * 0.36
	_pivot(screen, "ScreenOrigin", Vector3(0, -0.48, 0.35))


static func _rootwrought(model: Node3D) -> void:
	_root_base(model, 5, 0.66, BARK)
	var torso := _pivot(model, "RootTorso", Vector3(0, 0.80, 0))
	var rock := Color("#635f55")
	_oval(torso, "EnemyCore", Vector3(0, 0.07, 0), Vector3(0.79, 1.03, 0.72), rock)
	for i in 4:
		var dir := Vector3(cos(i * TAU / 4.0), 0, sin(i * TAU / 4.0))
		_cane(torso, "Binding", [dir * 0.30 - Vector3.UP * 0.37, dir * 0.42 + Vector3.UP * 0.04,
			dir * 0.30 + Vector3.UP * 0.48], 0.085, BARK)
	var log_arm := _pivot(torso, "LogArm", Vector3(-0.36, 0.25, 0.03))
	_cane(log_arm, "Log", [Vector3.ZERO, Vector3(-0.15, -0.45, 0.12),
		Vector3(-0.28, -0.58, 0.48)], 0.16, ROOT_TIP)
	_block(log_arm, "SplitTimber", Vector3(-0.23, -0.48, 0.27), Vector3(0.27, 0.28, 0.69), BARK).rotation.x = 0.32
	var stone_arm := _pivot(torso, "BoulderArm", Vector3(0.35, 0.18, 0.02))
	_cane(stone_arm, "Binding", [Vector3.ZERO, Vector3(0.30, -0.28, 0.11)], 0.15, BARK)
	_oval(stone_arm, "HeavyStone", Vector3(0.33, -0.29, 0.19), Vector3(0.57, 0.59, 0.52), rock)
	_pivot(stone_arm, "ImpactOrigin", Vector3(0.33, -0.50, 0.19))


## Reuse the actual attached boulder and root binding. The locked mark is a
## presentation input only; this does not produce an attack or hit geometry.
## Keep the stone scale constant while the connecting root flexes to the mark.
static func rootwrought_ground_contact(model:Node3D,mark:Vector3,strength:float) -> void:
	var arm:Node3D=model.get_node("RootTorso/BoulderArm")
	var stone:MeshInstance3D=arm.get_node("HeavyStone")
	var center:=arm.to_local(mark+Vector3.UP*.295*model.global_basis.get_scale().y)
	stone.position=stone.position.lerp(center,clampf(strength,0.0,1.0))
	var span:Vector3=stone.position
	var binding:MeshInstance3D=arm.get_node("Binding0")
	if span.length()>.001:
		binding.position=span*.5
		binding.scale=Vector3(.15,span.length(),.15)
		binding.quaternion=Quaternion(Vector3.UP,span.normalized())
	arm.get_node("ImpactOrigin").position=stone.position+arm.to_local(mark)-center


static func _huskwhorl(model: Node3D) -> void:
	var float_body := _pivot(model, "FlightBody", Vector3(0, 1.0, 0))
	_oval(float_body, "EnemyCore", Vector3.ZERO, Vector3(0.37, 0.63, 0.37), Color("#a99b5f"), 0.14)
	var rings := _pivot(float_body, "ShellSweep")
	for i in 2:
		var shell := _pivot(rings, "Husk%d" % i)
		shell.rotation.y = PI * i
		var plate := _oval(shell, "HuskPlate", Vector3(0, 0, 0.39), Vector3(0.21, 0.30, 0.50), BARK)
		plate.rotation.x = 0.44
		_cane(shell, "Tendril", [Vector3.ZERO, Vector3(0.12, 0.06, 0.23),
			Vector3(0, -0.08, 0.40)], 0.037, ROOT_TIP)
		_segment(shell, "HuskSpike", Vector3(0, 0, 0.55), Vector3(0, -0.04, 0.73), 0.053, THORN, 0.0)
	_pivot(model, "LandingOrigin")


static func _sporemidden(model: Node3D) -> void:
	var mound := _pivot(model, "Mound", Vector3(0, 0.32, 0))
	var decay := Color("#64523b")
	_oval(mound, "EnemyCore", Vector3.ZERO, Vector3(1.14, 0.65, 1.30), decay)
	for i in 7:
		var angle := TAU * i / 7.0
		var dir := Vector3(cos(angle), 0, sin(angle))
		_oval(mound, "Litter%d" % i, dir * 0.53 - Vector3.UP * 0.10,
			Vector3(0.48, 0.21, 0.38), Color("#826b45") if i % 2 == 0 else decay)
		var at := dir * (0.22 + (i % 2) * 0.18) + Vector3.UP * 0.27
		_segment(mound, "Stem%d" % i, at, at + Vector3.UP * 0.29, 0.08, Color("#b3a681"))
		_oval(mound, "Cap%d" % i, at + Vector3.UP * 0.30, Vector3(0.35, 0.18, 0.35), Color("#865c82"))
	var hatch := _pivot(mound, "HatchCap", Vector3(0, 0.48, 0.10))
	_oval(hatch, "BroodCap", Vector3.ZERO, Vector3(0.58, 0.29, 0.60), Color("#ca9dba"))
	_pivot(model, "HatchOrigin", Vector3(0, 0.04, 0.82))

static func _stalkling(model:Node3D)->void:
	var stem:=_pivot(model,"Stalk",Vector3(0,.30,0))
	_cane(stem,"Stem",[Vector3.ZERO,Vector3(.08,.60,-.09),Vector3(0,1.10,.07)],.14,ROOT_TIP)
	_oval(stem,"EnemyCore",Vector3(0,1.11,.08),Vector3(.42,.30,.40),Color("#b590a5"))
	_oval(stem,"Cap",Vector3(0,1.28,.08),Vector3(.59,.21,.56),Color("#8d566f"))
	for side in [-1.0,1.0]:
		var leg:=_pivot(model,"LegLeft" if side<0 else "LegRight",Vector3(side*.10,.33,0))
		_cane(leg,"Root",[Vector3.ZERO,Vector3(side*.27,-.12,.17),Vector3(side*.36,-.30,.33)],.07,BARK)
		_cane(leg,"Shoot",[Vector3(0,.12,0),Vector3(side*.22,.46,.11),Vector3(side*.35,.35,.33)],.045,THORN)

static func _coilpod(model: Node3D) -> void:
	_root_base(model, 6, 0.72, BARK)
	var pod := _pivot(model, "Pod", Vector3(0, 0.63, 0))
	_oval(pod, "EnemyCore", Vector3.ZERO, Vector3(0.72, 0.80, 0.72), Color("#c7955a"))
	for i in 6:
		var seam := _pivot(pod, "Shell%d" % i)
		seam.rotation.y = TAU * i / 6.0
		var plate := _pivot(seam, "Plate", Vector3(0, -0.12, 0.20))
		_oval(plate, "BarkPlate", Vector3(0, 0.19, 0.14), Vector3(0.41, 0.86, 0.29), BARK)
		_cane(plate, "Grain", [Vector3(0, 0, 0.26), Vector3(0, 0.22, 0.29),
			Vector3(0, 0.60, 0.15)], 0.031, ROOT_TIP)
	var lashes := _pivot(pod, "Tendrils")
	for i in 3:
		var whip := _pivot(lashes, "Lash%d" % i)
		whip.rotation.y = TAU * i / 3.0
		_cane(whip, "Whip", [Vector3.ZERO, Vector3(0.14, 0.25, 0.42),
			Vector3(-0.02, 0.09, 0.62)], 0.065, Color("#bc9664"))
	lashes.visible = false


static func _lanternmaw(model: Node3D) -> void:
	var pitcher := _pivot(model, "PitcherBody", Vector3(0, 0.38, -0.10))
	_oval(pitcher, "EnemyCore", Vector3.ZERO, Vector3(0.89, 0.72, 0.93), Color("#64763e"))
	var mouth := _pivot(pitcher, "Mouth", Vector3(0, 0.11, 0.37))
	_oval(mouth, "Throat", Vector3.ZERO, Vector3(0.53, 0.37, 0.10), Color("#302b24"))
	for side in [-1.0, 1.0]:
		var jaw := _pivot(mouth, "JawUpper" if side > 0.0 else "JawLower", Vector3(0, side * 0.12, 0))
		_oval(jaw, "JawRim", Vector3(0, 0, 0.08), Vector3(0.65, 0.16, 0.32), ROOT_TIP)
		for i in 4:
			var at := Vector3(-0.22 + i * 0.14, 0, 0.19)
			_segment(jaw, "Ridge", at, at - Vector3.UP * side * 0.11, 0.04, THORN, 0.0)
	var lure := _pivot(model, "LureStalk", Vector3(0, 0.43, -0.35))
	_cane(lure, "Stalk", [Vector3.ZERO, Vector3(0.12, 0.83, 0.05),
		Vector3(0.20, 1.01, 0.55), Vector3(0.23, 0.61, 0.80)], 0.055, BARK)
	_oval(lure, "Lantern", Vector3(0.23, 0.59, 0.80), Vector3(0.28, 0.36, 0.28), SPORE, 0.48)
	_pivot(lure, "LureOrigin", Vector3(0.23, 0.59, 0.80))


static func _seamroot(model: Node3D) -> void:
	var roil := _pivot(model, "RootBundle", Vector3(0, 0.23, 0))
	_oval(roil, "EnemyCore", Vector3.ZERO, Vector3(0.77, 0.39, 0.77), BARK)
	for i in 8:
		var dir := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		var twist := dir.rotated(Vector3.UP, 0.75)
		_cane(roil, "Roil%d_" % i, [dir * 0.78 - Vector3.UP * 0.15,
			twist * 0.51 + Vector3.UP * 0.18, dir * 0.21 + Vector3.UP * 0.41,
			Vector3(0.0, 0.55, 0.0)], 0.102, ROOT_TIP if i % 2 == 0 else BARK)
	var braid := _pivot(roil, "BraidedLash", Vector3(0, 0.22, 0.06))
	for i in 3:
		_cane(braid, "Root", [Vector3(-0.11 + i * 0.11, 0, 0),
			Vector3(0.06 - i * 0.04, 0.38, 0.07), Vector3(-0.05 + i * 0.05, 0.79, 0.14)],
			0.085, BARK if i % 2 == 0 else ROOT_TIP)
	braid.visible = false


static func _thornweft(model: Node3D) -> void:
	var weft := _pivot(model, "WeftMass", Vector3(0, 0.44, 0))
	_oval(weft, "EnemyCore", Vector3.ZERO, Vector3(1.16, 0.75, 1.12), BARK)
	var runners := _pivot(weft, "RunnerCoils")
	for i in 6:
		var angle := TAU * i / 6.0
		var dir := Vector3(cos(angle), 0, sin(angle))
		var side := dir.rotated(Vector3.UP, PI / 2.0)
		var coil := _pivot(runners, "Runner%d" % i)
		_cane(coil, "Coil", [dir * 0.30, dir * 0.53 + side * 0.26,
			dir * 0.73 + side * 0.18 - Vector3.UP * 0.18, dir * 0.82 - Vector3.UP * 0.34],
			0.075, ROOT_TIP)
		_segment(coil, "Thorn", dir * 0.53 + side * 0.26,
			dir * 0.60 + side * 0.32 + Vector3.UP * 0.20, 0.05, THORN, 0.0)
		_pivot(coil, "RunnerOrigin", dir * 0.70 - Vector3.UP * 0.25)


static func _gravegraft(model: Node3D) -> void:
	var fungus := _pivot(model, "FungalBody", Vector3(0, 0.43, 0))
	_oval(fungus, "EnemyCore", Vector3.ZERO, Vector3(0.75, 0.82, 0.71), Color("#795b75"))
	for i in 5:
		var dir := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		_oval(fungus, "FungalLobe", dir * 0.28 - Vector3.UP * 0.13, Vector3(0.37, 0.43, 0.42), Color("#aa938e"))
	var bloom := _pivot(fungus, "TetherBloom", Vector3(0, 0.51, 0))
	_segment(bloom, "Stem", Vector3.ZERO, Vector3(0.10, 0.44, 0.04), 0.075, BARK)
	for i in 5:
		var dir := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		var petal := _oval(bloom, "FuneralPetal", Vector3(0.10, 0.44, 0.04) + dir * 0.22,
			Vector3(0.30, 0.12, 0.30), Color("#c6aad1"))
		petal.rotation.z = -0.35
	_oval(bloom, "Stigma", Vector3(0.10, 0.49, 0.04), Vector3(0.19, 0.24, 0.19), Color("#eed69a"), 0.25)
	_pivot(bloom, "TetherOrigin", Vector3(0.1, 0.56, 0.04))


static func _hookthief(model: Node3D) -> void:
	var body := _pivot(model, "LowBody", Vector3(0, 0.32, 0))
	_oval(body, "EnemyCore", Vector3(0, 0, -0.08), Vector3(0.64, 0.41, 0.78), BARK)
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		var z := -0.26 if i % 2 == 0 else 0.21
		var leg := _pivot(body, "Root%d" % i, Vector3(side * 0.18, 0, z))
		_cane(leg, "Leg", [Vector3.ZERO, Vector3(side * 0.27, 0.14, -0.05),
			Vector3(side * 0.33, -0.28, 0.12)], 0.055, ROOT_TIP)
	var grab := _pivot(body, "GrabClaw", Vector3(0, 0.04, 0.30))
	for side in [-1.0, 1.0]:
		_cane(grab, "Hook", [Vector3(side * 0.09, 0, 0.04),
			Vector3(side * 0.21, 0.09, 0.29), Vector3(side * 0.10, -0.07, 0.43)],
			0.062, ROOT_TIP)
	var cargo := _pivot(body, "CarrySocket", Vector3(0, 0.39, -0.06))
	_oval(cargo,"TrophyCradle",Vector3(0,-.07,0),Vector3(.41,.16,.34),Color("#3b2d23"))
	_oval(cargo,"Trophy",Vector3.ZERO,Vector3(.34,.29,.31),Color("#da742d"))
	cargo.hide()


static func _cinderbole(model: Node3D) -> void:
	_root_base(model, 5, 0.72, BARK)
	var bole := _pivot(model, "CharredBole", Vector3(0, 0.18, 0))
	var charred := Color("#392c2b")
	_oval(bole, "EnemyCore", Vector3(0, 0.78, 0), Vector3(0.77, 1.55, 0.76), charred)
	for i in 5:
		var dir := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		_cane(bole, "BarkFissure", [dir * 0.25 + Vector3.UP * 0.20,
			dir * 0.38 + Vector3.UP * 0.79, dir * 0.20 + Vector3.UP * 1.30],
			0.038, Color("#ae5536"))
	var bough := _pivot(bole, "BurningBough", Vector3(0.28, 0.93, 0))
	_cane(bough, "HeavyBough", [Vector3.ZERO, Vector3(0.18, -0.32, 0.52),
		Vector3(0.20, -0.58, 2.10)], 0.19, charred)
	for i in 3:
		_oval(bough, "Ember%d"%i,Vector3(.20,-.37-i*.085,.70+i*.60),Vector3(.20,.13,.29),Color("#ea8638"),.45)
	var center := _oval(bole, "ThresholdCore", Vector3(0, 0.84, 0.33), Vector3(0.31, 0.57, 0.12),
		Color("#f1a040"), 0.60)
	center.visible = false
	var crack_a:=_oval(bole,"ThresholdCrack1",Vector3(-.32,.73,.22),Vector3(.12,.80,.12),Color("#ef803d"),.72)
	crack_a.rotation.z=-.27;crack_a.visible=false
	var crack_b:=_oval(bole,"ThresholdCrack2",Vector3(.31,.92,.23),Vector3(.13,.85,.12),Color("#ffbc62"),.9)
	crack_b.rotation.z=.23;crack_b.visible=false
	_pivot(model, "EmberOrigin", Vector3(0, 0.04, -0.40))


static func _wiltshade(model: Node3D) -> void:
	_root_base(model, 5, 0.65, BARK)
	var tree := _pivot(model, "TwistedTree", Vector3(0, 0.12, 0))
	_cane(tree, "Trunk", [Vector3.ZERO, Vector3(-0.13, 0.70, 0),
		Vector3(0.13, 1.25, 0.04), Vector3(0, 1.76, -0.03)], 0.25, BARK)
	_oval(tree, "EnemyCore", Vector3(-0.04, 0.82, 0.14), Vector3(0.35, 0.53, 0.30), Color("#615d71"))
	var crown := _pivot(tree, "WiltCrown", Vector3(0, 1.64, 0))
	for i in 5:
		var dir := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		_cane(crown, "Branch", [Vector3.ZERO, dir * 0.34 + Vector3.UP * 0.24,
			dir * 0.53 + Vector3.UP * 0.08], 0.065, BARK)
		_oval(crown, "WiltedFlower", dir * 0.50 + Vector3.UP * 0.08,
			Vector3(0.28, 0.16, 0.28), Color("#8d7296"))
	_oval(crown, "OriginalBloom", Vector3(0, 0.18, 0), Vector3(0.34, 0.24, 0.34), Color("#d0a8d7"), 0.28)
	var charge:=_oval(crown,"SpellCharge",Vector3(0,.38,0),Vector3(.22,.18,.22),Color("#e0baef"),.65)
	charge.hide()
	_pivot(crown, "SpellOrigin", Vector3(0, 0.32, 0))


static func _chorusreed(model: Node3D) -> void:
	_root_base(model, 5, 0.53, BARK)
	var bundle := _pivot(model, "ReedBundle", Vector3(0, 0.11, 0))
	_oval(bundle, "EnemyCore", Vector3(0, 0.37, 0), Vector3(0.42, 0.53, 0.40), Color("#717346"))
	for i in 7:
		var dir := Vector3(cos(TAU * i / 7.0), 0, sin(TAU * i / 7.0))
		var reed := _pivot(bundle, "Reed%d" % i, dir * 0.12)
		var height := 0.85 + (i % 3) * 0.28
		var tip := dir * (0.25 + (i % 2) * 0.04) + Vector3.UP * height
		_cane(reed, "Tube", [Vector3.ZERO, tip * 0.55 - dir * 0.10, tip], 0.075, ROOT_TIP)
		_oval(reed, "TubeLip", tip, Vector3(0.15, 0.07, 0.15), PALE_PETAL)
		_oval(reed, "Hollow", tip + Vector3.UP * 0.043, Vector3(0.083, 0.018, 0.083), BARK)
	_pivot(bundle, "PulseOrigin", Vector3(0, 1.46, 0))


## Set a visual pose from already resolved game facts. Fractions are normalized
## by the eventual presentation adapter using the authoritative event clock.
## This function intentionally never creates a projectile, hazard or area.
static func pose(model: Node3D, windup: float, recovery: float, roll_radians: float,
		active_field: bool = false, spore_index: int = 0, action_key: String = "", retract: float = 0.0) -> void:
	if not is_instance_valid(model):
		return
	var w := clampf(windup, 0.0, 1.0)
	var r := clampf(recovery, 0.0, 1.0)
	match str(model.get_meta("prototype_enemy_id", "")):
		"rootbound":
			var knot := model.get_node("RollingKnot") as Node3D
			knot.scale = Vector3(1.0 - 0.14 * w, 1.0 - 0.20 * w, 1.0 - 0.14 * w)
			knot.rotation.x = roll_radians
			var brace := model.get_node("BraceRoots") as Node3D
			var spread := lerpf(0.45, 1.0, r)
			brace.scale = Vector3(spread, 1.0, spread)
		"nightbloom":
			var crown := model.get_node("SporeCrown") as Node3D
			for i in 2:
				var spore := crown.get_node("Spore%d" % i) as Node3D
				spore.visible = action_key!="spore_recovery" and w > .04 and i == clampi(spore_index, 0, 1)
				spore.position=NIGHTBLOOM_EMITTER if spore.visible else Vector3(-.22+i*.44,0,0)
				spore.scale = Vector3.ONE * (0.18 + 0.18 * w)
		"orchid":
			var bell := model.get_node("BellCrown") as Node3D
			for i in 6:
				var leaf := bell.get_node("Rim%d/Valve" % i) as Node3D
				leaf.rotation.x = -0.15 + 0.50 * w - 0.78 * r
			var charge := bell.get_node("SpitCharge") as Node3D
			charge.visible = w > 0.0
			charge.scale = Vector3(0.26, 0.30, 0.26) * lerpf(0.25, 1.0, w)
		"bellcap":
			var crown := model.get_node("PollenCrown") as Node3D
			for i in 8:
				var leaf := crown.get_node("Petal%d/Leaf" % i) as Node3D
				leaf.rotation.x = 0.28 * w - (0.20 if active_field else 0.0)
			var charge := crown.get_node("PollenCharge") as Node3D
			charge.visible = active_field or w > 0.0
			var roots := model.get_node("PlantingRoots") as Node3D
			var spread := 1.0 if active_field else 0.72
			roots.scale = Vector3(spread, 1.0, spread)
		"gallhorn":
			var mat := model.get_node("MatBody") as Node3D
			var stone:=model.get_node("DormantRock") as Node3D
			var awake:=0.0 if action_key=="mould_dormant" else retract if action_key=="mould_wake" else 1.0
			stone.visible=awake<.99;mat.visible=awake>.01
			stone.scale=Vector3(1.0+awake*.10,1.0-awake*.98,1.0+awake*.10)
			var stretch:=2.10 if action_key=="mould_edge" else 1.22
			var spread:=smoothstep(0.0,.72,awake)
			mat.scale = Vector3((1.0 - w * 0.24)*lerpf(.48,stretch,spread), (1.0 + 0.55 * w)*lerpf(.3,1.0,awake), (1.0 - 0.18 * w + 0.38 * r)*lerpf(.48,1.0,spread))
			mat.get_node("GatherCore").scale = Vector3.ONE * (1.0 + 0.22 * w)
		"thornmaw":
			var canes := model.get_node("Canes") as Node3D
			var wrap:Node3D=model.get_node("PerchWrap")
			var perched:=action_key in ["perched","perch_spring"]
			wrap.visible=perched and w<.95
			canes.visible=not perched or w>.20
			for i in 4:
				var bend:=smoothstep(float(i)*.12,.50+float(i)*.12,w)
				wrap.get_child(i).rotation.x=bend*.74
				wrap.get_child(i).rotation.z=bend*(.34 if i%2==0 else -.34)
			canes.scale = Vector3(1.0 - 0.28 * w, 1.0 - 0.14 * w, 1.0 - 0.30 * w)
			var needles := canes.get_node("NeedleArms") as Node3D
			# Brace and draw back the canes before the accepted narrow attack;
			# retain the exposed, extended posture during its recovery opening.
			needles.rotation.x = w * 0.52 - r * 0.18
			needles.position.z = 0.07 - w * 0.05 + r * 0.13
			needles.scale = Vector3(1.0, 1.0, 1.0 - 0.18 * w + 0.75 * r)
		"willow":
			var screen := model.get_node("FrondScreen") as Node3D
			var grow:=maxf(.01,model.scale.x)
			var planting:=w if action_key in ["mantle_plant",""] else 0.0
			var open:=1.0 if active_field else planting
			screen.rotation.x = lerpf(-.93+.65*r,0.0,open)
			screen.position=Vector3(0,1.28,lerpf(.14,.70,open))/grow
			screen.scale = Vector3(lerpf(.38,1.0,open),lerpf(.75,1.0,open),1.0)/grow
		"colossus":
			var torso := model.get_node("RootTorso") as Node3D
			var slam := action_key in ["slam","slam_recovery"]
			var arm:Node3D=torso.get_node("BoulderArm")
			torso.rotation.y = 0.40 * w - 0.30 * r if not slam else 0.0
			torso.position.y=.80-.16*r if action_key=="slam_recovery" else .80
			torso.get_node("LogArm").rotation.y = -0.95 * w + 0.55 * r if not slam else 0.0
			arm.rotation.x = -1.65*w if action_key=="slam" else 0.0
			arm.get_node("HeavyStone").position=Vector3(.33,-.29,.19)
			arm.get_node("ImpactOrigin").position=Vector3(.33,-.50,.19)
			var span:=Vector3(.30,-.28,.11)
			var binding:MeshInstance3D=arm.get_node("Binding0")
			binding.position=span*.5
			binding.scale=Vector3(.15,span.length(),.15)
			binding.quaternion=Quaternion(Vector3.UP,span.normalized())
		"wasp":
			var float_body := model.get_node("FlightBody") as Node3D
			var rings := float_body.get_node("ShellSweep") as Node3D
			if action_key=="husk_ring":
				float_body.position.y=.28 if active_field else lerpf(1.0,.28,maxf(w,r))
				var spread:=1.0+.35*w+1.2*r
				rings.scale=Vector3(spread,1.0,spread)
				rings.rotation.y=roll_radians*(1.0+2.3*maxf(w,r))
			else:
				float_body.position.y = .24 if active_field else 1.0 + 0.30 * w - 0.78 * r
				rings.rotation.y = roll_radians
				rings.scale = Vector3.ONE * (1.0 + 0.14 * w)
		"broodmother":
			var hatch := model.get_node("Mound/HatchCap") as Node3D
			hatch.position.y = 0.48 + 0.22 * w - 0.10 * r
			hatch.scale = Vector3.ONE * (1.0 + 0.32 * w - 0.12 * r)
		"stalkling":
			var stem:=model.get_node("Stalk") as Node3D
			stem.rotation.x=-.48*w+.24*r
			stem.position.y=.30-.20*w+.08*r
			for side in [-1.0,1.0]:
				var leg:=model.get_node("LegLeft" if side<0 else "LegRight") as Node3D
				leg.rotation.x=sin(roll_radians*2.25)*side*.42*(1.0-maxf(w,r))-.40*w+.20*r
		"hollowback":
			var pod := model.get_node("Pod") as Node3D
			var directional:=action_key in ["coil_lash_left","coil_lash_right"]
			var exposed:=0.0 if action_key=="coil_idle" else maxf(w,r)
			for i in 6:
				pod.get_node("Shell%d/Plate" % i).rotation.x = -0.80 * exposed
			var lashes := pod.get_node("Tendrils") as Node3D
			lashes.visible = exposed > 0.0
			for i in 3:
				var whip:=lashes.get_node("Lash%d" % i) as Node3D
				var side:float=-1.0 if action_key=="coil_lash_left" else 1.0
				var selected:bool=directional and i==(0 if side<0.0 else 1)
				whip.visible=(selected and retract<.995) if directional else true
				whip.position=Vector3(side*.18,0,.08) if selected else Vector3.ZERO
				whip.rotation.y=side*(.62*w-.38*r*(1.0-retract)) if selected else TAU*i/3.0
				whip.rotation.z=side*.16*w if selected else 0.0
				whip.rotation.x=(-.65*w-.13*r*(1.0-retract)) if selected else ((.55*w-.60*r) if i==posmod(spore_index,3) else .15*exposed)
				whip.scale=Vector3(1.0,1.0,1.0+.66*w+2.2*r*(1.0-retract)) if selected else Vector3.ONE
		"lantern_lure":
			var mouth := model.get_node("PitcherBody/Mouth") as Node3D
			var bite_tell := w if action_key == "bite" else 0.0
			mouth.get_node("JawUpper").rotation.x = -0.65 * bite_tell
			mouth.get_node("JawLower").rotation.x = 0.70 * bite_tell
			var lure:=model.get_node("LureStalk") as Node3D
			var pulse_tell:=0.0 if action_key in ["bite","bite_recovery"] else w
			lure.rotation.x = 0.32 * pulse_tell - (0.0 if action_key=="bite_recovery" else 0.23 * r)
			lure.get_node("Lantern").scale=Vector3(.28,.36,.28)*(1.0+.45*pulse_tell)
			model.get_node("PitcherBody").rotation.x=.16*r if action_key=="bite_recovery" else -.12*bite_tell
		"seamroot":
			var roil := model.get_node("RootBundle") as Node3D
			var braid := roil.get_node("BraidedLash") as Node3D
			var lashing:=action_key=="lash"
			roil.position.y=0.23-0.30*w+0.16*r if not lashing else 0.23+0.12*w
			roil.scale=Vector3(1.0-.22*w,1.0+.12*r,1.0-.22*w) if not lashing else Vector3.ONE
			braid.visible=lashing and maxf(w,r)>.01
			braid.rotation.x=-.44*w+1.15*r if lashing else 0.0
			braid.rotation.z=.38*w-.25*r if lashing else 0.0
			braid.scale=Vector3(1.0,1.0+1.4*r,1.0) if lashing else Vector3.ONE
		"spore_widow":
			var runners := model.get_node("WeftMass/RunnerCoils") as Node3D
			runners.rotation.y = -0.22 * w + 0.25 * r
			runners.scale = Vector3.ONE * (1.0 - 0.19 * w + 0.08 * r)
		"pallbearer":
			var body:=model.get_node("FungalBody") as Node3D
			var bloom := body.get_node("TetherBloom") as Node3D
			var rite:=action_key=="grave_rite"
			body.scale=Vector3(1.0+.09*w,1.0-.32*w-.16*r,1.0+.09*w) if rite else Vector3.ONE
			bloom.rotation.x = -0.65 * w + 0.38 * r if rite else -.3*w+.4*r
			bloom.scale = Vector3(1.0-.14*w, 1.0-.16*w-.10*r, 1.0-.14*w) if rite else Vector3.ONE
		"graft_thief":
			var claw := model.get_node("LowBody/GrabClaw") as Node3D
			claw.rotation.x = -0.5 * w + 0.32 * r
			claw.position.z = 0.30 + (0.12 * w if action_key == "grab" else 0.0)
			(model.get_node("LowBody/CarrySocket") as Node3D).visible=active_field
		"ashen_hart":
			var bole := model.get_node("CharredBole") as Node3D
			var bough:=bole.get_node("BurningBough") as Node3D
			var blast:=action_key=="threshold_blast"
			bough.rotation.y = -.50 - .66 * w + 1.66 * r if not blast else -.36
			bough.rotation.x = -.40 * w + .12 * r if not blast else -.85*w
			bole.rotation.z = .11 * w - .08 * r
			model.get_node("PlantingRoots").scale = Vector3(1.0+.17*w,1.0,1.0+.17*w)
			var hot:Node3D=bole.get_node("ThresholdCore")
			hot.visible=spore_index>0 or blast
			hot.scale=Vector3(.31,.57,.12)*(1.0+.10*spore_index+.24*w*float(blast))
			bole.get_node("ThresholdCrack1").visible=spore_index>=1
			bole.get_node("ThresholdCrack2").visible=spore_index>=2
		"glasscap":
			var crown := model.get_node("TwistedTree/WiltCrown") as Node3D
			crown.scale = Vector3.ONE * (1.0 + 0.19 * w - 0.07 * r)
			crown.get_node("OriginalBloom").visible = action_key != "copy"
			var charge:=crown.get_node("SpellCharge") as Node3D
			charge.visible=action_key in ["wilt_windup","wilt_manifest","wilt_link"] and w>.04
			charge.scale=Vector3.ONE*(.20+.20*w)* (1.75 if action_key=="wilt_manifest" else 1.25 if action_key=="wilt_link" else 1.0)
		"root_choir":
			var bundle := model.get_node("ReedBundle") as Node3D
			var weight:=1.35 if action_key=="choir_charged" else .7 if action_key=="choir_chain" else 1.0
			bundle.rotation.x = (-0.34 * w + 0.25 * r)*weight
			for i in 7:
				bundle.get_node("Reed%d" % i).rotation.z = (float(i % 3) - 1.0) * 0.15 * w*weight
