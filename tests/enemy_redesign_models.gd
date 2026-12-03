extends SceneTree
## Model fixture only: exercises authored pivot names and per-actor transforms.
## It does not certify a kit, combat implementation or real-game integration.
const Models = preload("res://enemy_redesign_prototype_models.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL enemy redesign models: ", message)


func run() -> void:
	var appdata := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path()
	var fixture := OS.get_environment("MYSTICAL_ENEMY_PROTOTYPE_FIXTURE_ROOT").replace("\\", "/").simplify_path()
	var validation := OS.get_environment("MYSTICAL_VALIDATION_RESULT").replace("\\", "/")
	check(not appdata.is_empty() and user_dir.to_lower().begins_with(appdata.to_lower() + "/")
		and (fixture == appdata or "/validation/runs/" in validation), "disposable application-data root verified")
	if failed:
		quit(1)
		return
	check(not Models.supports("root_shepherd") and not Models.supports("orchard"),
		"reserved legacy and boss identities are not replaced")
	for id in Models.INITIAL_IDS:
		var actor := Models.make_model(id)
		check(actor != null, "%s has a valid stand-in" % id)
		if actor == null:
			continue
		root.add_child(actor)
		check(actor.get_meta("prototype_enemy_id") == id, "%s preserves catalog identity" % id)
		check(actor.find_child("EnemyCore", true, false) != null, "%s retains core model convention" % id)
		var mesh_count := actor.find_children("*", "MeshInstance3D", true, false).size()
		check(mesh_count > 0, "%s has visible geometry" % id)
		Models.pose(actor, 1.0, 0.0, 1.5, false, 0)
		match id:
			"rootbound": check(is_equal_approx(actor.get_node("RollingKnot").rotation.x, 1.5)
				and actor.get_node("RollingKnot").scale.y < 1.0, "Brambleknot tightens and rolls")
			"nightbloom": check(actor.get_node("SporeCrown/Spore0").visible
				and not actor.get_node("SporeCrown/Spore1").visible, "first crown spore is distinct")
			"orchid": check(actor.get_node("BellCrown/SpitCharge").visible
				and actor.get_node("BellCrown/Rim0/Valve").rotation.x > 0.0, "Blightbell closes its rim")
			"bellcap": check(actor.get_node("PollenCrown/PollenCharge").visible,
				"Pollenveil's buildup is separate from active roots")
		Models.pose(actor, 1.0, 0.0, 1.5, false, 1)
		if id == "nightbloom":
			check(not actor.get_node("SporeCrown/Spore0").visible
				and actor.get_node("SporeCrown/Spore1").visible, "second crown spore is distinct")
		Models.pose(actor, 0.0, 1.0, 2.0, true)
		match id:
			"rootbound": check(is_equal_approx(actor.get_node("BraceRoots").scale.x, 1.0),
				"Brambleknot brakes with bracing roots")
			"orchid": check(not actor.get_node("BellCrown/SpitCharge").visible
				and actor.get_node("BellCrown/Rim0/Valve").rotation.x < -0.5, "Blightbell releases then opens")
			"bellcap": check(is_equal_approx(actor.get_node("PlantingRoots").scale.x, 1.0)
				and actor.get_node("PollenCrown/PollenCharge").visible, "active field pose is driven by a supplied fact")
		Models.pose(actor, 0.0, 0.0, 0.0, false)
		if id == "bellcap":
			check(not actor.get_node("PollenCrown/PollenCharge").visible
				and actor.get_node("PlantingRoots").scale.x < 1.0, "field end retracts and clears the visual")
		check(actor.find_children("*", "MeshInstance3D", true, false).size() == mesh_count,
			"%s repeated pose does not allocate model meshes" % id)
		var second := Models.make_model(id)
		check(second != null and second != actor, "%s actors own separate transforms" % id)
		if second != null:
			Models.pose(second, 1.0, 1.0, 3.0, true)
			if id == "rootbound":
				check(is_zero_approx(actor.get_node("RollingKnot").rotation.x),
					"posing a second Brambleknot leaves the first at rest")
			second.free()
		actor.free()
	if not failed and "--prototype-preview" in OS.get_cmdline_user_args():
		await preview(fixture)
	print("PASS: four botanical prototype models, independent pivots and bounded allocations" if not failed
		else "FAIL: enemy redesign models")
	quit(1 if failed else 0)


func preview(folder: String) -> void:
	check(not folder.is_empty() and DisplayServer.get_name() != "headless", "preview is graphical and isolated")
	if failed:
		return
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#273123")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#e2e0c6")
	environment.environment.ambient_light_energy = 0.66
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -42, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color("#696344")
	ground.material_override.roughness = 1.0
	world.add_child(ground)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.5
	world.add_child(camera)
	camera.position = Vector3(3.3, 14, 14)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var actors: Array[Node3D] = []
	var names := ["Brambleknot", "Nightbloom", "Blightbell", "Pollenveil"]
	for i in Models.INITIAL_IDS.size():
		var actor := Models.make_model(Models.INITIAL_IDS[i])
		world.add_child(actor)
		actor.position = Vector3(-5.4 + 3.6 * i, 0, 0)
		actors.append(actor)
		var label := Label3D.new()
		label.text = names[i]
		label.font_size = 36
		label.pixel_size = 0.012
		label.outline_size = 8
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		world.add_child(label)
		label.position = actor.position + Vector3(0, 0.05, 0.9)
	for phase in ["rest", "windup", "recovery"]:
		for actor in actors:
			Models.pose(actor, 1.0 if phase == "windup" else 0.0,
				1.0 if phase == "recovery" else 0.0,
				1.0 if phase == "recovery" else 0.0, phase == "recovery")
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image != null and image.save_png(folder.path_join("prototype-" + phase + ".png")) == OK,
			"rendered prototype " + phase)
	world.free()
