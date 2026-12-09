extends SceneTree

const Network = preload("res://network_settings.gd")
const Session = preload("res://network_session.gd")
const Gate = preload("res://persistence_writer_integration.gd")
const Guarded = preload("res://guarded_title_session.gd")
const ORIGINAL_SLOT := 1
const OTHER_SLOT := 2

var sync_root: String
var failed := false
var guarded := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var role := args[0]
	if role=="guest":
		var data := OS.get_environment("APPDATA").path_join("guest")
		DirAccess.make_dir_recursive_absolute(data.path_join(OS.get_user_data_dir().get_file()))
		OS.set_environment("APPDATA",data)
	guarded = OS.get_environment("MYSTICAL_REJOIN_GUARDED") != "0"
	if guarded: set_meta(Gate.VALIDATION_ROUTE, true)
	sync_root = "res://.godot/rejoin_card_" + args[1]
	DirAccess.make_dir_recursive_absolute(sync_root)
	var menu = preload("res://main_menu.tscn").instantiate()
	menu.import_legacy = false
	menu.restore_last_selection = false
	menu.restore_last_character = false
	root.add_child(menu)
	current_scene = menu
	if role == "host":
		var garden: bool = Guarded.completed(Guarded.outcome(menu.storage.new_world_guarded(0, false, "", "Willowrest"))) if guarded else menu.storage.new_world(0, false, "Willowrest") == OK
		if check(create_profile(menu, 0, "Host", 0) and garden, "host fixture setup"):
			await host_case(menu)
	else:
		if check(create_profile(menu, ORIGINAL_SLOT, "Rowan", 2) and create_profile(menu, OTHER_SLOT, "Mira", 1), "guest fixture setup"):
			await guest_case(menu)
	if not failed: print("PASS: Rejoin Card ", role)
	quit(1 if failed else 0)


func host_case(menu: Node) -> void:
	start_host(menu)
	var first = current_scene
	if not check(first != menu and first.network_session.role() == "Host", "first host session starts"): return
	mark("host-live")
	if not check(await until(func(): return seen("guest-ready")), "guest joins first host"): return
	var first_guest := guest_identity(first)
	if not check(not first_guest.is_empty(), "host records the first traveler"): return
	var reopened = first
	if guarded:
		for peer in first.players:
			if peer != first.HOST: first.network_session.transport().disconnect_peer(peer)
		if not check(await until(func(): return seen("retry-canceled")), "guarded guest handles transport loss"): return
	else:
		var first_instance := first.get_instance_id()
		first.return_to_main_menu()
		if not check(await until(func(): return current_scene.get_instance_id() != first_instance and seen("retry-canceled")), "host is offline through the cancelled rejoin"): return
		menu = current_scene
		start_host(menu)
		reopened = current_scene
		if not check(reopened != menu and reopened.network_session.role() == "Host", "same Garden reopens on the same UDP port"): return
	mark("host-reopened")
	if not check(await until(func(): return seen("guest-rejoined")), "guest reconnects through the card"): return
	check(guest_identity(reopened) == first_guest, "host receives the same profile identity after restart")
	mark("host-checked")
	check(await until(func(): return seen("finished")), "guest can leave normally after the rejoin")
	reopened.return_to_main_menu()
	await process_frame


func guest_case(menu: Node) -> void:
	if not check(await until(func(): return seen("host-live")), "host available"): return
	menu.refresh_characters()
	menu.select_character(ORIGINAL_SLOT)
	var identity: String = menu.character_summary(ORIGINAL_SLOT).identity
	menu.request_ip_join()
	menu.apply_network_settings("127.0.0.1", Network.DEFAULT_PORT, true)
	var first = current_scene
	if not check(first != menu and await until(func(): return first.network_session.role() == "Guest" and first.network_session.join_phase().is_empty()), "initial admission completes"): return
	mark("guest-ready")
	var first_instance := first.get_instance_id()
	if not check(await until(func(): return current_scene.get_instance_id() != first_instance), "lost transport returns to title"): return
	await process_frame
	menu = current_scene
	var card = menu.rejoin_card
	if not check(card.is_visible_in_tree() and card.find_child("RejoinTraveler", true, false).text == "Rowan", "disconnect opens Rowan’s Rejoin Card"): return
	var endpoint := Network.format_endpoint("127.0.0.1", Network.DEFAULT_PORT)
	check(card.find_child("RejoinEndpoint", true, false).text == endpoint, "card retains the host’s exact address and port")
	check(card.find_child("RejoinInventoryHold", true, false).visible == guarded, "only checked-out inventory shows the custody note")
	menu.select_character(OTHER_SLOT)
	card.find_child("RejoinGarden", true, false).pressed.emit()
	var cancelled = current_scene
	if not check(cancelled != menu and cancelled.active_character_slot == ORIGINAL_SLOT and cancelled.session_world.join_pending(), "Rejoin ignores a different roster selection and starts Crossing Card progress"): return
	var cancelled_instance := cancelled.get_instance_id()
	cancelled.ui.find_child("CancelConnection", true, false).pressed.emit()
	if not check(await until(func(): return current_scene.get_instance_id() != cancelled_instance), "cancel returns to title"): return
	await process_frame
	menu = current_scene
	card = menu.rejoin_card
	check(card.is_visible_in_tree() and "cancelled" in card.find_child("RejoinStatus", true, false).text, "cancel keeps the Rejoin Card and its feedback")
	mark("retry-canceled")
	if not check(await until(func(): return seen("host-reopened")), "host can restart with guest waiting on the card"): return
	var before_bytes := FileAccess.get_file_as_bytes(menu.characters.paths(ORIGINAL_SLOT).character)
	var different_bytes := FileAccess.get_file_as_bytes(menu.characters.paths(OTHER_SLOT).character)
	var file := FileAccess.open(menu.characters.paths(ORIGINAL_SLOT).character, FileAccess.WRITE)
	file.store_buffer(different_bytes)
	file.close()
	var rejoin: Button = card.find_child("RejoinGarden", true, false)
	rejoin.pressed.emit()
	check(current_scene == menu and rejoin.disabled and "unavailable" in card.find_child("RejoinStatus", true, false).text,
		"a replaced slot explains the block and cannot connect as a different traveler")
	file = FileAccess.open(menu.characters.paths(ORIGINAL_SLOT).character, FileAccess.WRITE)
	file.store_buffer(before_bytes)
	file.close()
	menu._refresh_rejoin_card()
	check(not rejoin.disabled, "returning the original traveler makes rejoin available")
	rejoin.pressed.emit()
	var reopened = current_scene
	if not check(reopened != menu and await until(func(): return reopened.network_session.role() == "Guest" and reopened.network_session.join_phase().is_empty()), "Rejoin reaches the restarted host"): return
	check(reopened.guest_character.identity == identity and reopened.network_session.port() == Network.DEFAULT_PORT, "the bound traveler and endpoint carry through real admission")
	mark("guest-rejoined")
	if not check(await until(func(): return seen("host-checked")), "host confirms the same traveler"): return
	var reopened_instance := reopened.get_instance_id()
	reopened.return_to_main_menu()
	if not check(await until(func(): return current_scene.get_instance_id() != reopened_instance), "voluntary exit returns to title"): return
	check(not current_scene.rejoin_card.is_visible_in_tree(), "a completed crossing does not leave a stale Rejoin Card")
	mark("finished")


func create_profile(menu: Node, slot: int, traveler: String, class_id: int) -> bool:
	if guarded:
		return Guarded.completed(Guarded.outcome(menu.characters.create_guarded(slot, traveler, class_id, [])))
	return menu.characters.create(slot, traveler, class_id, []) == OK


func start_host(menu: Node) -> void:
	menu.select_character(0)
	menu.select_slot(0)
	menu.host_choice.button_pressed = true
	menu.continue_game()


func guest_identity(game: Node) -> String:
	for peer in game.players:
		if peer != game.HOST:
			return Session.identity_for(game.players[peer])
	return ""


func until(predicate: Callable) -> bool:
	var expires := Time.get_ticks_msec() + 11000
	while not predicate.call() and Time.get_ticks_msec() < expires:
		await process_frame
	return predicate.call()


func mark(key: String) -> void:
	var file := FileAccess.open(sync_root.path_join(key), FileAccess.WRITE)
	file.store_string("ready")
	file.close()


func seen(key: String) -> bool:
	return FileAccess.file_exists(sync_root.path_join(key))


func check(ok: bool, message: String) -> bool:
	if not ok:
		failed = true
		printerr("FAIL: ", message)
	return ok
