extends SceneTree

const Art = preload("res://assets/terrain_m02/terrain_art_direction.gd")
const RootMeshes = preload("res://assets/terrain_m02/terrain_root_mesh.gd")
const Layout = preload("res://assets/terrain_m02/terrain_feature_layout.gd")
const Scenery = preload("res://assets/terrain_m02/revised/scenery_art.gd")
const Preview = preload("res://assets/terrain_m02/terrain_preview.tscn")
var failed := false

func _initialize() -> void:
	call_deferred("run")

func _check(value: bool, message: String) -> void:
	if not value:
		failed = true
		printerr("FAIL: ", message)

func run() -> void:
	var scene := Preview.instantiate()
	root.add_child(scene)
	var modes := scene.get_node("%Rendering") as OptionButton
	var baseline := scene.get_node("%Example") as OptionButton
	_check(baseline.item_count == 4 and modes.item_count == 12 and modes.get_item_text(11) == "M10",
		"four presets and all twelve modes through M10 are available")
	var distinct := {}
	for biome in 4:
		scene.show_example(biome, [117, 241, 517, 823][biome], 1, false)
		var profile := Art.profile(biome)
		_check(not distinct.has(profile.leaf), "each biome has its own canopy color")
		distinct[profile.leaf] = true
		var initial := Layout.digest(scene.enclosed_layout)
		var digest := Layout.digest(scene.botanical_layout)
		_check(digest == Layout.digest(Art.placements(scene.enclosed_layout, biome)), "botanical placement is deterministic")
		for key in ["paths", "water", "clearings", "rocks", "enclosure"]:
			_check(scene.botanical_layout[key] == scene.enclosed_layout[key], "style preserves footprint: " + key)
		var styles := {}
		for item in scene.botanical_layout.plants:
			styles[item.kind] = true
		for kind in ["tree", "sapling", "fern", "shrub", "grass"]:
			_check(styles.has(kind), "preview supplies " + kind)
		_check(styles.has("wine_fern") == (biome == 3), "wine fern belongs to Hollow")
		_check(scene.hearth.visible == (biome == 0) and scene.tree.visible == (biome == 0), "Heart belongs to the Garden")
		for mode in [0, 1, 0]:
			modes.select(mode)
			modes.item_selected.emit(mode)
			var canopy: Array = scene.enclosure_view.trees if mode == 1 else scene.enclosure_view.botanical_canopies[biome]
			_check(scene.enclosure_view.get_child(0).multimesh.mesh in canopy, "mode binds the expected canopy kit")
			var layout: Dictionary = scene.botanical_layout if mode == 0 else scene.enclosed_layout
			_check_scenery(scene.feature_view, layout, mode == 0)
			_check(scene.legacy_heart.visible == (mode == 1) and scene.botanical_heart.visible == (mode == 0), "Heart comparison swaps the exact model")
			_check(Layout.digest(scene.enclosed_layout) == initial and Layout.digest(scene.botanical_layout) == digest,
				"mode selection does not change placement or M05 layout")
		var medium := RootMeshes.botanical(0, "tree", profile, biome)
		var small := RootMeshes.botanical(0, "sapling", profile, biome)
		_check(medium.get_aabb().size.x > small.get_aabb().size.x and medium.get_aabb().size.z > small.get_aabb().size.z,
			"medium tree and sapling have distinct silhouettes")
		print("M06_BOTANICAL_DIGEST ", biome, " ", digest)
	scene.free()
	if not failed:
		print("PASS: authored scenery, preview botanical comparisons, four art profiles and distinct silhouettes")
	quit(1 if failed else 0)

func _check_scenery(view: Node3D, layout: Dictionary, botanical: bool) -> void:
	var plants := 0
	var grass := 0
	for node: MultiMeshInstance3D in view.vegetation.get_children():
		plants += node.multimesh.instance_count
		var key := str(node.get_meta("asset_key"))
		if key.begins_with("grass_") or key.begins_with("botanical_grass_"):
			grass += node.multimesh.instance_count
			var expected: String = "botanical_grass_" if botanical else "grass_"
			_check(key.begins_with(expected), "M06 switches the procedural grass kit")
		else:
			_check(_uses_authored_mesh(view.scenery, node), "vegetation uses the integrated scenery mesh: " + key)
	_check(plants == layout.plants.size() and grass > 0, "vegetation batches cover the selected layout and include grass")
	var stones := 0
	for node: MultiMeshInstance3D in view.rocks.get_children():
		stones += node.multimesh.instance_count
		_check(_uses_authored_mesh(view.scenery, node, "scenery_rock_"), "rocks use the integrated scenery mesh")
	_check(stones == layout.rocks.size() and stones > 0, "rock batches cover the selected layout")

func _uses_authored_mesh(scenery: Scenery, node: MultiMeshInstance3D, prefix := "scenery_") -> bool:
	var key := str(node.get_meta("asset_key"))
	if not key.begins_with(prefix):
		return false
	var material := node.material_override as ShaderMaterial
	if material == null or material.shader != Scenery.SURFACE:
		return false
	for model: String in Scenery.MODELS:
		if key.ends_with("_%s_false" % model) and node.multimesh.mesh == scenery.asset(model).mesh:
			return true
	return false
