extends "res://tests/rejoin_card_coop.gd"

const Growth = preload("res://garden_growth_service.gd")
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")
const Participation = preload("res://expedition_participation.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var host := args[0] == "host"
	if not host:
		var data := OS.get_environment("APPDATA").path_join("guest")
		DirAccess.make_dir_recursive_absolute(data.path_join(OS.get_user_data_dir().get_file()))
		OS.set_environment("APPDATA",data)
	guarded = OS.get_environment("MYSTICAL_REJOIN_GUARDED") != "0"
	if guarded: set_meta(Gate.VALIDATION_ROUTE,true)
	sync_root = "res://.godot/disconnected_party_" + args[1]
	DirAccess.make_dir_recursive_absolute(sync_root)
	var menu = preload("res://main_menu.tscn").instantiate()
	menu.import_legacy = false
	menu.restore_last_selection = false
	menu.restore_last_character = false
	root.add_child(menu)
	current_scene = menu
	if host:
		var garden: bool = Guarded.completed(Guarded.outcome(menu.storage.new_world_guarded(0,false,"","Willowrest"))) \
			if guarded else menu.storage.new_world(0,false,"Willowrest") == OK
		if check(create_profile(menu,0,"Host",0) and garden,"host fixture setup"):
			await host_case(menu)
	elif check(create_profile(menu,ORIGINAL_SLOT,"Rowan",2),"guest fixture setup"):
		await guest_case(menu)
	if not failed: print("PASS: disconnected party ", args[0])
	quit(int(failed))


func host_case(menu: Node) -> void:
	start_host(menu)
	var game = current_scene
	if not check(game != menu and game.network_session.role() == "Host", "host starts"): return
	if not game.heart_awakened():
		if game.stage.experimental_garden == null:
			game.progress.awaken()
		else:
			game.players[1].pos = Vector3(0,0,1.5)
			game.act(1,false)
	if not check(game.heart_awakened(), "the Heart opens the gate"): return
	var opening: Array = Growth.projection(game,1).pending
	if not opening.is_empty():
		if not check(Growth.acknowledge(game,1,str(opening[0].sequence)), "opening is acknowledged"): return
	mark("hosting")
	if not check(await until(func(): return seen("guest-ready") and not guest_identity(game).is_empty()), "guest is admitted"): return
	var peer: int = game.players.keys().filter(func(id): return id != 1)[0]
	var identity := guest_identity(game)
	for actor: Dictionary in game.players.values():
		var tree = game.Classes.connected_tree(int(actor.frame))
		actor.character[tree.profile_key] = tree.state([tree.nodes[0].id])
		actor.pos = game.stage.gate_position()
	game.expedition_transitions.enter(1)
	if not check(await until(func(): return game.participation.contains(peer)), "both players enter the Wilds"): return
	var party = UIFixture.control(game,"player_hud").party_panel
	if not check(await until(func(): return party.rows.any(func(row): return row.id == peer and row.has("hp"))), "host begins with a live row"): return

	# A projected third traveler lets the connected guest verify the absent row
	# over the real details stream before dropping their own connection.
	var absent := {"peer": 7, "run": game.participation.run_id(),
		"actor": {"character": {"name": "Ash"}, "frame": 2, "party_slot": 2, "bag": {"private": true}}}
	game.parked_explorers["fixture"] = absent
	if not check(await until(func(): return seen("guest-locked-return")), "guest reviews exit before the shared unlock"): return
	game.progress.heart.unlock_direct("checkpoint_deposit")
	if not check(await until(func(): return seen("guest-saw-row")), "the absent row reaches a connected guest"): return
	game.parked_explorers.erase("fixture")
	var original_slot := Session.slot_for(game.players[peer])
	game.network_session.transport().disconnect_peer(peer)
	if not check(await until(func(): return game.parked_explorers.has(identity) and party.rows.size() == 1 \
		and disconnected(party.rows[0],"Rowan")), "host sees just the disconnected row after genuine transport loss"): return
	check(party.rows[0].slot == original_slot, "the disconnected row keeps its party order")
	mark("parked")
	if not check(await until(func(): return seen("guest-rejoined") and game.parked_explorers.is_empty() and party.rows.size() == 1 \
		and party.rows[0].name == "Rowan" and party.rows[0].has("hp")), "rejoining replaces the row with live health"): return
	peer = party.rows[0].id
	game.network_session.transport().disconnect_peer(peer)
	if not check(await until(func(): return game.parked_explorers.has(identity) and party.rows.size() == 1 \
		and disconnected(party.rows[0],"Rowan")), "the resumed traveler can disconnect again"): return
	game.expedition_transitions.abandon(1)
	check(await until(func(): return not game.participation.active() and game.parked_explorers.is_empty() \
		and party.rows.is_empty() and not party.visible), "settlement removes the disconnected row")
	mark("settled")
	game.return_to_main_menu()
	await process_frame


func guest_case(menu: Node) -> void:
	if not check(await until(func(): return seen("hosting")), "host is available"): return
	menu.refresh_characters()
	menu.select_character(ORIGINAL_SLOT)
	menu.request_ip_join()
	menu.apply_network_settings("127.0.0.1", Network.DEFAULT_PORT, true)
	var game = current_scene
	if not check(game != menu and await until(func(): return game.network_session.role() == "Guest" \
		and game.network_session.join_phase().is_empty()), "initial admission completes"): return
	mark("guest-ready")
	if not check(await until(func(): return game.party_travel_state().get("kind","") == "depart"), "guest sees the departure vote"): return
	game.send_travel_ready(false)
	var party = UIFixture.control(game,"player_hud").party_panel
	if not check(await until(func(): return party.visible and party.rows.any(func(row): return disconnected(row,"Ash"))),
		"connected guest sees the host's disconnected row without HP or readiness"): return
	game.request_main_menu()
	var return_card := game.ui.find_child("ReturnCard",true,false) as ConfirmationDialog
	var root_note := return_card.find_child("ReturnCardRootNote",true,false) as Label
	if not check(return_card.visible and not root_note.is_visible_in_tree(), "guest Return Card hides the locked research"): return
	mark("guest-locked-return")
	if not check(await until(func(): return root_note.is_visible_in_tree()),
		"host research updates the open guest Return Card using the shared Heart state"): return
	return_card.get_cancel_button().pressed.emit()
	if not check(await until(func(): return not return_card.visible), "guest can keep exploring"): return
	mark("guest-saw-row")
	var original := game.get_instance_id()
	if not check(await until(func(): return seen("parked") and not is_instance_id_valid(original)), "losing transport closes the old session"): return
	menu = current_scene
	if not check(menu.rejoin_card.is_visible_in_tree(), "the Rejoin Card is available"): return
	menu.rejoin_card.find_child("RejoinGarden",true,false).pressed.emit()
	game = current_scene
	var rejoining := game.get_instance_id()
	var resumed := game != menu and await until(func():
		var active = instance_from_id(rejoining)
		return active != null and active.network_session.role() == "Guest" and active.network_session.join_phase().is_empty() \
			and Participation.is_wild(active.players.get(active.local_player_id(),{})))
	if not resumed:
		var reason: String = game.status if is_instance_valid(game) and game != menu else current_scene.rejoin_card.find_child("RejoinStatus",true,false).text
		check(false,"the same traveler rejoins the active Wilds: " + reason)
		return
	mark("guest-rejoined")
	check(await until(func(): return seen("settled") and not is_instance_id_valid(rejoining)), "host retires the disconnected seat at settlement")


func disconnected(row: Dictionary, name: String) -> bool:
	return row.name == name and row.class_name == "Ranger" and row.get("disconnected",false) \
		and not row.has("hp") and not row.has("ready")
