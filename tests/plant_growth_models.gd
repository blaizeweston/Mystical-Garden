extends "res://tests/garden_layout_persistence.gd"
## Exercise the public crop projection, including consumers outside the Garden.
const Seeds = preload("res://seed_catalog.gd")
const Flora = preload("res://wild_flora.gd")
const Stage = preload("res://stage.gd")
const Stations = preload("res://assets/terrain_m02/garden_station_art.gd")


func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/") or OS.get_environment("MYSTICAL_VALIDATION_RUN").is_empty():
		quit(3)
		return
	var game := await world()
	if game == null:
		quit(2)
		return
	var library: Node = preload("res://assets/garden/plant_growth.glb").instantiate()
	check_library(game.stage, library)
	check_garden(game, library)
	check_wilds(game.stage, library)
	check_fields(game.stage, library)
	library.free()
	game.free()
	if not failed:
		print("PASS: ", Seeds.DEFINITIONS.size(), " species, all growth stages, Garden snapshots, Wilds harvest, lure and field visuals")
	quit(int(failed))


func expected(library: Node, key: String) -> Mesh:
	var source := library.find_child(key, true, false) as MeshInstance3D
	check(source != null and source.mesh != null, "missing authored mesh " + key)
	return source.mesh if source != null else null


func check_library(stage: Stage, library: Node) -> void:
	var seen := {}
	var pigment: BaseMaterial3D
	var heads := expected(library, "seed_heads")
	for index in Seeds.DEFINITIONS.size():
		var id: String = Seeds.DEFINITIONS[index].id
		for growth in 4:
			var key := "%s_%d" % [id, growth]
			var plant := stage.build_crop(index, growth, false)
			var mesh := expected(library, key) as ArrayMesh
			var body := plant.get_node_or_null("Botanical") as MeshInstance3D
			check(mesh != null and body != null and body.mesh == mesh, "shared species and stage mesh " + key)
			check(not seen.has(mesh), "distinct growth model " + key)
			seen[mesh] = true
			if mesh != null and mesh.get_surface_count() == 1:
				check((mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) != 0, "painted surface " + key)
				check(mesh.get_aabb().has_volume() and mesh.get_aabb().is_finite(), "nonempty finite bounds " + key)
				if body != null and body.mesh != null:
					var material := body.get_active_material(0) as BaseMaterial3D
					check(material != null and material.vertex_color_use_as_albedo, "vertex pigment displayed " + key)
					if pigment == null: pigment = material
					check(material == pigment, "shared pigment material " + key)
			else:
				check(false, "one draw surface " + key)
			check(not plant.has_node("SeedHeads") and plant.find_children("*","CollisionObject3D",true,false).is_empty(), "decorative crop " + key)
			plant.free()
		var flowering := stage.build_crop(index, 3, true)
		var kernels := flowering.get_node_or_null("SeedHeads") as MeshInstance3D
		check(kernels != null and kernels.visible and kernels.mesh == heads, "flowering snapshot keeps seed heads " + id)
		flowering.free()


func check_garden(game: Node, library: Node) -> void:
	var stage: Stage = game.stage
	var index := Seeds.index_of("thorn_bloom")
	game.players[1].pos = stage.bed_position(0)
	game.seed_reserve(game.players[1]).stock[index] += 1
	if not game.cultivation.plant_seed(1, 0, index):
		check(false, "plant a real crop in the first starter bed")
		return
	var duration := float(Seeds.DEFINITIONS[index].grow_seconds)
	var previous: MeshInstance3D
	for growth in 4:
		game.progress.advance_growth(duration * [0.0, 0.3, 0.35, 0.4][growth])
		var snapshot: PackedByteArray = game.progress.plot_snapshot()
		var beds: Array = game.Progress.decode_plots(snapshot)
		stage.update_plots(beds)
		check(not is_instance_valid(previous), "old growth released on stage transition")
		var bed: Node3D = stage.rendered_beds[0].node
		previous = bed.find_child("Botanical", true, false) as MeshInstance3D
		check(previous != null and previous.mesh == expected(library, "thorn_bloom_%d" % growth), "snapshot projects growth %d" % growth)
		if previous == null: return
		check(previous.global_position.is_equal_approx(stage.bed_position(0) + Vector3.UP * Stations.BED_SOIL_HEIGHT), "crop rooted in the soil")
		stage.display_plot_water(0, true)
		stage.update_plots(beds.duplicate(true))
		check(is_instance_valid(previous) and game.progress.plot_snapshot() == snapshot, "watering visuals and repeat snapshots preserve crop")
	check(game.cultivation.harvest(1, 0), "harvest a mature starter crop")
	stage.update_plots(game.Progress.decode_plots(game.progress.plot_snapshot()))
	check(not is_instance_valid(previous) and stage.rendered_beds[0].node.find_child("Botanical", true, false) == null, "harvest clears crop")


func check_wilds(stage: Stage, library: Node) -> void:
	var flora := Flora.new()
	var index := Seeds.index_of("lantern_moss")
	flora.begin("floor", func(): return {"species":index, "position":Vector3.ZERO})
	stage.show_wild_flora(flora.view("host"), Vector3.ZERO, true)
	var mature := stage._wild_specimen
	var lure := stage.make_lantern_lure(index)
	check(mature.get_node("Botanical").mesh == expected(library, "lantern_moss_3"), "wild specimen is mature")
	check(lure.crop.get_node("Botanical").mesh == mature.get_node("Botanical").mesh and lure.crop.scale == mature.scale, "concealed Lanternmaw mimics the same specimen")
	lure.root.free()
	check(flora.collect("floor", "host", Vector3.ZERO, func(_a, _b): return true, func(_kind): return true), "host claims specimen")
	stage.show_wild_flora(flora.view("guest"), Vector3.ZERO, true)
	check(not is_instance_valid(mature) and stage._wild_specimen.get_node("Botanical").mesh == expected(library, "lantern_moss_2"), "party sees picked growth")
	stage.show_wild_flora({}, Vector3.ZERO, false)
	check(stage._wild_specimen == null, "leaving the floor removes the specimen")


func check_fields(stage: Stage, library: Node) -> void:
	var effects := stage.get_node("CombatEffects")
	var shapes := {"growth_zone":"whispervine", "tide_zone":"tide_lily", "luring_snare_zone":"dream_poppy"}
	for shape in shapes:
		var event := {"kind":"field","shape":shape,"id":1,"from":[0,0,0],"to":[1,0,0],"color":"ffffff","duration":1.0,"reach":1.5}
		effects.sync([event], [], "field", Vector3.ZERO)
		var plant: Node3D = effects.active[1].growth
		check(plant.get_node("Botanical").mesh == expected(library, shapes[shape] + "_2"), "field reuses young growth " + shape)
		effects.clear()
