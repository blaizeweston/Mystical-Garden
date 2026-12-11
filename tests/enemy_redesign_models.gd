extends SceneTree
## Prototype model/identity fixture: exercises per-actor transforms and the
## approved ordinary catalog selection, not each kit's combat execution.
const Models = preload("res://enemy_redesign_prototype_models.gd")
const Catalog = preload("res://enemy_catalog.gd")
const DISPLAY_NAMES := {
	"rootbound": "Brambleknot", "nightbloom": "Nightbloom", "orchid": "Blightbell",
	"bellcap": "Pollenveil", "gallhorn": "Mouldmass", "thornmaw": "Wickerthorn",
	"willow": "Mantlefern", "colossus": "Rootwrought Colossus", "wasp": "Huskwhorl",
	"broodmother": "Sporemidden", "hollowback": "Coilpod", "lantern_lure": "Lanternmaw",
	"seamroot": "Seamroot", "spore_widow": "Thornweft", "pallbearer": "Gravegraft",
	"graft_thief": "Hookthief", "ashen_hart": "Cinderbole", "glasscap": "Wiltshade",
	"root_choir": "Chorusreed"
}
const SPECIAL_PREVIEW := {"colossus": "slam", "lantern_lure": "bite", "seamroot": "lash",
	"graft_thief": "grab", "ashen_hart": "threshold_blast"}
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL enemy redesign models: ", message)


func snapshot(model: Node3D) -> Dictionary:
	var result := {}
	for child in model.find_children("*", "Node3D", true, false):
		var part := child as Node3D
		if str(model.get_path_to(part)).contains("NightbloomMagic"):continue
		result[str(model.get_path_to(part))] = [part.transform, part.visible]
		if part.name=="ThornweftPresentation":result["thornweft_morphs"]=part.weights.duplicate()
		if model.get_meta("prototype_enemy_id","") in ["thornmaw","ashen_hart"] and part is Skeleton3D:
			var poses:Array[Transform3D]=[]
			for index in part.get_bone_count():poses.append(part.get_bone_pose(index))
			result["wicker_bones"]=poses
	return result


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
	_check_imported_body_lifetime()
	var expected: Array = []
	for definition in Catalog.all():
		if not bool(definition.get("boss", false)) and definition.id != "root_shepherd":
			expected.append(definition.id)
		else:
			check(not Models.supports(definition.id), "%s keeps legacy presentation" % definition.id)
	var actual: Array = Models.ROSTER_IDS.duplicate()
	expected.sort()
	actual.sort()
	check(actual.size() == 19 and actual == expected, "all and only authorized regular stable catalog IDs")
	var selection := {}
	var composition := preload("res://wilds_composition.gd")
	var elite := preload("res://elite_enemy.gd")
	var reserved := 10
	check(Catalog.get_kind(reserved).id=="root_shepherd" and preload("res://weapon_parts.gd").index_of("monster:root_shepherd")==41,
		"reserved identity and historical trophy component remain in their published slots")
	for biome in 3:
		var eligible := composition.eligible(biome,60)
		check(not eligible.has(reserved) and not elite.pool(biome,60).has(reserved),"ordinary scout/elite selectors omit reserved identity")
		for kind in eligible: selection[Catalog.get_kind(kind).id]=true
		for stamp in 80:
			for slot in 3:
				check(Catalog.choose(biome,60,slot,stamp)!=reserved,"boss-escort and fallback selector omits reserved identity")
	var selected_ids:=selection.keys()
	selected_ids.sort()
	check(selected_ids==expected,"ordinary eligible pools cover exactly the nineteen approved identities across biomes")
	for id in Models.ROSTER_IDS:
		var actor := Models.make_model(id)
		check(actor != null, "%s has a valid stand-in" % id)
		if actor == null:
			continue
		root.add_child(actor)
		check(actor.get_meta("prototype_enemy_id") == id, "%s preserves catalog identity" % id)
		check(actor.find_child("NightbloomBody" if id=="nightbloom" else "BrambleBody" if id=="rootbound" else "WickerthornBody" if id=="thornmaw" else "HuskwhorlSeed" if id=="wasp" else "CinderboleBody" if id=="ashen_hart" else "ThornweftBody" if id=="spore_widow" else "EnemyCore", true, false) != null, "%s retains the appropriate body model convention" % id)
		var mesh_count := actor.find_children("*", "MeshInstance3D", true, false).size()
		check(mesh_count > 0, "%s has visible geometry" % id)
		check(actor.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"%s has no prototype gameplay collision" % id)
		Models.pose(actor, 0.0, 0.0, 0.0, false)
		var rest := snapshot(actor)
		Models.pose(actor, 1.0, 0.0, 1.5, false, 0)
		check(snapshot(actor) != rest, "%s has visible anticipation articulation" % id)
		match id:
			"rootbound": check(is_equal_approx(actor.get_node("BrambleknotPresentation").roll_phase, 1.5)
				and actor.get_node("BrambleknotPresentation").weights.x==1., "Brambleknot tightens and rolls")
			"nightbloom":
				var rig:Node3D=actor.get_node("NightbloomPresentation")
				check(rig.selected_side==0 and rig.orbs[0].position.is_equal_approx(rig.tips[0].position) and rig.orbs[2].visible,"first charged orb reaches the left vine tip and the third stays visible")
			"orchid": check(actor.get_node("BellCrown/SpitCharge").visible
				and actor.get_node("BellCrown/Rim0/Valve").rotation.x > 0.0, "Blightbell closes its rim")
			"bellcap": check(actor.get_node("PollenCrown/PollenCharge").visible,
				"Pollenveil's buildup is separate from active roots")
		Models.pose(actor, 1.0, 0.0, 1.5, false, 1)
		if id == "nightbloom":
			var rig:Node3D=actor.get_node("NightbloomPresentation")
			check(rig.selected_side==1 and rig.orbs[1].position.is_equal_approx(rig.tips[1].position) and rig.orbs[2].visible,"second charged orb reaches the right vine tip independently")
		Models.pose(actor, 0.0, 1.0, 2.0, true)
		match id:
			"rootbound": check(is_equal_approx(actor.get_node("BrambleknotPresentation").weights.y, 1.0),
				"Brambleknot brakes with bracing roots")
			"orchid": check(not actor.get_node("BellCrown/SpitCharge").visible
				and actor.get_node("BellCrown/Rim0/Valve").rotation.x < -0.5, "Blightbell releases then opens")
			"bellcap": check(is_equal_approx(actor.get_node("PlantingRoots").scale.x, 1.0)
				and actor.get_node("PollenCrown/PollenCharge").visible, "active field pose is driven by a supplied fact")
		Models.pose(actor, 0.0, 0.0, 0.0, false)
		check(snapshot(actor) == rest, "%s restores a neutral pose after release" % id)
		if id == "bellcap":
			check(not actor.get_node("PollenCrown/PollenCharge").visible
				and actor.get_node("PlantingRoots").scale.x < 1.0, "field end retracts and clears the visual")
		check(actor.find_children("*", "MeshInstance3D", true, false).size() == mesh_count,
			"%s repeated pose does not allocate model meshes" % id)
		var second := Models.make_model(id)
		check(second != null and second != actor, "%s actors own separate transforms" % id)
		if second != null:
			if id in ["rootbound","thornmaw","wasp","ashen_hart","spore_widow"]:root.add_child(second)
			Models.pose(second, 1.0, 1.0, 3.0, true)
			check(snapshot(actor) == rest, "%s posing another actor does not mutate this actor" % id)
			if id == "rootbound":
				check(is_zero_approx(actor.get_node("BrambleknotPresentation").roll_phase),
					"posing a second Brambleknot leaves the first at rest")
			second.free()
		actor.free()
	if not failed and "--prototype-preview" in OS.get_cmdline_user_args():
		await preview(fixture)
	print("PASS: nineteen botanical prototype models, distinct resolved-phase pivots and bounded allocations" if not failed
		else "FAIL: enemy redesign models")
	quit(1 if failed else 0)


func _check_imported_body_lifetime() -> void:
	const Displays = preload("res://enemy_display_models.gd")
	var code := Catalog.encode(0, 0, 0) | Catalog.BOTANICAL_PRESENTATION
	const Config = preload("res://encounter_config.gd")
	var campaign := PackedInt32Array()
	campaign.resize(Config.LANDING_X)
	campaign[Config.CAMPAIGN_HEADER - 1] = code
	campaign[Config.CAMPAIGN_HEADER] = code
	Displays.prepare_floor(campaign)
	var actor := Displays.authored(0, code)
	root.add_child(actor)
	var instance: WeakRef = weakref(actor)
	var path: String = preload("res://brambleknot_presentation.gd").ART
	var imported: WeakRef = weakref(ResourceLoader.get_cached_ref(path))
	actor.free()
	check(instance.get_ref() == null and imported.get_ref() != null,
		"replacing the final Brambleknot frees its actor and retains its imported scene")
	var replacement := Displays.authored(0, code)
	root.add_child(replacement)
	check(imported.get_ref() == ResourceLoader.get_cached_ref(path)
		and replacement.get_node("BrambleknotPresentation").loaded,
		"a returning floor instantiates a fresh playable body from the same source")
	replacement.free()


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
	for start in range(0, Models.ROSTER_IDS.size(), 4):
		var page := Node3D.new()
		world.add_child(page)
		var actors: Array[Node3D] = []
		var count := mini(4, Models.ROSTER_IDS.size() - start)
		for i in count:
			var identity: String = Models.ROSTER_IDS[start + i]
			var actor := Models.make_model(identity)
			page.add_child(actor)
			actor.position = Vector3(-1.8 * (count - 1) + 3.6 * i, 0, 0)
			actors.append(actor)
			var label := Label3D.new()
			label.text = DISPLAY_NAMES[identity]
			label.font_size = 36
			label.pixel_size = 0.012
			label.outline_size = 8
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			page.add_child(label)
			label.position = actor.position + Vector3(0, 0.05, 0.9)
		for phase in ["rest", "windup", "recovery"]:
			for actor in actors:
				var identity: String = actor.get_meta("prototype_enemy_id")
				Models.pose(actor, 1.0 if phase == "windup" else 0.0,
					1.0 if phase == "recovery" else 0.0,
					1.0 if phase == "recovery" else 0.0, phase == "recovery", 0,
					str(SPECIAL_PREVIEW.get(identity, "")))
			await process_frame
			await RenderingServer.frame_post_draw
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var filename := "prototype-page%d-%s.png" % [floori(float(start) / 4.0) + 1, phase]
			check(image != null and image.save_png(folder.path_join(filename)) == OK,
				"rendered prototype " + filename)
		page.free()
	world.free()
