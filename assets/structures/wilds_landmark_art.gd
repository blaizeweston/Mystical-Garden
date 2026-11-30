extends RefCounted
## Presentation only: authored geometry and stable sockets, with local
## climate tint and the viewer's Returning Root availability.
const Art = preload("res://assets/structures/structure_art.gd")
const Surface = preload("res://assets/structures/wilds_landmark.gdshader")

static func mount(owner: Node3D, kind: String) -> Node3D:
	var art := Art.mount(owner, kind)
	for body: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		for index in body.mesh.get_surface_count():
			var original := body.get_active_material(index) as StandardMaterial3D
			if original == null: continue
			var skin := ShaderMaterial.new()
			skin.shader = Surface
			skin.set_shader_parameter("pigment", original.albedo_texture)
			skin.set_shader_parameter("normal_map", original.normal_texture)
			skin.set_shader_parameter("surface_pack", original.roughness_texture)
			skin.set_shader_parameter("returning_root", kind == "returning_root")
			body.set_surface_override_material(index, skin)
			owner.set_meta("landmark_skin", skin)
	return art

static func socket(art: Node3D, name: String) -> Vector3:
	var node := art.find_child(name, true, false) as Node3D
	assert(node != null, "Missing landmark socket " + name)
	return art.get_parent().to_local(node.global_position)

static func tint(owner: Node3D, weights: Vector3) -> void:
	var skin: ShaderMaterial = owner.get_meta("landmark_skin")
	if skin.get_shader_parameter("biome_mix") != weights:
		skin.set_shader_parameter("biome_mix", weights)

static func root_feedback(owner: Node3D, available: bool, pulse: float) -> void:
	var skin: ShaderMaterial = owner.get_meta("landmark_skin")
	skin.set_shader_parameter("available", 1.0 if available else 0.0)
	skin.set_shader_parameter("deposit_pulse", pulse)
