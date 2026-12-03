extends RefCounted
## Presentation-only botanical stand-ins. Their pivots accept a resolved phase;
## they never choose targets, advance attacks, apply damage or alter collision.
## The approved source model can replace a stand-in without changing the kit.

const INITIAL_IDS := ["rootbound", "nightbloom", "orchid", "bellcap"]
const BARK := Color("#523a27")
const ROOT_TIP := Color("#9c774b")
const THORN := Color("#c7ab7a")
const SPORE := Color("#c9ed79")
const PETAL := Color("#c88346")
const PALE_PETAL := Color("#edc88f")
const TOXIC := Color("#859940")
const BELL := Color("#604d32")

# Mesh/material resources are cached by primitive parameters. Actors own only
# their own transforms; no per-frame material or mesh creation is necessary.
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}


static func supports(identity: String) -> bool:
	return identity in INITIAL_IDS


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
	var crown := _pivot(model, "SporeCrown", Vector3(0.0, 2.48, 0.0))
	for i in 2:
		var spore := _oval(crown, "Spore%d" % i, Vector3(-0.22 + i * 0.44, 0.0, 0.0),
			Vector3(0.24, 0.24, 0.24), Color("#bd92ff"), 0.65)
		spore.visible = false
	_pivot(crown, "ProjectileOrigin", Vector3(0.0, 0.05, 0.08))
	return true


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


## Set a visual pose from already resolved game facts. Fractions are normalized
## by the eventual presentation adapter using the authoritative event clock.
## This function intentionally never creates a projectile, hazard or area.
static func pose(model: Node3D, windup: float, recovery: float, roll_radians: float,
		active_field: bool = false, spore_index: int = 0) -> void:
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
				spore.visible = w > 0.0 and i == clampi(spore_index, 0, 1)
				spore.scale = Vector3.ONE * (0.12 + 0.12 * w)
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
