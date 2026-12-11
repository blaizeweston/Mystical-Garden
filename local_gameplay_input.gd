extends RefCounted
## Route local events and menu intentions through the world's existing entry points.
## Godot callbacks stay on Game so specialized worlds can override them.
const Settings = preload("res://app_settings.gd")
const Participation = preload("res://expedition_participation.gd")
const Session = preload("res://network_session.gd")
const DeveloperMode = preload("res://developer_mode.gd")
const AbilityAim = preload("res://ability_aim.gd")
const CardActions = preload("res://card_active_actions.gd")


static func input(world: Node, event: InputEvent) -> void:
	if _join_input(world, event): return
	if DeveloperMode.workbench_input(event) and DeveloperMode.toggle_workbench(world):
		world.get_viewport().set_input_as_handled()
		return
	if is_instance_valid(world.developer_workbench) and world.developer_workbench.visible:
		if event.is_action_pressed("session_menu"): world.developer_workbench.toggle(); world.get_viewport().set_input_as_handled()
		return
	if AbilityAim.release_event(world,event):
		world.get_viewport().set_input_as_handled()
		return
	if world.ui.cinematic_active():return
	if world.settings_dialog!=null and world.settings_dialog.visible: return
	if world.ui.session_navigation_open() and not event.is_action_pressed("session_menu"):
		if world.ui.session_shortcut(event): world.get_viewport().set_input_as_handled()
		return
	if world.stage != null and world.stage.experimental_garden != null and world.stage.experimental_garden.build_input(event):
		world.get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("run_summary") and world.ui.summary_input(event,world.network_session.role()!="Connecting" and not world.returning_to_title
			and Participation.is_wild(world.players.get(world.local_player_id(),{}))):
		world.get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("session_menu"):
		world.ui.menu_input()
	elif event.is_action_pressed("pack_menu"):
		world.ui.toggle_panel("pack")
	elif event.is_action_pressed("workbench"):
		world.ui.toggle_panel("loadout")
	elif event.is_action_pressed("progression"):
		world.ui.toggle_panel("progression")
	elif event.is_action_pressed("field_guide"):
		world.ui.toggle_panel("guide")
	else:
		return
	world.get_viewport().set_input_as_handled()


static func _join_input(world: Node, event: InputEvent) -> bool:
	if not world.session_world.join_pending(): return false
	if event.is_action_pressed("session_menu") or event.is_action_pressed("ui_cancel"):
		world.get_viewport().set_input_as_handled()
		ui_request(world, "cancel_connection", {})
	return true


static func unhandled_key_input(world: Node, event: InputEvent) -> void:
	if _join_input(world, event): return
	if is_instance_valid(world.developer_workbench) and world.developer_workbench.visible: return
	if world.ui.session_navigation_open(): return
	if world.stage.experimental_garden != null and world.stage.experimental_garden.placement_input(event):
		world.get_viewport().set_input_as_handled()
		return
	if world.ui.cinematic_active():return
	if world.settings_dialog!=null and world.settings_dialog.visible: return
	if world.stage.experimental_garden != null and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
		if world.stage.experimental_garden.can_view_development():
			world.stage.experimental_garden.open_development()
			world.get_viewport().set_input_as_handled()
			return
	world.mouse_controls.frame(world)
	if world.ui.panel_is_open("checkpoint"):
		for index in Settings.CHECKPOINT_INPUTS.size():
			if event.is_action_pressed(Settings.CHECKPOINT_INPUTS[index]):
				world.ui.choose_checkpoint(str(index))
				world.get_viewport().set_input_as_handled()
				return
	if world.ui.is_overlay_open():
		return
	if CardActions.input_event(world,event):
		world.get_viewport().set_input_as_handled()
		return
	if AbilityAim.input_event(world,event):
		world.get_viewport().set_input_as_handled()
		return
	var local_player: Dictionary=world.players.get(world.HOST if world.multiplayer.is_server() else world.multiplayer.get_unique_id(),{})
	if not Participation.is_wild(local_player):
		for old_action in ["research","experiment","catalyst","graft","donate","select_donation","trait","frame","expand_plot"]:
			if event.is_action_pressed(old_action): return
		if event.is_action_pressed("craft") and world.nearby_plot(local_player.get("pos",Vector3.INF))<0: return
	if event.is_action_pressed("interact"):
		world.send_action(false)
	elif event.is_action_pressed("pouch"):
		if Participation.is_wild(local_player) and world.InventoryModel.quick_pouch_options(world.inventory_ui_data()).size() > 1:
			world.ui.toggle_panel("pack")
		else:
			world.send_garden_action("pouch")
	elif event.is_action_pressed("research"):
		world.send_garden_action("research")
	elif event.is_action_pressed("flower"):
		world.get_node("GardenInteractions").flower_shortcut()
	elif event.is_action_pressed("water_plant") and not Participation.is_wild(local_player):
		world.get_node("GardenInteractions").water_shortcut()
		world.get_viewport().set_input_as_handled()
	elif event.is_action_pressed("catalyst"):
		world.send_garden_action("catalyst")
	elif event.is_action_pressed("craft"):
		world.send_garden_action("craft")
	elif event.is_action_pressed("expand_plot"):
		world.send_garden_action("expand_plot")
	elif event.is_action_pressed("extract"):
		world.send_garden_action("extract")
	elif event.is_action_pressed("graft"):
		world.send_garden_action("graft")
	elif event.is_action_pressed("donate"):
		world.open_deposit_menu()
	elif event.is_action_pressed("select_donation"):
		world.send_garden_action("select_donation")
	elif event.is_action_pressed("trait"):
		world.send_garden_action("trait")
	elif event.is_action_pressed("frame"):
		world.send_garden_action("frame")
	elif event.is_action_pressed("dodge"):
		var direction := Input.get_vector("left", "right", "up", "down")
		if world.multiplayer.is_server():
			world.dodge_player(world.HOST, direction)
		elif world.network_session.role() == "Guest":
			world.request_dodge.rpc_id(world.HOST, direction)


static func ui_request(world: Node, command: String, data: Dictionary) -> void:
	# Presentation requests go through the same authorized domain operations as keys/RPCs.
	match command:
		"settings":
			world.mouse_controls.release(world)
			world.settings_dialog.begin(world.app_settings)
		"save":
			if world.persistence_session.is_blocked() and not world.persistence_session.is_guarded():
				world.recover_departure_cleanup()
			else: world.save_progress(world.HOST,"Garden saved.")
		"host": world.request_host_session()
		"join": world.request_ip_join()
		"leave":
			if world._continuable() or world.network_session.role()=="Guest" and Participation.is_wild(world.players.get(world.local_player_id(),{})):
				world.save_and_quit(false)
			elif not world.expedition_transitions.request_guest_exit(Session.Exit.SESSION):
				world.session_world.leave("Back in your own Garden.")
		"save_quit": world.save_and_quit(false)
		"arena_open":
			if FileAccess.file_exists("res://neural_arena/arena_entry.gd"): load("res://neural_arena/arena_entry.gd").open_from(world)
		"title": world.request_main_menu()
		"confirm_abandon": world.send_garden_action("abandon_run")
		"confirm_title": world.return_to_main_menu()
		"cancel_connection":
			if not world.session_world.join_pending(): return
			world.network_session.cancel_join()
			world.connection_rejected("Connection cancelled. Your character is preserved.")
		"refresh_bestiary": preload("res://wilds_bestiary.gd").present(world)
		"ready": world.send_travel_ready(bool(data.unready))
		"checkpoint": world.send_garden_action(world.affinity_checkpoint_action(int(data.revision),str(data.choice)))
		"bank":
			world.send_garden_action(str(data.get("command","")))
		"refresh_progression": world.ui.present_progression(world.progression_ui_data(data))
		"close_progression":
			if bool(data.from_crafting) and world.at_weapon_gate(world.players.get(world.local_player_id(),{})): world.open_gate_preparation()
			else: world.ui.close_panels()
		"refresh_inventory": world.ui.present_inventory(world.inventory_ui_data())
		"refresh_loadout": world.ui.present_loadout(world.loadout_ui_data())
		"refresh_summary": world.ui.present_summary(world.run_summary_ui_data())
		"inventory_transfer": world.send_inventory_action("transfer",str(data.source),str(data.target),str(data.item),int(data.quantity))
		"inventory_withdrawals":world.send_garden_action("inventory_withdrawals:"+str(int(data.allowed)))
		"garden_action": world.send_garden_action(str(data.action))
		"altar_action": world.send_altar_action(str(data.operation),data.draft.duplicate(true),int(data.revision))
		"depart":
			if world.party_travel_state().get("ready",false): world.send_travel_ready(true)
			else: world.send_garden_action("depart")
		"inventory_drop": world.send_inventory_action("drop",str(data.source),"",str(data.item),int(data.quantity))
