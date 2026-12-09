extends SceneTree

const Gate = preload("res://persistence_writer_integration.gd")
const Guarded = preload("res://guarded_title_session.gd")
const Progress = preload("res://progress.gd")
const Transactions = preload("res://game_transaction.gd")
const Inventory = preload("res://inventory_model.gd")

var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> bool:
	if not ok:
		failed = true
		printerr("FAIL older-save assignment: ", message)
	return ok


func until(predicate: Callable) -> bool:
	var timeout := Time.get_ticks_msec() + 10000
	while not predicate.call() and Time.get_ticks_msec() < timeout: await process_frame
	return predicate.call()


func run() -> void:
	set_meta(Gate.VALIDATION_ROUTE, true)
	if not check(Gate.default_route(self), "the fixture requires a disposable guarded save root"):
		quit(1)
		return
	var menu = preload("res://main_menu.tscn").instantiate()
	menu.import_legacy = false
	root.add_child(menu)
	current_scene = menu
	await exercise(menu)
	if is_instance_valid(current_scene): current_scene.free()
	await process_frame
	if not failed: print("PASS: older-save assignment, stale confirmation, exact inventory transfer and backup")
	quit(int(failed))


func exercise(menu: Node) -> void:
	if not check(Guarded.completed(Guarded.outcome(menu.storage.new_world_guarded(0,false,"","Willowrest")))
		and Guarded.completed(Guarded.outcome(menu.characters.create_guarded(0,"Rowan",2,[]))), "create isolated Garden and traveler"): return
	var legacy := Progress.new()
	legacy.path = menu.storage.paths(0).garden
	if not check(legacy.load_garden() == OK, "open the fixture Garden"): return
	legacy.stock[0] = 4
	legacy.personal_parts[1] = 3
	legacy.reserve(Inventory.SHARED_OWNER).stock[0] = 7
	if not check(Transactions.committed(legacy.save_garden_guarded()), "commit historical unassigned inventory"): return
	menu.select_slot(0)
	menu.select_character(0)
	menu.launch(false)
	var prompt := menu.find_child("OlderSaveReview",false,false) as ConfirmationDialog
	if not check(prompt != null and prompt.visible and prompt.get_cancel_button().has_focus(),
		"guarded launch waits at the Review Card"): return
	var profile_path: String = menu.characters.paths(0).character
	var profile_before := FileAccess.get_file_as_bytes(profile_path)

	legacy.garden_name = "Upper Willowrest"
	legacy.stock[0] = 5
	if not check(Transactions.committed(legacy.save_garden_guarded()), "change Garden while its earlier version is reviewed"): return
	var current_bytes := FileAccess.get_file_as_bytes(legacy.path)
	prompt.get_ok_button().pressed.emit()
	await process_frame
	prompt = menu.find_child("OlderSaveReview",false,false) as ConfirmationDialog
	if not check(current_scene == menu and prompt != null and prompt.visible and FileAccess.get_file_as_bytes(legacy.path) == current_bytes
		and FileAccess.get_file_as_bytes(profile_path) == profile_before, "a stale review cannot change either save"): return
	if not check(prompt.find_child("OlderSaveSource",true,false).text == "Upper Willowrest"
		and prompt.find_child("OlderSaveDestination",true,false).text == "Rowan · Ranger", "fresh review identifies the revised Garden and exact traveler"): return
	prompt.get_ok_button().pressed.emit()
	if not check(await until(func(): return current_scene != menu and current_scene.has_method("seed_reserve")), "new confirmation enters the Garden"): return
	var game = current_scene
	var mine: Dictionary = game.seed_reserve(game.players[1])
	check(game.progress.legacy_personal_owner == game.local_character.identity and mine.stock[0] == 5 and mine.parts[1] == 3,
		"only the reviewed inventory moves to the chosen traveler")
	check(game.progress.reserve(Inventory.SHARED_OWNER).stock[0] == 7 and game.progress.stock[0] == 0,
		"shared stock stays in the Garden and unassigned stock clears once")
	check(FileAccess.get_file_as_bytes(legacy.path + ".pre-portable-inventory-v1.bak") == current_bytes,
		"backup preserves the reviewed pre-assignment bytes")
	var game_id: int = game.get_instance_id()
	game.return_to_main_menu()
	check(await until(func(): return not is_instance_id_valid(game_id) and current_scene.has_method("continue_game")),
		"release the verified save checkout")
