extends RefCounted

## The GLB is a mesh library. Scene transforms belong to the Garden, Wilds and
## field presenters. Index once, then mount only the requested growth stage.
const COLLECTION := preload("res://assets/garden/plant_growth.glb")
static var _meshes: Dictionary = {}
static var _pigment := StandardMaterial3D.new()


static func build(species_id: String, stage: int, flowering: bool) -> Node3D:
	if _meshes.is_empty():
		# The importer preserves COLOR_0 but leaves vertex tint off on the
		# embedded material. Share a two-sided leaf finish across every stage.
		_pigment.vertex_color_use_as_albedo = true
		_pigment.roughness = 0.8
		_pigment.cull_mode = BaseMaterial3D.CULL_DISABLED
		var library := COLLECTION.instantiate()
		for item: MeshInstance3D in library.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(item.name)] = item.mesh
		library.free()
	var plant := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Botanical"
	body.material_override = _pigment
	body.mesh = _meshes["%s_%d" % [species_id, stage]]
	plant.add_child(body)
	if flowering and stage == 3:
		var heads := MeshInstance3D.new()
		heads.name = "SeedHeads"
		heads.material_override = _pigment
		heads.mesh = _meshes["seed_heads"]
		heads.position.y = body.mesh.get_aabb().end.y - 0.08
		plant.add_child(heads)
	return plant
