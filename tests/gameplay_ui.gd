extends SceneTree
const UI = preload("res://ui/gameplay/gameplay_ui.tscn")
const Settings = preload("res://app_settings.gd")
var failed := false
var requests: Array = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL gameplay UI: ",message)

func _initialize() -> void:
	call_deferred("run")

func control(ui: Node, name: String) -> Variant:
	return ui.find_child(name,true,false)

func keycaps(guide: Node, node_name: String) -> Array:
	return guide.find_child(node_name,true,false).get_children().map(func(label: Label):return label.text)

func offer(revision: int) -> Dictionary:
	var choices: Array = []
	for i in 3:
		choices.append({"title":"Fixture upgrade "+str(i),"scope":"Weapon","unique":false,
			"rarity":"Common","description":"Increases basic attack speed.","preview":"Attack speed: 1.00 → 1.04 attacks/sec",
			"detail":"Each acquired copy retains its contribution.","choice":i,"enabled":true})
	return {"revision":revision,"choices":choices,"closed":false,
		"acquired":0,"reroll_cost":2,"reroll_enabled":true,"reroll_reason":""}

func run() -> void:
	# A standalone scene has no Game, actor, wallet or persistence context.
	var ui = UI.instantiate()
	check(ui.get_node("Surface/Overlay/SessionMenu/Menu/Title").text == "Game Menu"
		and ui.get_node("Surface/Overlay/CheckpointMenu/Checkpoint/Header/Heading/Title").text == "Roots of Strength",
		"a designer can locate and change menu and checkpoint headings directly in the scene")
	Settings.new().apply()
	root.add_child(ui)
	ui.requested.connect(func(command: String, data: Dictionary): requests.append({"command":command,"data":data.duplicate(true)}))
	await process_frame
	check(not ui.is_overlay_open(),"shell starts closed without a world adapter")
	var collection: VBoxContainer = control(ui,"CollectionFeedback")
	var message: String = ui.accept_collection("Picked up Briar Hook.\n+1 Briar Hook")
	check(message=="Picked up Briar Hook." and not ui.accept_collection("Picked up Briar Hook.\n+2 Briar Hook").contains("\n"),
		"collection lines preserve the ordinary feedback message")
	ui.present_feedback(message,false)
	ui.present_hud({"wild":false,"garden_hud":"quiet"},false)
	var hud: Control = control(ui,"PlayerHud")
	check(collection.visible and collection._entries.size()==1 and collection._entries["Briar Hook"].amount.text=="+3"
		and not control(ui,"ToastPanel").visible,"repeat pickups merge into one compact receipt")
	check(is_equal_approx(collection.get_rect().end.x,hud.garden_hud.get_rect().end.x)
		and collection.get_rect().end.y<hud.garden_hud.position.y,"Garden receipt docks above the Storage shortcut")
	var garden: Control = hud.garden_hud
	check(not garden.vessel.visible, "an empty vessel leaves only the Storage shortcut")
	for layout in ["quiet", "ledger"]:
		ui.present_hud({"wild":false,"garden_hud":layout,"water_carried":true,"reduced_motion":true},false)
		await process_frame
		await process_frame
		check(garden.vessel.is_visible_in_tree() and garden.vessel.size.is_equal_approx(garden.storage.size)
			and garden.vessel.get_rect().end.y < garden.storage.position.y,
			"the full-vessel box matches Storage in " + layout)
		check(garden._fill_pulse==null and collection.get_rect().end.y<garden.position.y,
			"reduced motion skips the fill pulse and receipts stay above the complete Garden HUD")
	ui.present_hud({"wild":true,"location":"The Wilds","encounter":"0 foes","carried":0,"pouch":0,"wallet":0,"water_carried":true},false)
	check(not garden.vessel.is_visible_in_tree(), "the Garden vessel marker stays out of the Wilds HUD")
	check(collection.get_rect().end.is_equal_approx(hud.collection_anchor()),"Wilds receipt docks above the satchel")
	collection.present(hud.collection_anchor(),true,true,Time.get_ticks_msec()+3000)
	check(not collection.visible and collection._entries.is_empty(),"old receipts expire without a new message")
	ui.present_hud({"wild":false},false)
	check(not garden.vessel.visible, "a later empty-vessel frame clears the marker")
	var rooted: PanelContainer = control(ui,"SessionMenu")
	var old_padding: Vector2 = rooted.content_padding
	rooted.content_padding = Vector2(30,18)
	check(rooted.get_theme_stylebox("panel").get_content_margin(SIDE_LEFT)==30
		and control(ui,"PackMenu").get_theme_stylebox("panel").get_content_margin(SIDE_LEFT)==20,
		"scene padding uses the shared root artwork without changing other frames")
	rooted.content_padding = old_padding
	ui.toggle_panel("session")
	check(ui.panel_is_open("session") and control(ui,"Resume").has_focus(),"session owns keyboard focus")
	ui.toggle_panel("pack")
	check(ui.panel_is_open("pack") and not control(ui,"SessionMenu").visible,"only the selected frame remains open")
	ui.toggle_panel("pack")
	check(not ui.is_overlay_open(),"repeating a panel request closes it")
	ui.menu_input()
	control(ui,"GuideButton").pressed.emit()
	check(ui.panel_is_open("guide") and control(ui,"CloseGuide").text == "Back to Game Menu", "menu pages identify their return destination")
	control(ui,"CloseGuide").pressed.emit()
	check(ui.panel_is_open("session") and control(ui,"GuideButton").has_focus(), "return restores focus to the opening action")
	ui.toggle_panel("guide")
	check(control(ui,"CloseGuide").text == "Close", "shortcut opens the guide directly")
	ui.menu_input()
	check(not ui.is_overlay_open(), "closing a shortcut page resumes play")
	var guide: TabContainer = control(ui,"GuideReference")
	check(guide.get_tab_count()==3 and guide.get_tab_title(0)=="Controls" and guide.get_tab_title(1)=="Garden"
		and guide.get_tab_title(2)=="Wilds","Quick Reference opens with the three authored sections")
	check(keycaps(guide,"CardActiveOneKeys")==["1"] and keycaps(guide,"CardActiveTwoKeys")==["2"],
		"Additional Skills shows both default numeric bindings")
	check(keycaps(guide,"AttackKeys")==["Space","Left mouse"],"the guide shows primary and alternate inputs")
	ui.toggle_panel("guide")
	await process_frame
	check(guide.get_tab_bar().has_focus(),"the open guide gives keyboard focus to its tabs")
	guide.current_tab=1
	var garden_copy := PackedStringArray()
	for entry: Label in guide.get_node("Garden").find_children("*","Label",true,false):
		garden_copy.append(entry.text)
	var copy: String = "\n".join(garden_copy)
	check(copy.contains("Interact with the Heart") and not copy.to_lower().contains("awaken") and keycaps(guide,"WaterPlantKeys")==["H"],
		"the Garden page lists Interact and direct watering without revealing the Heart event")
	var model := Settings.new()
	model.values.bindings.pack_menu=[{"kind":"key","code":KEY_J}]
	model.values.bindings.water_plant=[{"kind":"mouse","code":MOUSE_BUTTON_XBUTTON1}]
	model.values.bindings.card_active_one=[]
	model.values.bindings.card_active_two=[{"kind":"key","code":KEY_7}]
	model.apply()
	ui.refresh_shortcuts()
	check(keycaps(guide,"PackMenuKeys")==["J"] and control(ui,"InventoryButton").text.ends_with("J")
		and keycaps(guide,"WaterPlantKeys")==["Mouse 4"] and keycaps(guide,"CardActiveOneKeys")==["Unbound"]
		and keycaps(guide,"CardActiveTwoKeys")==["7"],"applied keys, alternate device and cleared bindings refresh all tabs")
	Settings.new().apply();ui.refresh_shortcuts()
	ui.close_panels()
	var external: PanelContainer = ui.create_overlay_panel(Color.WHITE,Vector2.ZERO)
	external.custom_minimum_size = Vector2(1800,1200)
	ui.toggle_external(external)
	await process_frame
	await process_frame
	var bounds := ui.get_node("Surface/Overlay").get_global_rect() as Rect2
	check(external.scale.x < 1.0 and bounds.grow(-20).encloses(external.get_global_rect()), "oversized overlays remain centered within the visible safe area")
	ui.toggle_panel("guide")
	check(not external.visible and ui.panel_is_open("guide"),"feature frames use the same exclusive overlay lifecycle")
	ui.close_panels()
	ui.present_context("E  Heart","Research and class progression")
	check(control(ui,"PromptPanel").visible and control(ui,"DetailLabel").visible,"context appears in the visible HUD")
	ui.toggle_panel("session")
	ui.present_feedback("Save needs reconciliation.",true)
	check(not control(ui,"ToastPanel").visible and control(ui,"MenuNotice").visible,"settlement notice remains visible in the menu")
	ui.toggle_panel("pack")
	ui.present_feedback("Save needs reconciliation.",true)
	check(control(ui,"ToastPanel").visible and control(ui,"ToastPanel").z_index==1,"pending notice remains above other overlays")
	ui.close_panels()
	ui.checkpoint_motion_enabled = func(): return false
	await inspect_card_borders(ui)
	var pulse = control(ui,"CheckpointCards").get_child(0).get_node("Corruption")
	pulse.pulse()
	check(pulse._tween==null,"ambient motion preference leaves the corruption pulse static")
	ui.checkpoint_motion_enabled = Callable()
	ui.close_panels()
	var state := {"hp":50,"max_hp":100,"wild":false,"party":[]}
	ui.present_hud(state,false)
	state.hp=99
	check(control(ui,"PlayerHud").state.hp==50,"HUD retains detached presentation data")
	var shown := offer(37)
	var original := JSON.stringify(shown)
	ui.show_checkpoint_offer(shown,12,3,false)
	var first: Control = control(ui,"CheckpointCards").get_child(0)
	var take: Button = first.find_children("*","Button",true,false).filter(func(button): return "Take upgrade" in button.text)[0]
	var details: Button = first.find_children("*","Button",true,false).filter(func(button): return button.text=="Details")[0]
	details.button_pressed=true
	check(details.text=="Hide details" and first.find_child("CardDetail",true,false).visible and "Each acquired copy" in first.find_child("CardDetail",true,false).text,"Details exposes the offered copy's conditions")
	ui.close_panels()
	ui.toggle_panel("checkpoint")
	check(ui.checkpoint_revision()==37 and requests.is_empty() and JSON.stringify(shown)==original,"reopening neither rolls nor mutates the host offer")
	ui.show_checkpoint_offer(offer(38),10,3,false)
	take.pressed.emit()
	check(requests.back()=={"command":"checkpoint","data":{"revision":37,"choice":"0"}},"an old button cannot claim a replacement offer revision")
	control(ui,"CheckpointReroll").pressed.emit()
	check(requests.back()=={"command":"checkpoint","data":{"revision":38,"choice":"reroll"}},"reroll requests carry the displayed host revision")
	ui.choose_checkpoint("skip")
	check(requests.back().data=={"revision":38,"choice":"skip"},"keyboard and Skip use the same revision-bound intent")
	var empty := offer(39)
	empty.acquired = 13
	empty.choices = []
	ui.show_checkpoint_offer(empty,10,6,false)
	check(control(ui,"CheckpointCards").get_child_count()==0 and not control(ui,"CheckpointReroll").visible
		and control(ui,"CheckpointSkip").text=="Continue at the Gate","a checkpoint with no eligible cards preserves the continue flow")
	check(control(ui,"CheckpointBudget").text == "10 Essence   ·   13 upgrades claimed",
		"checkpoint shows the total acquired without an expedition cap")
	ui.close_panels()
	var ready_check := {"kind":"depart","goal":"The Outer Grove","local_id":2,"ready":false,"can_ready":false,
		"members":[{"id":1,"name":"Briar","class_id":"warden","class_name":"Warden","ready":true},
			{"id":2,"name":"Fern","class_id":"ranger","class_name":"Ranger","ready":false}]}
	ui.present_travel(ready_check)
	var roster: Control = control(ui,"TravelPanel")
	var rows: VBoxContainer = control(ui,"ReadyRosterRows")
	var ready_action: Button = control(ui,"ReadyRosterAction")
	check(roster.visible and control(ui,"ReadyRosterDestination").text=="The Outer Grove"
		and control(ui,"ReadyRosterCount").text=="1 / 2 ready","departure shows the first biome and the tally")
	var local_row := rows.get_child(1).get_child(0)
	check(local_row.get_child(0).text=="Fern" and local_row.get_child(1).text=="You"
		and local_row.get_child(2).text=="Ranger" and local_row.get_child(3).text=="Waiting",
		"roster identifies the local traveler, their class and their host-confirmed readiness")
	check(ready_action.disabled and ready_action.focus_mode==Control.FOCUS_NONE
		and "Return to the gate" in control(ui,"ReadyRosterHint").text,"travel readiness requires gate access and keeps gameplay input")
	ready_check.can_ready = true
	ui.present_travel(ready_check)
	check(not ready_action.disabled and ready_action.text=="Ready at gate","gate access enables the ready action")
	ready_action.pressed.emit()
	check(requests.back()=={"command":"ready","data":{"unready":false}}
		and control(ui,"ReadyRosterCount").text=="1 / 2 ready","the tally waits for the host after the player confirms")
	ready_check.ready = true
	ready_check.members[1].ready = true
	ready_check.can_ready = false
	ready_check.kind = "advance"
	ready_check.goal = "The Hollow Below · Floor 25"
	ui.present_travel(ready_check)
	check(control(ui,"ReadyRosterDestination").text=="The Hollow Below · Floor 25"
		and control(ui,"ReadyRosterCount").text=="2 / 2 ready" and not ready_action.disabled
		and ready_action.text=="Withdraw readiness","advance shows the next floor and allows withdrawal from the current proposal")
	ready_action.pressed.emit()
	check(requests.back()=={"command":"ready","data":{"unready":true}},"withdraw uses the existing readiness request")
	ready_check.hide_card = true
	ui.present_travel(ready_check)
	check(not roster.visible,"a modal hides the readiness controls")
	ready_check.hide_card = false
	ui.present_travel(ready_check)
	ui.toggle_panel("session")
	check(not roster.visible,"opening the game menu hides the roster immediately")
	ui.close_panels()
	ui.present_travel({})
	check(not roster.visible,"an ended ready check stays hidden")
	check_vote_card(ui)
	check_revival_cue(ui)
	ui.present_menu({"session_text":"Solo","role":"Solo","can_host":true,"can_join":true,
		"can_leave":false,"can_save":true,"can_bank":false,"wild":false})
	check(control(ui,"AppearanceMenu")==null and control(ui,"AppearanceButton")==null,"appearance is absent from the Game Menu")
	ui.toggle_panel("session")
	control(ui,"BestiaryButton").pressed.emit()
	check(ui.panel_is_open("bestiary") and requests.back().command=="refresh_bestiary","the Game Menu requests the active character journal")
	check(control(ui,"BestiaryEmpty").visible and control(ui,"BestiaryEntries").get_child_count()==0,"a blank journal offers no entries")
	control(ui,"CloseBestiary").pressed.emit()
	check(ui.panel_is_open("session"),"the Bestiary returns to the Game Menu")
	ui.close_panels()
	ui.present_connection(true,"Checking compatibility · 2 of 4")
	check(control(ui,"ConnectionPanel").visible and "2 of 4" in control(ui,"ConnectionLabel").text,"connection presentation needs no session access")
	ui.present_connection(true,"Loading the host’s Garden","garden",{"traveler":"Rowan","class_name":"Ranger","class_id":"ranger","endpoint":"[2001:db8::29]:32123"})
	var crossing_steps: VBoxContainer = control(ui,"ConnectionSteps")
	check(crossing_steps.get_child_count()==4 and crossing_steps.get_child(2).text.begins_with("✓")
		and crossing_steps.get_child(3).text.begins_with("●") and not control(ui,"ConnectionLabel").visible,
		"Crossing Card shows completion and the current phase without duplicating its label")
	check(control(ui,"CrossingEndpoint").text=="[2001:db8::29]:32123","Crossing Card preserves an IPv6 endpoint and port")
	control(ui,"CancelConnection").pressed.emit()
	check(requests.back().command=="cancel_connection","Crossing Card delegates cancellation to the session")
	ui.present_connection(false,"")
	check(not control(ui,"ConnectionPanel").visible,"completed or cancelled attempts hide the Crossing Card")
	var cargo := [{"label":"Mysterious Seed ×1","name":"Mysterious Seed","quantity":1,"command":"first"},
		{"label":"Thorn Bloom ×4","name":"Thorn Bloom","quantity":4,"command":"second"}]
	ui.show_deposit(cargo,2)
	var picker: ItemList = control(ui,"DepositPick")
	check(control(ui,"RootAllowance").text=="2 deposits left" and control(ui,"RootCarried").text.ends_with("0"),"the root previews the first unit and the researched allowance")
	picker.select(1)
	picker.item_selected.emit(1)
	check(control(ui,"RootSending").text=="Sending 1 × Thorn Bloom" and control(ui,"RootCarried").text.ends_with("3"),"cargo selection updates the projected carried quantity")
	control(ui,"DepositButton").pressed.emit()
	check(requests.back()=={"command":"bank","data":{"command":"second"}} and not ui.is_overlay_open() and cargo[1].quantity==4,"courier submits the selected item without editing inventory")
	ui.show_deposit([],1)
	check(control(ui,"DepositButton").disabled and not control(ui,"RootCarried").visible and control(ui,"KeepExploring").has_focus(),"an empty bag directs focus back to exploration")
	ui.close_panels()
	var session := {"session_text":"Co-op","role":"Guest","can_host":false,"can_join":false,
		"can_leave":true,"can_save":false,"can_bank":false,"wild":true,"can_resume_exit":true}
	ui.present_menu(session)
	ui.toggle_panel("session")
	check(control(ui,"ExitSheetButton").visible and not control(ui,"LeaveButton").visible,"one exit entry point in the Wilds")
	control(ui,"ExitSheetButton").pressed.emit()
	check(ui.panel_is_open("exit") and control(ui,"SuspendExpedition").text=="Disconnect & rejoin later","guest safe exit is available")
	var count := requests.size()
	control(ui,"ReviewAbandonExpedition").pressed.emit()
	check(control(ui,"ExitHeading").text=="Abandon this expedition?" and control(ui,"ConfirmExpeditionExit").visible,"abandonment requires a review")
	var kept_progress: Label = control(ui,"ExitKeptProgress")
	check(not kept_progress.text.contains("Returning Root") and kept_progress.text.contains("Progress earned"),
		"the ordinary abandonment review keeps previous progress without spoiling locked research")
	session.returning_root_unlocked = true
	ui.present_menu(session)
	check(kept_progress.text.contains("Returning Root"), "research updates the open Exit Sheet without a usable root nearby")
	ui.menu_input()
	check(ui.panel_is_open("exit") and not control(ui,"ConfirmExpeditionExit").visible and requests.size()==count,"Escape backs out of review without leaving the run")
	control(ui,"ExitSheetBack").pressed.emit()
	check(not ui.is_overlay_open() and requests.size()==count,"Keep exploring returns to gameplay")
	ui.show_abandon_confirmation()
	control(ui,"ConfirmExpeditionExit").pressed.emit()
	check(requests.back().command=="confirm_abandon","confirmed voluntary exit delegates to the existing transaction")
	session.role="Host"
	session.wild=false
	session.only_absent_explorers=true
	ui.present_menu(session)
	ui.toggle_panel("session")
	control(ui,"ExitSheetButton").pressed.emit()
	check(control(ui,"SuspendExpedition").text=="Save & Quit" and control(ui,"ReviewEndExpedition").visible
		and not control(ui,"ReviewAbandonExpedition").visible,"host can separately close an expedition with only parked seats")
	control(ui,"ReviewEndExpedition").pressed.emit()
	control(ui,"ConfirmExpeditionExit").pressed.emit()
	check(requests.back().command=="confirm_title","ending only parked seats retains the title action")
	ui.close_panels()
	ui.toggle_panel("session")
	session.returning_root_unlocked = false
	session.can_bank = true
	ui.present_menu(session)
	var return_card: ConfirmationDialog = control(ui,"ReturnCard")
	var root_note: Label = control(ui,"ReturnCardRootNote")
	count = requests.size()
	ui.show_title_confirmation()
	check(return_card.visible and return_card.get_cancel_button().has_focus() and not root_note.is_visible_in_tree(),
		"the Return Card starts on Keep exploring and hides the locked research note")
	return_card.get_cancel_button().pressed.emit()
	await process_frame
	check(not return_card.visible and not ui.is_overlay_open() and requests.size()==count,
		"Keep exploring closes both the card and menu without leaving")
	session.returning_root_unlocked = true
	session.can_bank = false
	ui.present_menu(session)
	ui.show_title_confirmation()
	check(root_note.is_visible_in_tree(), "the unlocked note does not require a physical root nearby")
	return_card.get_ok_button().pressed.emit()
	check(requests.size()==count+1 and requests.back().command=="confirm_title","the Return Card delegates the original title action")
	await process_frame
	ui.show_title_confirmation(true)
	check(not return_card.visible and ui.panel_is_open("exit"), "parked-only expeditions retain the separate end review")
	ui.free()
	await process_frame
	if not failed: print("PASS: standalone gameplay UI ownership, exclusive overlays, detached HUD/travel, revision-bound cards, details, exhaustion and confirmed action requests")
	quit(1 if failed else 0)

func check_revival_cue(ui: Node) -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(4, 7, 8)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var cue: Control = control(ui,"InteractionCue")
	var ring: MeshInstance3D = control(ui,"RevivalGroundRing")
	var cost: Label = control(ui,"RevivalCost")
	var target := {"name":"Fern","position":Vector3.ZERO,"height":.9,"width":1.02,"show_name":false,
		"actions":[{"binding":"interact","text":"Revive"}],"revival":{"cost":20,"allowed":true}}
	ui.present_interaction(target,camera,Vector3.ZERO,Vector3.INF)
	check(cue.visible and ring.visible and ring.global_position.is_equal_approx(Vector3.UP * .055)
		and cost.text=="Ally loses 20 max HP" and cost.visible,"revival renders one depth-tested ring and explains who pays")
	var settings = Settings.new()
	settings.values.bindings.interact = [{"kind":"key","code":KEY_F}]
	settings.apply()
	ui.present_interaction(target,camera,Vector3.ZERO,Vector3.INF)
	check(cue._actions[0].get_child(0).text=="F","revival reads the active Interact binding")
	Settings.new().apply()
	ui.toggle_panel("session")
	check(not cue.visible and not ring.visible,"opening a menu hides both parts of the revival cue")
	ui.close_panels()
	target.revival.allowed = false
	target.actions = [{"binding":"","text":"Ally’s max HP is too low"}]
	ui.present_interaction(target,camera,Vector3.ZERO,Vector3.INF)
	check(ring.visible and not cost.visible and not cue._actions[0].get_child(0).visible,"blocked revival marks only the ally and reason")
	ui.present_interaction({},camera,Vector3.ZERO,Vector3.INF)
	check(not cue.visible and not ring.visible,"losing the target hides the ring")
	target.erase("revival")
	target.actions = [{"binding":"interact","text":"Pick up"}]
	ui.present_interaction(target,camera,Vector3.ZERO,Vector3.INF)
	check(cue.visible and not ring.visible and not cost.visible,"unrelated proximity cues never use the revival ring")
	ui.present_interaction({},camera,Vector3.ZERO,Vector3.INF)
	camera.free()


func check_vote_card(ui: Node) -> void:
	var vote := {"kind":"extract","ready":false,"local_id":12,"can_agree":false,
		"members":[{"id":1,"name":"Briar","class_id":"warden","ready":true},
			{"id":12,"name":"Rowan","class_id":"ranger","ready":false},
			{"id":21,"name":"Elowen","class_id":"weaver","ready":true},
			{"id":24,"name":"Sable","class_id":"reaper","ready":false}]}
	ui.present_travel(vote)
	var card: PanelContainer = control(ui,"ExtractionVoteCard")
	var voters: VBoxContainer = control(ui,"ExtractionVoters")
	var agree: Button = control(ui,"ExtractionAgree")
	var decline: Button = control(ui,"ExtractionDecline")
	check(card.visible and not control(ui,"TravelPanel").visible and not ui.is_overlay_open(),
		"extraction is a non-modal card separate from ordinary gate readiness")
	check(voters.get_child_count()==4 and control(ui,"ExtractionCount").text=="2 of 4 agree"
		and voters.get_child(1).get_child(0).get_child(0).text=="Rowan (you)"
		and voters.get_child(1).get_child(0).get_child(1).text=="Waiting","the card shows each named vote and identifies the local traveler")
	check(agree.disabled and not decline.disabled and "Return to the gate" in control(ui,"ExtractionStatus").text
		and agree.focus_mode==Control.FOCUS_NONE,"away from the gate, the card guides the player without taking movement input")
	var hud: Control = control(ui,"PlayerHud")
	var wild := {"wild":true,"location":"The Wilds","encounter":"0 foes","carried":0,"pouch":0,"wallet":0}
	ui.accept_collection("Picked up a Mysterious Seed.\n+1 Mysterious Seed")
	ui.present_hud(wild,false)
	var collection: Control = control(ui,"CollectionFeedback")
	check(card.get_rect().end.y<=hud.collection_anchor().y and collection.get_rect().end.y<card.position.y,
		"pickup receipts stay above the card and the card stays above the satchel")
	ui.present_hud(wild,true)
	var chart: Rect2 = preload("res://exploration.gd").chart_bounds(hud.size,true)
	check(not card.get_rect().intersects(chart) and not card.get_rect().intersects(hud.wilds_skills.get_rect()),
		"the expanded chart, skill bar and vote controls do not overlap")
	vote.can_agree = true
	ui.present_travel(vote)
	check(not agree.disabled and decline.text=="Decline","returning to the gate enables the agreement action")
	agree.pressed.emit()
	check(requests.back()=={"command":"ready","data":{"unready":false}},"the card emits the existing agreement intent")
	vote.ready = true
	vote.members[1].ready = true
	ui.present_travel(vote)
	check(agree.disabled and agree.text=="Vote recorded" and decline.text=="Withdraw vote"
		and control(ui,"ExtractionCount").text=="3 of 4 agree","only a confirmed host vote updates the displayed response")
	decline.pressed.emit()
	check(requests.back()=={"command":"ready","data":{"unready":true}},"withdrawal uses the existing rejection intent")
	ui.ensure_panel("session")
	check(not card.visible,"opening the Game Menu immediately hides the vote controls")
	ui.close_panels()
	ui.present_travel({})
	check(not card.visible,"the vote closes when the host clears it")


func inspect_card_borders(ui: Node) -> void:
	var grades := ["Common", "Uncommon", "Rare", "Epic", "Unique", "Mythic"]
	var textures := ["common_paper_birch", "uncommon_moss_green", "rare_slate_blue",
		"epic_amethyst", "unique_dusty_rose", "mythic_garnet"]
	var cards: HBoxContainer = control(ui, "CheckpointCards")
	for offset in [0, 3]:
		var shown := offer(40 + offset)
		for i in 3:
			var choice: Dictionary = shown.choices[i]
			choice.unique = grades[offset+i] == "Unique"
			choice.rarity = "" if choice.unique else grades[offset+i]
			choice.title = "Incendiary Followthrough" if i == 0 else "Light Grip"
		ui.show_checkpoint_offer(shown, 12, 3, false)
		for frame in 3: await process_frame
		for i in 3:
			var panel: PanelContainer = cards.get_child(i)
			var border: StyleBoxTexture = panel.get_theme_stylebox("panel")
			check(border.texture.resource_path.get_file() == textures[offset+i] + ".png", "border matches offered " + grades[offset+i])
			var title: Label = panel.find_child("CardTitle",true,false)
			var scope: Label = panel.find_child("Grade",true,false)
			check(title.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and is_equal_approx(title.size.x,scope.size.x),"title and scope align in the card")
			check(title.get_line_count() > 1 if i == 0 else title.get_line_count() == 1,"long title wraps while short titles fit on one line")
			check(scope.position.y + scope.size.y <= title.position.y,"scope and wrapped title use separate rows")
			check(panel.get_node("Corruption").material.shader!=null,"the original rarity artwork supports the corruption pulse")
