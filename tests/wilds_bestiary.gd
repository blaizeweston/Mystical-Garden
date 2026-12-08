extends SceneTree
const Bestiary = preload("res://wilds_bestiary.gd")
const Character = preload("res://character_profile.gd")
const Enemies = preload("res://enemy_catalog.gd")
const Orchard = preload("res://tests/support/orchard_case.gd")
const Clock = preload("res://combat_clock.gd")
const ModelView = preload("res://ui/gameplay/bestiary_model_view.gd")

var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> bool:
	if not ok:
		failed = true
		printerr("FAIL Wilds Bestiary: ",label)
	return ok


func run() -> void:
	if not check(Orchard.isolated("wilds_bestiary"),"disposable validation root required"):
		quit(1)
		return
	var game: Node = load("res://world.tscn").instantiate()
	var base := "user://release-fixtures/bestiary-"+Crypto.new().generate_random_bytes(6).hex_encode()
	game.progress.path = base+".garden"
	game.local_character.path = base+".character"
	game.guest_character.path = base+".guest"
	game.settings_path = base+".settings"
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	Clock.begin_stepped(30000)
	if check(Orchard.start(game),"ordinary generation starts the Orchard boss"):
		exercise(game)
		check_models(game)
	Clock.end_stepped()
	game.free()
	if not failed: print("PASS: live Wilds Bestiary discovery, visibility, rendered enemies, profile isolation and persistence")
	quit(int(failed))


func exercise(game: Node) -> void:
	var actor: Dictionary = game.players[1]
	var life = actor[game.PlayerLifecycle.STATE]
	var boss := Enemies.get_kind(game.enemy_kind)
	var point: Vector3 = game.tactics.position
	var far := Orchard.at_range(game,point,12.0)
	var near := Orchard.at_range(game,point,3.0)
	if not check(near.is_finite() and far.is_finite(),"reachable sight locations"): return
	var profile: RefCounted = game.local_character
	var rows: Control = game.ui.get_node("%BestiaryEntries")
	var empty: Control = game.ui.get_node("%BestiaryEmpty")
	actor.pos = far
	game._process(.05)
	game.ui.toggle_panel("session")
	game.ui.get_node("%BestiaryButton").pressed.emit()
	check(game.ui.panel_is_open("bestiary") and empty.visible and rows.get_child_count()==0 and profile.bestiary_seen.is_empty(),"out-of-sight boss stays undiscovered and no rows leak")
	actor.pos = near
	actor[game.PlayerLifecycle.STATE] = life.fall()
	game._process(.05)
	check(profile.bestiary_seen.is_empty(),"a fallen traveler cannot acquire discoveries")
	actor[game.PlayerLifecycle.STATE] = life
	game.set_meta(&"developer_garden",{})
	game._process(.05)
	check(profile.bestiary_seen.is_empty(),"developer sightings do not count")
	game.remove_meta(&"developer_garden")
	game.ui.ensure_panel("bestiary")
	game._process(.05)
	check(game.stage.foe.visible and profile.bestiary_seen==[boss.id],"a visible generated boss is discovered")
	var viewer: Control = game.ui.get_node("%BestiaryModel")
	var name_label: Label = game.ui.get_node("%BestiaryName")
	check(not empty.visible and rows.get_child_count()==1 and rows.get_child(0).text==boss.name
		and name_label.text==boss.name,"open journal refreshes with one name and the actual encountered boss")
	var pivot: Node3D = viewer.get("_pivot")
	if not check(is_instance_valid(pivot),"encountered boss opens a model viewer"): return
	var initial := pivot.rotation.y
	game.ui.get_node("%BestiaryRight").pressed.emit()
	check(not is_equal_approx(pivot.rotation.y,initial),"the rotation button turns the displayed boss")
	game._process(.05)
	check(profile.bestiary_seen==[boss.id] and rows.get_child_count()==1,"continued sight does not duplicate a record")
	game.encounter.clear_scouts()
	var scout := Enemies.get_kind(0)
	game.encounter.register_scout(game.make_scout(0,near+Vector3(0,0,.8),1))
	game._process(.05)
	check(profile.bestiary_seen==[boss.id,scout.id] and rows.get_child_count()==2,"visible ordinary foes use the same discovery path")
	check(name_label.text==boss.name and not is_equal_approx(pivot.rotation.y,initial),"a new discovery keeps the old selection and orientation")
	for button: Button in rows.get_children():
		if button.text == scout.name: button.pressed.emit()
	check(name_label.text==scout.name and is_equal_approx(pivot.rotation.y,initial),"choosing a different enemy opens its centered default pose")
	check(game.guest_character.bestiary_seen.is_empty() and not profile.data.has("bestiary_seen"),"discoveries remain outside shared character data")
	check(game.character_dirty and game.save_local_character(),"ordinary character save persists new sightings")
	var restored := Character.new()
	restored.path = profile.path
	check(restored.load_profile()==OK and restored.bestiary_seen==profile.bestiary_seen,"reopening restores known enemies")
	var legacy := Character.new()
	legacy.path = profile.path+".legacy"
	check(legacy.save_profile()==OK and legacy.load_profile()==OK and legacy.bestiary_seen.is_empty(),"a save with no journal starts empty")
	check(Bestiary.normalize_seen([boss.id,boss.id,"",null,"retired_kind"])==[boss.id,"retired_kind"],"legacy journal IDs survive a round trip without duplicates")
	check(Bestiary.entries(Bestiary.normalize_seen(["retired_kind"])).is_empty(),"missing catalog entries do not produce placeholders")


func check_models(game: Node) -> void:
	var viewer = game.ui.get_node("%BestiaryModel")
	game.ui.ensure_panel("bestiary")
	var catalog := Enemies.combat_all()
	for kind in catalog.size():
		var entry: Dictionary = catalog[kind]
		game.ui.present_bestiary(Bestiary.entries([str(entry.id)]))
		var pivot: Node3D = viewer.get("_pivot")
		var model: Node3D = viewer.get("_model")
		if not check(is_instance_valid(model) and model.get_parent()==pivot, "%s uses a catalog model" % entry.name): continue
		for quarter in 4:
			var box := ModelView.visible_model_bounds(model,pivot)
			check(box.has_volume() and box.get_center().length() < .0002 and pivot.position.is_zero_approx(),
				"%s stays centered at quarter turn %d" % [entry.name,quarter])
			for tick in 6: viewer.turn(1)
	var pivot: Node3D = viewer.get("_pivot")
	var angle := pivot.rotation.y
	var begin := InputEventMouseButton.new()
	begin.button_index = MOUSE_BUTTON_LEFT
	begin.pressed = true
	viewer._gui_input(begin)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(43,0)
	viewer._input(drag)
	check(not is_equal_approx(angle,pivot.rotation.y),"drag rotates around the fixed pivot")
	game.ui.close_panels()
	check(not viewer.is_processing_input(),"closing the overlay stops the drag")
