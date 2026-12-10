extends Control
const Slots = preload("res://save_slots.gd")
const GardenDetails = preload("res://garden_save_details.gd")
const TravelerPreview = preload("res://title_traveler_preview.gd")
const CoopSetup = preload("res://title_coop_setup.gd")
const GuardedSession = preload("res://guarded_title_session.gd")
const InventoryCustody=preload("res://inventory_custody.gd")
const RejoinCard = preload("res://ui/menus/rejoin_card.gd")
const REJOIN_PAGE := 3
var rejoin_card: RejoinCard
var _rejoin_offer: Dictionary = {}
var _rejoin_feedback := ""
const Persistence = preload("res://persistence_writer_integration.gd")
# Earlier fixtures can still exercise the guarded handlers directly.
# Default-route selection is owned by Persistence.
const Playtest = preload("res://playtest_storage.gd")
var guarded_persistence := false
var _persistence_return: Dictionary = {}
var production_route := false
var production_backend_ready := true
var garden_recovery_button: Button
var character_recovery_button: Button
const SaveRecoveryCard = preload("res://ui/menus/save_recovery_card.gd")
const SaveLedger = preload("res://ui/menus/save_ledger.gd")
const OlderSaveReview = preload("res://ui/menus/older_save_review.gd")
var recovery_confirmation: SaveRecoveryCard
var reviewed_backup: Dictionary = {}
var recovery_owner_picker: OptionButton
var recovery_options := []
var recovery_selection := PackedStringArray()
var recovery_observation := {}
var reviewed_recovery: Dictionary = {}
var recovery_notice: Label
const Network=preload("res://network_settings.gd")
var network_address:="127.0.0.1"
var network_port:=Network.DEFAULT_PORT
var host_port:=Network.DEFAULT_PORT
var coop_setup: CoopSetup
const Characters=preload("res://character_slots.gd")
var characters:=Characters.new()
var app_settings:=preload("res://app_settings.gd").new()
var settings_path: String="user://settings.cfg"
var settings_dialog: Window
var delete_character_button: Button
var character_deletion: SaveLedger
var pending_character_delete: int=-1
var pending_character_digest: String=""
var selected_character:=0
var restore_last_character:=true
var character_buttons: Array[Button]=[]
const TravelerList = preload("res://ui/menus/traveler_list.gd")
var traveler_list: TravelerList
var create_character_button: Button
var creator: Window
var creating_slot:=-1
var start_garden_after_creation := false
var pending_new_world:=-1
var pending_world_digest := ""
var pending_delete_digest := ""
var editing_profile_digest := ""
var editing_profile := false
const RootUI = preload("res://root_ui.gd")
var storage := Slots.new()
var selected := 0
var transitioning := false
var content_valid:=true
var refresh_clock := 0.0
var import_legacy := true
var restore_last_selection := true
var return_message := ""
var slot_buttons: Array[Button] = []
var delete_button: Button
var deletion_confirmation: SaveLedger
var pending_delete: int=-1
var continue_button: Button
var new_button: Button
var join_button: Button
var host_choice: CheckBox
var notice: Label
var confirmation: SaveLedger
var content_panel: PanelContainer
var title_sidebar: VBoxContainer
var _title_vista: Control
var _title_page_layout: HBoxContainer
var _title_heading: Label
var _title_space: Control
var _title_actions: BoxContainer
var _title_primary: BoxContainer
var _title_utility: BoxContainer
var _title_action_gap: Control
var _title_font: SystemFont
var title_content: VBoxContainer
var play_back_button: Button
var garden_name_field: LineEdit
var replacement_name_field: LineEdit
var garden_details: Label
var garden_banner_art: TextureRect
var garden_banner_title: Label
var resume_notice: Label
var _traveler_names: Dictionary = {}
var pages: Array[VBoxContainer]=[]
var navigation: Array[Button]=[]
var play_traveler: TravelerPreview
var character_return_page:=-1

func _ready() -> void:
	var save_refusal := Persistence.startup_refusal()
	if not save_refusal.is_empty():
		var blocked := Label.new()
		blocked.text = save_refusal
		blocked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		blocked.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		blocked.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(blocked)
		set_process(false)
		set_process_unhandled_key_input(false)
		return
	var experiment = preload("res://assets/terrain_m02/experimental/experiment_mode.gd")
	if experiment.requested():
		if not experiment.verified():
			var refusal := Label.new()
			refusal.text = "Experimental terrain could not verify its isolated save folder."
			refusal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			refusal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			refusal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(refusal)
			set_process(false)
			set_process_unhandled_key_input(false)
			return
		set_meta(&"experimental_terrain", true)
		guarded_persistence = true
		import_legacy = false
		if return_message.is_empty():
			return_message = "Plant affinities · Co-op · Connected classes, free checkpoint cards and cumulative grafts."
	if Playtest.retail():
		import_legacy = false
		if not Playtest.refusal.is_empty():
			var message := Label.new()
			message.text = Playtest.refusal
			message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(message)
			set_process(false)
			set_process_unhandled_key_input(false)
			return
	production_route = Persistence.default_route(get_tree())
	if production_route:
		guarded_persistence = true
		if OS.has_feature("template_release"): import_legacy = false
	get_tree().auto_accept_quit = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://ui/menus/title_menu_theme.gd").make_theme()
	if RootUI.Orb.Preview.playtest and storage.root_path=="user://saves":
		storage.root_path=RootUI.Orb.Preview.STORAGE_PATH.path_join("saves")
		settings_path=RootUI.Orb.Preview.STORAGE_PATH.path_join("settings.cfg")
		import_legacy=false
		if return_message.is_empty(): return_message="Combat Balance Preview"
	app_settings.path=settings_path;app_settings.load_settings();app_settings.apply()
	if DisplayServer.get_name() != "headless":
		preload("res://title_music.gd").enter.call_deferred(self)
	settings_dialog=preload("res://settings_panel.gd").new()
	settings_dialog.developer_context=self
	settings_dialog.developer_title = not has_meta(&"experimental_terrain")
	add_child(settings_dialog)
	characters.root_path=storage.root_path.path_join("characters")
	var error := OK
	var preparation := {}
	if guarded_persistence:
		if production_route:
			var auth = GuardedSession.Ops.Authorization
			var boot: Dictionary = auth.bootstrap(PackedStringArray([storage.root_path,characters.root_path])) if auth.replacement_available() else {"error":ERR_UNAVAILABLE}
			if boot.error != OK:
				preparation = GuardedSession.Ops.management_result(boot.error,"directory_bootstrap_failed")
				if boot.error == ERR_UNAVAILABLE: production_backend_ready = false
		elif not bool(_persistence_return.get("guarded", false)):
			preparation = GuardedSession.prepare(storage, characters, import_legacy)
	else:
		error = storage.prepare(import_legacy)
		if error==OK: error=characters.prepare(storage)
	if restore_last_character: selected_character=characters.last_slot()
	var endpoint:=Network.load_settings(storage.root_path)
	network_address=endpoint.address
	network_port=endpoint.port
	host_port=endpoint.host_port
	var retry: Dictionary=get_meta("join_return",{})
	if not retry.is_empty():
		network_address=retry.address
		network_port=retry.port
	var backdrop := ColorRect.new()
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5453);}
void fragment() {
	vec2 p = UV;
	float glow = exp(-length((p-vec2(0.5,0.42))*vec2(1.2,1.0))*3.2);
	float mist = sin(p.x*8.0+TIME*0.08)*sin(p.y*6.0-TIME*0.05)*0.014;
	mist += sin(p.x*17.0-TIME*0.11)*sin(p.y*13.0+TIME*0.07)*0.006;
	vec3 col = mix(vec3(0.02,0.035,0.022), vec3(0.14,0.21,0.09), glow) + mist;
	float motes = 0.0;
	for(int i=0;i<3;i++){
		float fi=float(i);
		vec2 g = p*vec2(9.0+fi*4.0, 9.0+fi*4.0);
		vec2 cell = floor(g);
		vec2 f = fract(g);
		vec2 c = vec2(hash(cell), hash(cell+7.3));
		c.y = fract(c.y - TIME*(0.015+fi*0.01));
		float d = length(f-c);
		motes += (1.0-smoothstep(0.0,0.08,d))*(0.35+0.3*fi);
	}
	col += vec3(0.9,0.85,0.55)*motes*0.07;
	float vig = (1.0-smoothstep(0.35,0.95,length(p-vec2(0.5))));
	col *= mix(0.72, 1.0, vig);
	COLOR = vec4(col, 1.0);
}
"""



	var effect_material := ShaderMaterial.new()
	effect_material.shader = shader
	backdrop.material = effect_material
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_title_vista = preload("res://ui/menus/title_garden_vista.gd").new()
	add_child(_title_vista)
	_title_vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_dialog.applied.connect(_refresh_title_motion)
	_refresh_title_motion()
	var center:=CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shell := VBoxContainer.new()
	center.add_child(shell)
	var layout:=HBoxContainer.new()
	_title_page_layout = layout
	layout.add_theme_constant_override("separation",28)
	shell.add_child(layout)
	var sidebar:=VBoxContainer.new()
	title_sidebar=sidebar
	sidebar.custom_minimum_size.x=210
	sidebar.add_theme_constant_override("separation",12)
	layout.add_child(sidebar)
	var title:=label(sidebar,"MYSTICAL\nGARDEN",38,Color("#ece0ad"))
	RootUI.style_title(title)
	_title_heading = title
	_title_font = SystemFont.new()
	_title_font.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "Times New Roman"])
	if Playtest.retail():
		var version: String = Playtest.build().playtest_version
		var build_label := label(sidebar,version,14,Color("#bfc594"))
		build_label.name = "PlaytestVersion"
		print("PLAYTEST READY: %s · protocol %d · %s" % [build_label.text,Network.PROTOCOL,"guarded" if production_route and guarded_persistence and production_backend_ready else "unavailable"])
		label(sidebar,"Plant affinities",14,Color("#bfc594"))
		print("PLAYTEST COMBAT: " + preload("res://combat_ruleset.gd").ID)
		var developer_build := preload("res://developer_mode.gd").authorized_build()
		print("PLAYTEST DEVELOPER TOOLS: " + ("enabled" if developer_build else "disabled"))
		if developer_build:
			label(sidebar,"Developer-enabled playtest",13,Color("#bfc594"))
	_title_space = Control.new()
	sidebar.add_child(_title_space)
	_title_actions = BoxContainer.new()
	_title_primary = BoxContainer.new()
	_title_utility = BoxContainer.new()
	_title_action_gap = Control.new()
	for group: BoxContainer in [_title_actions, _title_primary, _title_utility]:
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_theme_constant_override("separation", 10)
	sidebar.add_child(_title_actions)
	_title_actions.add_child(_title_primary)
	_title_actions.add_child(_title_action_gap)
	_title_actions.add_child(_title_utility)
	for index in 3:
		var entry:=button(_title_primary,["Play","Characters","Co-op"][index],func():show_page(index))
		entry.toggle_mode=true
		navigation.append(entry)
	button(_title_utility,"Settings",func():settings_dialog.begin(app_settings))
	button(_title_utility,"Quit to Desktop",func():get_tree().quit())

	content_panel=PanelContainer.new()
	content_panel.add_theme_stylebox_override("panel",RootUI.root_style())
	layout.add_child(content_panel)
	var content:=VBoxContainer.new()
	title_content=content
	content.custom_minimum_size=Vector2(700,480)
	content.add_theme_constant_override("separation",12)
	content_panel.add_child(content)
	for _index in REJOIN_PAGE + 1:
		var page:=VBoxContainer.new()
		page.size_flags_vertical=Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation",12)
		content.add_child(page)
		pages.append(page)

	var play:=pages[0]
	var play_header := HBoxContainer.new()
	play.add_child(play_header)
	var play_title := label(play_header,"Mystical Garden",34,Color("#f5dfbe"))
	play_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	RootUI.style_title(play_title)
	play_back_button=button(play_header,"Back to Main Menu",func():show_page(-1))
	play_back_button.name="BackToMainMenu"
	play_back_button.tooltip_text="Esc"
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation",14)
	play.add_child(pair)
	var gardens := VBoxContainer.new()
	gardens.custom_minimum_size.x = 390
	gardens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gardens.add_theme_constant_override("separation",8)
	pair.add_child(gardens)
	_build_garden_banner(gardens)
	for index in Slots.COUNT:
		var slot_card:=Button.new()
		gardens.add_child(slot_card)
		slot_card.custom_minimum_size.y=47
		slot_card.alignment=HORIZONTAL_ALIGNMENT_LEFT
		slot_card.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		slot_card.toggle_mode=true
		slot_card.add_theme_stylebox_override("normal",RootUI.flat_style(Color("#2d2117"),Color("#654d34"),1,4,12))
		slot_card.add_theme_stylebox_override("hover",RootUI.flat_style(Color("#392a1c"),Color("#ae8557"),1,4,12))
		slot_card.add_theme_stylebox_override("pressed",RootUI.flat_style(Color("#403022"),Color("#d0a068"),1,4,12))
		slot_card.add_theme_stylebox_override("hover_pressed",slot_card.get_theme_stylebox("pressed"))
		slot_card.pressed.connect(func():select_slot(index))
		slot_buttons.append(slot_card)
	garden_name_field=_garden_name_input()
	gardens.add_child(garden_name_field)
	garden_name_field.text_submitted.connect(func(_value: String):new_game())
	play_traveler=TravelerPreview.new()
	pair.add_child(play_traveler)
	play_traveler.selected.connect(select_character)
	play_traveler.create_requested.connect(request_create_character)
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	play.add_child(actions)
	host_choice=CheckBox.new()
	host_choice.text="Host this Garden in co-op"
	host_choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.add_child(host_choice)
	new_button=button(actions,"New Garden",new_game)
	continue_button=button(actions,"Continue",continue_game)
	continue_button.custom_minimum_size.x=178
	new_button.custom_minimum_size.x=151
	resume_notice=label(play,"",14,Color("#e6c689"))
	resume_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var management:=HFlowContainer.new()
	play.add_child(management)
	management.alignment=FlowContainer.ALIGNMENT_END
	delete_button=button(management,"Delete Garden…",request_delete_save)
	delete_button.theme_type_variation = &"DangerButton"
	if production_route:
		var recovery_row := HFlowContainer.new()
		play.add_child(recovery_row)
		garden_recovery_button = button(recovery_row,"Review Garden Recovery…",func(): review_recovery(storage.paths(selected).garden))
		if import_legacy:
			button(recovery_row,"Import Older Saves…",review_legacy_import)
			button(recovery_row,"Review Older Save Recovery…",review_legacy_recovery)

	var roster:=pages[1]
	var roster_header := HBoxContainer.new()
	roster_header.add_theme_constant_override("separation", 14)
	roster.add_child(roster_header)
	var roster_back := button(roster_header, "‹ Back", back_from_characters)
	roster_back.tooltip_text = "Esc"
	var roster_title := label(roster_header, "Characters", 32, Color("#f5dfbe"))
	RootUI.style_title(roster_title)
	traveler_list = TravelerList.new()
	roster.add_child(traveler_list)
	traveler_list.selected.connect(select_character)
	character_buttons = traveler_list.rows
	var character_actions:=HBoxContainer.new()
	character_actions.alignment = BoxContainer.ALIGNMENT_END
	roster.add_child(character_actions)
	delete_character_button=button(character_actions,"Delete Character…",request_delete_character)
	delete_character_button.theme_type_variation = &"DangerButton"
	create_character_button=button(character_actions,"Create Character",request_create_character)
	create_character_button.custom_minimum_size.x = 140
	create_character_button.theme_type_variation = &"PrimaryButton"
	if production_route:
		character_recovery_button = button(roster,"Review Character Recovery…",func(): review_recovery(characters.paths(selected_character).get("character","")))
	creator=preload("res://character_creator.gd").new()
	creator.close_on_submit = not guarded_persistence
	add_child(creator)
	creator.submitted.connect(create_character)

	coop_setup = CoopSetup.new()
	pages[2].add_child(coop_setup)
	coop_setup.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coop_setup.configure(network_address, network_port, host_port)
	coop_setup.traveler.selected.connect(select_character)
	coop_setup.traveler.create_requested.connect(request_create_character)
	coop_setup.back_requested.connect(func(): show_page(-1))
	coop_setup.join_requested.connect(func(address, port): apply_network_settings(address, port, true))
	coop_setup.host_requested.connect(func(port):
		apply_network_settings("", port, false)
		host_choice.button_pressed = true
		show_page(0))
	join_button = coop_setup.connect_button

	rejoin_card = RejoinCard.new()
	rejoin_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pages[REJOIN_PAGE].add_child(rejoin_card)
	rejoin_card.rejoin_requested.connect(_request_rejoin)
	rejoin_card.menu_requested.connect(func(): show_page(-1))

	var save_notice := str(_persistence_return.get("notice", ""))
	if guarded_persistence and not save_notice.is_empty():
		recovery_notice = label(shell,save_notice,14,Color("#e6c689"))
		recovery_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice=label(shell,"" if not save_notice.is_empty() else return_message,14,Color("#c4c697"))
	notice.custom_minimum_size.y=34
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	show_page(-1)
	character_deletion = SaveLedger.new(SaveLedger.Action.DELETE_CHARACTER)
	add_child(character_deletion)
	character_deletion.confirmed.connect(confirm_delete_character)
	character_deletion.canceled.connect(func():pending_character_delete=-1;pending_character_digest="")
	replacement_name_field = _garden_name_input()
	confirmation = SaveLedger.new(SaveLedger.Action.REPLACE_GARDEN, replacement_name_field)
	add_child(confirmation)
	confirmation.confirmed.connect(func(): create_and_launch(true))
	confirmation.canceled.connect(func(): pending_new_world = -1; pending_world_digest = "")
	deletion_confirmation = SaveLedger.new(SaveLedger.Action.DELETE_GARDEN)
	add_child(deletion_confirmation)
	deletion_confirmation.confirmed.connect(confirm_delete_save)
	deletion_confirmation.canceled.connect(func():
		pending_delete = -1
		pending_delete_digest = "")
	if guarded_persistence:
		for dialog in [confirmation, deletion_confirmation, character_deletion]:
			dialog.dialog_hide_on_ok = false
		if not preparation.is_empty() and not GuardedSession.completed(preparation) and str(_persistence_return.get("notice", "")).is_empty():
			notice.text = GuardedSession.notice(preparation)
			if production_route and not production_backend_ready:
				notice.text = "The Windows persistence library is unavailable or incompatible. Save actions are disabled."
		if production_route:
			recovery_confirmation = SaveRecoveryCard.new()
			add_child(recovery_confirmation)
			recovery_confirmation.confirmed.connect(apply_recovery)
			recovery_confirmation.canceled.connect(func():
				reviewed_recovery.clear()
				reviewed_backup.clear())
			recovery_owner_picker = recovery_confirmation.recovery_picker
			recovery_owner_picker.item_selected.connect(select_recovery_owner)
	elif error!=OK:
		notice.text="Could not prepare save slots. Your existing files were left in place."
	if restore_last_selection:
		selected = storage.last_slot()
		var active: bool = garden_summary(selected).active if production_route else storage.is_active(selected)
		if active:
			for candidate in Slots.COUNT:
				var candidate_active: bool = garden_summary(candidate).active if production_route else storage.is_active(candidate)
				if not candidate_active:
					selected = candidate
					break
	var selected_active: bool = character_summary(selected_character).active if production_route else characters.is_active(selected_character)
	if selected_active:
		for candidate in characters.count():
			if character_summary(candidate).exists and (production_route or not characters.is_active(candidate)): selected_character=candidate;break
	refresh_characters()
	select_slot(selected)

	navigation[0].grab_focus()
	call_deferred("validate_build")
	preload("res://menu_button_roots.gd").watch(self, _title_motion_enabled)
	_rejoin_offer = retry.get("rejoin", {})
	if not _rejoin_offer.is_empty():
		_rejoin_feedback = str(_persistence_return.get("notice", ""))
		if _rejoin_feedback.is_empty() and _rejoin_offer.get("attempted", false):
			_rejoin_feedback = return_message
		show_page(REJOIN_PAGE)
	elif not retry.is_empty():
		show_page(2)
		if retry.open:
			coop_setup.show_failure(return_message)

func show_page(index: int) -> void:
	if index!=1:character_return_page=index
	_set_title_landing(index == -1)
	title_sidebar.visible=index==-1 or index==1
	title_content.custom_minimum_size = Vector2(526, 0) if index==REJOIN_PAGE else Vector2(840 if index==0 or index==2 else 700, 480)
	content_panel.visible=index>=0
	notice.visible=index!=REJOIN_PAGE
	for i in pages.size():
		pages[i].visible=i==index
	for i in navigation.size():
		navigation[i].button_pressed=i==index
	if index==0: slot_buttons[selected].grab_focus()
	elif index==1: traveler_list.focus_selected(selected_character)
	elif index==2: coop_setup.focus_section()
	elif index==REJOIN_PAGE:
		_refresh_rejoin_card()
		rejoin_card.focus_action()
	else: navigation[0].grab_focus()

func _refresh_title_motion() -> void:
	_title_vista.set_motion(_title_motion_enabled())


func _title_motion_enabled() -> bool:
	return app_settings.values.get("ambient_motion", true) \
		and not app_settings.values.get("graphics", {}).get("reduced_motion", false)


func _set_title_landing(active: bool) -> void:
	var target: Control = _title_vista.chrome if active else _title_page_layout
	if title_sidebar.get_parent() != target:
		title_sidebar.reparent(target, false)
		if not active:
			_title_page_layout.move_child(title_sidebar, 0)
		_title_heading.text = "Mystical\nGarden" if active else "MYSTICAL\nGARDEN"
		_title_heading.add_theme_font_size_override("font_size", 78 if active else 38)
		_title_heading.add_theme_constant_override("line_spacing", -10 if active else 3)
		RootUI.style_title(_title_heading, Color("#f8e1b0") if active else Color("#ece0ad"))
		if active:
			_title_heading.add_theme_font_override("font", _title_font)
			_title_heading.add_theme_constant_override("outline_size", 2)
			_title_heading.add_theme_constant_override("shadow_outline_size", 4)
		else:
			_title_heading.remove_theme_font_override("font")
		_title_space.custom_minimum_size.y = 0 if active else 16
		_title_space.size_flags_vertical = Control.SIZE_EXPAND_FILL if active else Control.SIZE_FILL
		_title_actions.size_flags_vertical = Control.SIZE_FILL if active else Control.SIZE_EXPAND_FILL
		_title_action_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL if active else Control.SIZE_FILL
		_title_action_gap.size_flags_vertical = Control.SIZE_FILL if active else Control.SIZE_EXPAND_FILL
		for group: BoxContainer in [_title_actions, _title_primary, _title_utility]:
			group.vertical = not active
		for entry: Button in _title_primary.get_children() + _title_utility.get_children():
			_style_title_action(entry, active)
	_title_vista.show_scene(active)


func _style_title_action(entry: Button, landing: bool) -> void:
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER if landing else HORIZONTAL_ALIGNMENT_LEFT
	var primary := entry == navigation[0]
	var utility := entry.get_parent() == _title_utility
	entry.custom_minimum_size = Vector2(145 if primary else (0 if utility else 119), 50) if landing else Vector2(0, 44)
	var base := Color("#dfb879") if primary else (Color.TRANSPARENT if utility else Color("#292017ed"))
	var edge := Color("#f6d496") if primary else (Color.TRANSPARENT if utility else Color("#a48556"))
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		if landing:
			var fill := base if state == "normal" else (Color("#302b21") if utility else base.lightened(0.18))
			entry.add_theme_stylebox_override(state, RootUI.flat_style(fill, edge, 1, 5, 10))
		else:
			entry.remove_theme_stylebox_override(state)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		if landing:
			entry.add_theme_color_override(color, Color("#211a0f") if primary else Color("#f4e0ba"))
		else:
			entry.remove_theme_color_override(color)


func back_from_characters() -> void:
	show_page(character_return_page)

func _input(event: InputEvent) -> void:
	# Editable fields can consume Escape before the title’s unhandled shortcut.
	if not event.is_action_pressed("ui_cancel"):
		return
	if (garden_name_field.is_visible_in_tree() and garden_name_field.has_focus()) or (is_instance_valid(coop_setup) and coop_setup.is_visible_in_tree()):
		show_page(-1)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and content_panel.visible:
		if pages[1].visible:back_from_characters()
		else:show_page(-1)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	refresh_clock += delta
	if refresh_clock >= 1.0 and not transitioning:
		refresh_clock = 0.0
		refresh_characters()
		select_slot(selected)
		if rejoin_card.is_visible_in_tree(): _refresh_rejoin_card()


func label(parent: Node,value: String,font_size: int,color: Color) -> Label:
	var node:=Label.new()
	parent.add_child(node)
	node.text=value
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",color)
	return node

func button(parent: Node,text: String,callback: Callable) -> Button:
	var node:=Button.new()
	parent.add_child(node)
	node.text=text
	node.custom_minimum_size.y = 44
	node.pressed.connect(callback)
	return node

func garden_summary(slot: int) -> Dictionary:
	return GuardedSession.garden_summary(storage.paths(slot).garden) if guarded_persistence else storage.summary(slot)

func character_summary(slot: int) -> Dictionary:
	if not guarded_persistence:
		return characters.summary(slot)
	return GuardedSession.character_summary(characters.paths(slot).get("character", ""))

func _garden_name_input() -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text="Garden name (optional)"
	field.max_length=GardenDetails.NAME_LIMIT
	field.custom_minimum_size.y=36
	return field

func _build_garden_banner(parent: Control) -> void:
	var banner := Control.new()
	banner.name="GardenBanner"
	banner.custom_minimum_size.y=140
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(banner)
	garden_banner_art=TextureRect.new()
	garden_banner_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	garden_banner_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	garden_banner_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	banner.add_child(garden_banner_art)
	garden_banner_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := TextureRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var gradient := GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.set_color(0,Color("#19120c12"))
	gradient.gradient.set_color(1,Color("#19120cf9"))
	gradient.fill_from=Vector2(0,.23)
	gradient.fill_to=Vector2.DOWN
	shade.texture=gradient
	banner.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caption := VBoxContainer.new()
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	caption.add_theme_constant_override("separation",2)
	banner.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left=12;caption.offset_right=-12;caption.offset_top=-61;caption.offset_bottom=-9
	garden_banner_title=label(caption,"",22,Color("#f5dfbe"))
	garden_banner_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	garden_details=label(caption,"",14,Color("#e4c6a2"))


func _garden_status(data: Dictionary) -> String:
	if guarded_persistence and data.state not in ["healthy", "empty"]: return GuardedSession.label(data.state)
	if data.active: return "In use in another window"
	if data.error!=OK: return "Save needs attention"
	if not data.exists: return "Empty"
	if not str(data.get("suspended_owner", "")).is_empty(): return "Expedition suspended"
	return "Established Garden" if data.get("awakened",true) else "Dormant Garden"

func select_slot(slot: int) -> void:
	if selected != slot: garden_name_field.clear()
	selected=slot
	var current:=garden_summary(selected)
	for i in Slots.COUNT:
		var data:=current if i==selected else garden_summary(i)
		var name_text: String=data.get("garden_name", "")
		var status := _garden_status(data)
		slot_buttons[i].set_pressed_no_signal(i==selected)
		slot_buttons[i].text=status if name_text.is_empty() else name_text+"\n"+status
	var established: bool=current.exists and current.error==OK and not current.active and current.get("awakened",true)
	garden_banner_art.texture=preload("res://assets/ui/title_garden_awakened.webp") if established else preload("res://assets/ui/title_garden_dormant.webp")
	var selected_name: String=current.get("garden_name", "")
	garden_banner_title.text=_garden_status(current) if selected_name.is_empty() else selected_name
	garden_details.visible=established
	garden_details.text="%d beds · Knowledge %d · Deepest encounter %d" % [current.plots,current.knowledge,current.best]
	garden_name_field.visible=not current.exists and current.error==OK and not current.active
	continue_button.visible=current.exists
	new_button.text="Replace Garden…" if current.exists else "New Garden"
	var character:=character_summary(selected_character)
	var is_ready: bool=character.exists and character.error==OK and not character.active
	continue_button.disabled=not content_valid or not is_ready or not current.exists or current.error!=OK or current.active
	var suspended_owner := str(current.get("suspended_owner",""))
	continue_button.text = "Continue Expedition" if not suspended_owner.is_empty() else "Continue Garden"
	continue_button.theme_type_variation = &"PrimaryButton" if current.exists else &""
	new_button.theme_type_variation = &"" if current.exists else &"PrimaryButton"
	var wrong_traveler: bool = not suspended_owner.is_empty() and suspended_owner != character.get("identity","")
	resume_notice.visible=wrong_traveler
	var saved_traveler: String = _traveler_names.get(suspended_owner, "")
	resume_notice.text="Select the traveler who saved this expedition." if saved_traveler.is_empty() else "Select %s to resume this expedition." % saved_traveler
	if wrong_traveler:
		continue_button.disabled = true
		continue_button.tooltip_text = resume_notice.text
	else: continue_button.tooltip_text = ""
	delete_button.disabled=transitioning or current.active or not current.exists
	new_button.disabled=not content_valid or character.error!=OK or character.active or current.active
	join_button.disabled=not content_valid or not is_ready
	host_choice.disabled=current.active
	if has_meta(&"experimental_terrain") and suspended_owner.is_empty():
		continue_button.disabled = true
	if guarded_persistence:
		delete_button.disabled = transitioning or current.state != "healthy"
		new_button.disabled = new_button.disabled or current.state not in ["healthy", "empty"]
		host_choice.disabled = current.state not in ["healthy", "empty"]
	if production_route:
		garden_recovery_button.disabled = current.state not in ["pending_recovery","ambiguous","invalid"]
		character_recovery_button.disabled = character.state not in ["pending_recovery","ambiguous","invalid"]
		if not production_backend_ready:
			continue_button.disabled = true
			new_button.disabled = true
			join_button.disabled = true
			delete_button.disabled = true

func review_recovery(path: String) -> void:
	review_recovery_paths(PackedStringArray([path]))

func review_developer_recovery() -> void:
	var slot := storage.root_path.path_join("developer-garden/slot_1")
	review_recovery_paths(PackedStringArray([slot.path_join("garden.cfg"), slot.path_join("character.cfg")]))

func review_recovery_paths(paths: PackedStringArray) -> void:
	if not production_route or transitioning or paths.is_empty(): return
	var ops = GuardedSession.Ops
	for path in paths:
		if not ops.Layout.is_canonical(path, ops.Layout.directories()): return
	var review: Dictionary = ops.review_recovery(paths)
	recovery_selection = paths
	recovery_observation = review.selection
	recovery_options = review.options
	reviewed_backup = {}
	if recovery_options.is_empty():
		for path in paths:
			var backup: Dictionary = ops.review_save_backup(path)
			if not backup.is_empty():
				recovery_options.append({"anchor": path, "backup": backup})
	recovery_owner_picker.clear()
	for option in recovery_options:
		recovery_owner_picker.add_item(_recovery_save_label(option.anchor))
	recovery_owner_picker.visible = recovery_options.size() > 1
	if recovery_options.is_empty():
		reviewed_recovery = review.selection
		var message := "Recovery is on hold. Your files have been kept."
		if review.selection.state in ["healthy", "empty"]:
			message = "No verified backup is available for this save. Your files have been kept."
		recovery_confirmation.present("Save needs attention", "Recovery unavailable", message,
			_recovery_save_labels(paths), "\n".join(paths), "", false)
	else:
		recovery_owner_picker.select(0)
		select_recovery_owner(0)
	recovery_confirmation.open()

func _recovery_save_label(path: String) -> String:
	var slot := path.get_base_dir().get_file()
	var kind := "Garden" if path.get_file() == "garden.cfg" else "Traveler"
	if path.contains("/developer-garden/"):
		return "Developer " + kind
	if slot.begins_with("slot_"):
		return "%s %s" % [kind, slot.trim_prefix("slot_")]
	return "Older " + kind

func _recovery_save_labels(paths: PackedStringArray) -> PackedStringArray:
	var result := PackedStringArray()
	for path in paths:
		if GuardedSession.Ops.Layout.is_canonical(path, GuardedSession.Ops.Layout.directories()):
			result.append(_recovery_save_label(path))
	return result

func select_recovery_owner(index: int) -> void:
	if index < 0 or index >= recovery_options.size(): return
	var choice: Dictionary = recovery_options[index]
	reviewed_backup = choice.get("backup", {})
	if not reviewed_backup.is_empty():
		reviewed_recovery = {}
		var caption := _recovery_save_label(choice.anchor)
		if not reviewed_backup.name.is_empty():
			caption += " · " + reviewed_backup.name
		recovery_confirmation.present("Restore your save", "Verified backup available",
			"Restore the most recent committed save. The backup and any damaged original will be kept.",
			PackedStringArray([caption]), "%s\n%s" % [choice.anchor, choice.anchor + GuardedSession.Ops.Planner.Backup.SUFFIX],
			"Restore backup", production_backend_ready)
		return
	reviewed_recovery = choice.plan
	var authorizable: bool = production_backend_ready and choice.can_recover
	var members := PackedStringArray()
	for item in choice.plan.journals:
		if item.anchor == choice.anchor:
			members = PackedStringArray(item.entries.keys())
			break
	if members.is_empty():
		members.append(choice.anchor)
	members.sort()
	var message := "The last save was interrupted. Verify the affected files to finish recovery."
	if not authorizable:
		message = "The save records could not be verified together. Your saves and recovery files have been kept."
	recovery_confirmation.present("Recover your saves", "Interrupted save" if authorizable else "Review needed",
		message, _recovery_save_labels(members), "Recovery record\n%s\n\nAffected files\n%s" % [choice.anchor, "\n".join(members)],
		"Verify and recover" if authorizable else "", authorizable)

func review_legacy_recovery() -> void:
	if not production_route or not import_legacy: return
	var paths := PackedStringArray([storage.legacy_garden, storage.legacy_character, storage.legacy_guest,
		storage.paths(0).garden, storage.paths(0).character, storage.paths(1).character,
		characters._slot_profile(0)])
	var review: Dictionary = GuardedSession.Ops.review_recovery(paths)
	if review.selection.state in ["healthy", "empty"] and GuardedSession.Ops.recovery_scratch(review.selection.participants).is_empty():
		notice.text = "No older save recovery is pending."
		return
	review_recovery_paths(paths)

func apply_recovery() -> void:
	if not production_route or transitioning or not recovery_confirmation.visible or recovery_confirmation.get_ok_button().disabled: return
	var from_backup := not reviewed_backup.is_empty()
	var result := GuardedSession.Ops.restore_save_backup(reviewed_backup) if from_backup else GuardedSession.Ops.recover_selected(reviewed_recovery, recovery_selection, recovery_observation)
	var recovery: Dictionary = result.get("value", {}) if result.get("ran",false) else {}
	var message := "Recovery could not be verified. Save and archive evidence is preserved."
	var applied: bool = result.error == OK and (from_backup or (recovery.get("verified",false) and not recovery.get("write_blocked",true)))
	if applied:
		var participants: PackedStringArray = reviewed_backup.plan.participants if from_backup else reviewed_recovery.participants
		if from_backup:
			message = "Verified backup restored."
		else:
			var restored: bool = recovery.records.any(func(record): return record.disposition == "restore_originals")
			var committed: bool = recovery.records.any(func(record): return record.disposition == "committed_cleanup")
			message = "Original saves restored and committed saves cleaned up." if restored and committed else "Original saves restored." if restored else "Committed saves verified and recovery cleanup completed."
		recovery_confirmation.hide()
		var return_paths: PackedStringArray = _persistence_return.get("recovery_paths", PackedStringArray())
		if is_instance_valid(recovery_notice) and not return_paths.is_empty() and Array(return_paths).any(func(path): return participants.has(path)):
			var fresh := GuardedSession.Ops.review_recovery(return_paths)
			if fresh.selection.state in ["healthy","empty"] and GuardedSession.Ops.recovery_scratch(fresh.selection.participants).is_empty():
				recovery_notice.hide()
				_persistence_return.erase("recovery_paths")
	else:
		recovery_confirmation.status.text = "Review needed"
		recovery_confirmation.description.text = message
		recovery_confirmation.get_ok_button().disabled = true
	reviewed_recovery.clear()
	reviewed_backup.clear()
	notice.text = message
	refresh_characters()
	select_slot(selected)

func review_legacy_import() -> void:
	if not production_route or not production_backend_ready or transitioning or not import_legacy: return
	var prompt := _older_save_review(import_legacy_saves)
	prompt.open_import()

func _older_save_review(on_confirm: Callable) -> OlderSaveReview:
	var prompt := OlderSaveReview.new()
	add_child(prompt)
	prompt.confirmed.connect(func():
		prompt.hide()
		remove_child(prompt)
		prompt.queue_free()
		on_confirm.call(), CONNECT_ONE_SHOT)
	prompt.canceled.connect(prompt.queue_free)
	return prompt

func import_legacy_saves() -> void:
	if not production_route or not production_backend_ready or transitioning or not import_legacy: return
	var fault: Callable = get_meta(&"legacy_import_test_fault", Callable()) if DisplayServer.get_name() == "headless" else Callable()
	var result := preload("res://legacy_save_import.gd").run(storage, characters, fault)
	match result.get("reason", ""):
		"legacy_identity_unverified": notice.text = "An older character has no verifiable identity. Nothing was imported. The original saves are preserved."
		"legacy_roster_identity_collision": notice.text = "A roster character already uses this identity. Review the older saves before importing."
		"roster_full": notice.text = "The character roster is full. No older saves were copied."
		"legacy_import_no_changes": notice.text = "No eligible older saves needed importing."
		_: notice.text = "Older saves imported." if GuardedSession.completed(result) else GuardedSession.notice(result)
	if result.get("outcome") != null and result.outcome.write_blocked:
		var pending_paths: PackedStringArray = _persistence_return.get("recovery_paths", PackedStringArray())
		for path in result.outcome.paths:
			if not pending_paths.has(path): pending_paths.append(path)
		_persistence_return.recovery_paths = pending_paths
		if not is_instance_valid(recovery_notice):
			recovery_notice = label(notice.get_parent(), "", 14, Color("#e6c689"))
			recovery_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		recovery_notice.text = notice.text
		recovery_notice.show()
	refresh_characters()
	select_slot(selected)

func character_ready() -> bool:
	var data:=character_summary(selected_character)
	return data.exists and data.error==OK and not data.active

func refresh_characters() -> void:
	var summaries: Array[Dictionary] = []
	var statuses: Array[String] = []
	_traveler_names.clear()
	for i in characters.count():
		var data:=character_summary(i)
		summaries.append(data)
		var identity: String = data.get("identity", "")
		if data.exists and not identity.is_empty(): _traveler_names[identity] = data.name
		var status := ""
		if guarded_persistence and data.state not in ["healthy", "empty"]:
			status = GuardedSession.label(data.state)
		elif data.active:
			status = "In use in another window"
		elif data.error!=OK:
			status = "Profile needs attention"
		elif data.exists:
			status = "%s · Level %d" % [data.class_name, data.level]
		statuses.append(status)
	traveler_list.present(summaries, selected_character, statuses)
	var chosen:=summaries[selected_character]
	play_traveler.present(summaries,selected_character)
	coop_setup.traveler.present(summaries, selected_character)
	if production_route and not production_backend_ready:
		create_character_button.disabled=true
		delete_character_button.disabled=true
		return
	delete_character_button.disabled=chosen.active or not chosen.exists or transitioning or chosen.get("inventory_held",false)
	delete_character_button.visible = chosen.exists or chosen.active or chosen.error != OK
	create_character_button.disabled=chosen.active or chosen.error!=OK or transitioning or chosen.get("inventory_held",false)
	create_character_button.text=GuardedSession.label(chosen.state) if guarded_persistence and chosen.state not in ["healthy", "empty"] else "Create Character" if not chosen.exists else "Customize"

func select_character(slot: int) -> void:
	if slot<0 or slot>=characters.count(): return
	selected_character=slot
	if guarded_persistence:
		if production_backend_ready and character_summary(slot).state in ["healthy", "empty"]:
			var result := GuardedSession.outcome(characters.remember_guarded(slot))
			if not GuardedSession.completed(result): notice.text = GuardedSession.notice(result)
	else:
		characters.remember(slot)
	refresh_characters();select_slot(selected)

func request_create_character(start_garden := false) -> void:
	if transitioning or create_character_button.disabled: return
	creating_slot=selected_character
	start_garden_after_creation=start_garden
	var profile=preload("res://character_profile.gd").new();profile.path=characters.paths(creating_slot).character
	if guarded_persistence:
		var data := character_summary(creating_slot)
		editing_profile = data.state == "healthy"
		editing_profile_digest = data.digest
		if editing_profile:
			var inspected := GuardedSession.Inspection.character(profile.path, true)
			if inspected.state != "healthy" or inspected.digest != editing_profile_digest:
				notice.text = "The profile changed. Select it again."
				return
			creator.begin(inspected.summary.profile)
		elif data.state == "empty":
			creator.begin()
		else:
			notice.text = GuardedSession.label(data.state)
		return
	if characters.summary(creating_slot).exists and profile.load_profile()==OK: creator.begin(profile.data)
	else: creator.begin()

func create_character(character_name: String,class_id: int,appearance: Array) -> void:
	if guarded_persistence:
		_create_character_guarded(character_name, class_id, appearance)
		return
	var target:=creating_slot;creating_slot=-1
	var start_garden:=start_garden_after_creation;start_garden_after_creation=false
	var error: Error=characters.update(target,character_name,class_id,appearance) if characters.summary(target).exists else characters.create(target,character_name,class_id,appearance)
	if error!=OK: notice.text="Could not create this character (error %d). Existing profiles are preserved."%error
	else: selected_character=target;characters.remember(target);notice.text="%s is ready. Choose a Garden to start, continue, or join."%characters.summary(target).name
	refresh_characters();select_slot(selected)
	if error==OK and start_garden: new_game.call_deferred()

func new_game() -> void:
	if transitioning or new_button.disabled: return
	if character_summary(selected_character).get("inventory_held",false):
		notice.text="Return your personal inventory from the original Garden before creating another Garden."
		return
	if not character_ready():
		request_create_character(true)
		return
	var data:=garden_summary(selected)
	if guarded_persistence and data.state not in ["healthy", "empty"]:
		notice.text = GuardedSession.label(data.state)
		return
	if data.exists:
		pending_new_world=selected
		if guarded_persistence:
			pending_world_digest = data.digest
		var target_name: String = data.get("garden_name", "")
		if target_name.is_empty(): target_name = "Garden Slot %d" % (selected + 1)
		confirmation.open(target_name, _garden_status(data))
	else: create_and_launch(false)

func create_and_launch(confirmed: bool) -> void:
	if transitioning or not character_ready(): return
	var garden_name := GardenDetails.clean_name(replacement_name_field.text if confirmed else garden_name_field.text)
	if guarded_persistence:
		var target := pending_new_world if confirmed else selected
		if target < 0 or (confirmed and pending_world_digest.is_empty()): return
		var result := GuardedSession.outcome(storage.new_world_guarded(target, confirmed, pending_world_digest if confirmed else "", garden_name))
		if not GuardedSession.completed(result):
			notice.text = GuardedSession.notice(result)
			if confirmed: confirmation.show_failure(notice.text)
			pending_new_world = -1
			pending_world_digest = ""
			select_slot(selected)
			return
		pending_new_world = -1
		pending_world_digest = ""
		confirmation.hide()
		selected = target
		launch(false)
		return
	if confirmed and pending_new_world>=0: selected=pending_new_world;pending_new_world=-1
	var error:=storage.new_world(selected,confirmed,garden_name)
	if error!=OK: notice.text="Could not create this Garden (error %d)."%error;select_slot(selected);return
	launch(false)

func continue_game() -> void:
	if not continue_button.disabled: launch(false)

func join_game() -> void:
	if not transitioning and not join_button.disabled: launch(true)

func _rejoin_profile() -> Dictionary:
	var slot := int(_rejoin_offer.slot)
	if slot < 0 or slot >= characters.count(): return {}
	var profile := character_summary(slot)
	if not profile.exists or profile.active or profile.error != OK or profile.identity != _rejoin_offer.identity:
		return {}
	return profile

func _refresh_rejoin_card() -> void:
	var profile := _rejoin_profile()
	var available := not profile.is_empty() and content_valid and production_backend_ready
	var feedback := _rejoin_feedback
	if not production_backend_ready:
		feedback = "The persistence library is unavailable. Rejoin requires a compatible game build."
	elif not content_valid:
		feedback = "This build has invalid content. Use a verified game copy to rejoin."
	elif profile.is_empty() and str(_persistence_return.get("notice", "")).is_empty():
		feedback = "This traveler’s save is unavailable. Open Characters to review it."
	rejoin_card.present(_rejoin_offer, profile, available, feedback)

func _request_rejoin() -> void:
	if transitioning: return
	if _rejoin_profile().is_empty() or not content_valid or not production_backend_ready:
		_refresh_rejoin_card()
		return
	selected_character = int(_rejoin_offer.slot)
	network_address = str(_rejoin_offer.address)
	network_port = int(_rejoin_offer.port)
	notice.text = ""
	launch(true, _rejoin_offer)
	if not transitioning:
		_rejoin_feedback = notice.text
		_refresh_rejoin_card()

func launch(join: bool, rejoin: Dictionary = {}) -> void:
	preload("res://diagnostic_journal.gd").event("menu","world_launch",{"join":join,"world_slot":selected,"character_slot":selected_character})
	if transitioning:
		return
	if not character_ready(): notice.text="Choose an available character first.";return
	if guarded_persistence:
		_launch_guarded(join, rejoin)
		return
	var location := storage.paths(selected)
	var traveller := characters.paths(selected_character)
	var legacy = storage.Legacy
	var participants := PackedStringArray([traveller.character])
	if not join:
		participants.append_array(storage._legacy_scope(location))
	var claimed: Error = legacy.run(participants, func(_plan):
		var profile_error := characters.claim(selected_character)
		if profile_error != OK: return profile_error
		if not join:
			var slot_error := storage.claim(selected)
			if slot_error != OK:
				characters.release(selected_character)
				return slot_error
		return OK)
	if claimed != OK:
		notice.text="Could not open the selected save (error %d)."%claimed
		refresh_characters()
		select_slot(selected)
		return
	transitioning=true
	storage.remember_slot(selected);characters.remember(selected_character)
	var game=load("res://world.tscn").instantiate()
	game.settings_path=settings_path
	game.network_session.configure_endpoint(network_address,network_port if join else host_port)
	game.active_slot=selected
	game.active_character_slot=selected_character;game.character_slot_claimed=true;game.character_storage_root=characters.root_path
	game.slot_claimed=not join
	game.slot_storage_root=storage.root_path
	game.progress.path=location.garden
	game.local_character.path=characters.paths(selected_character).character
	game.guest_character.path=characters.paths(selected_character).character
	game.network_session.configure_join_origin(join)
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	preload("res://title_music.gd").set_playing(get_tree(),false)
	if join:
		var error: int=game.session_world.join("", 0, rejoin)
		if error!=OK:
			game.return_to_main_menu(game.status)
	elif host_choice.button_pressed and not game.expedition_open_failed and game.network_session.role()=="Solo" and not game.participation.active():
		game.request_host_session()
	queue_free()


func request_delete_save() -> void:
	if transitioning or delete_button.disabled: return
	var data:=garden_summary(selected)
	if data.active or not data.exists: return
	pending_delete=selected
	if guarded_persistence:
		pending_delete_digest = data.digest
	var target_name: String = data.get("garden_name", "")
	if target_name.is_empty(): target_name = "Garden Slot %d" % (pending_delete + 1)
	deletion_confirmation.open(target_name, _garden_status(data))

func confirm_delete_save() -> void:
	var target:=pending_delete
	if guarded_persistence:
		if transitioning or target < 0 or pending_delete_digest.is_empty(): return
		var result := GuardedSession.outcome(storage.delete_world_guarded(target, true, pending_delete_digest))
		_finish_guarded_deletion(result, deletion_confirmation, "Garden deleted. Your travelers are preserved.")
		pending_delete = -1
		pending_delete_digest = ""
		return
	pending_delete=-1
	if transitioning or target<0: return
	var error:=storage.delete_world(target,true)
	if error==OK: notice.text="Garden deleted. Your travelers are preserved."
	elif error==ERR_BUSY: notice.text="Slot %d is in use or has pending save recovery. Your files were preserved."%(target+1)
	else: notice.text="Could not delete Slot %d (error %d). Recovery files remain in the slot's backups folder."%[target+1,error]
	select_slot(selected)

func validate_build() -> void:
	var errors: Array=preload("res://content_validator.gd").validate()
	if errors.is_empty(): return
	content_valid=false
	notice.text="This build has invalid content. Please use a validated game copy. Details are in the game log."
	for message in errors: push_error(str(message))
	new_button.disabled=true;continue_button.disabled=true;join_button.disabled=true

func request_ip_join() -> void:
	if transitioning:
		return
	show_page(2)
	coop_setup.show_join()
	coop_setup.address_field.grab_focus()

func apply_network_settings(address: String,port: int,join: bool) -> void:
	var error:=Network.save_settings(storage.root_path,address,port,join)
	if join:
		network_address=address
		network_port=port
		join_game()
	else:
		host_port=port
		coop_setup.host_port.set_value_no_signal(port)
		notice.text="Hosting port set to UDP %d."%port if error==OK else "The hosting port could only be set for this session."

func request_delete_character() -> void:
	if transitioning or delete_character_button.disabled:return
	var data=character_summary(selected_character)
	if data.active or not data.exists:return
	pending_character_delete=selected_character
	pending_character_digest=data.digest if guarded_persistence else FileAccess.get_sha256(characters.paths(selected_character).character)
	var target_name: String = data.name if data.error == OK else "Character Slot %d" % (selected_character + 1)
	var status := "%s · Level %d" % [data.class_name, data.level] if data.error == OK else "Profile needs attention"
	character_deletion.open(target_name, status)
func confirm_delete_character() -> void:
	if guarded_persistence:
		if transitioning or pending_character_delete < 0 or pending_character_digest.is_empty(): return
		var result := GuardedSession.outcome(characters.delete_character_guarded(pending_character_delete, true, pending_character_digest))
		_finish_guarded_deletion(result, character_deletion, "Character Slot %d deleted. Your Gardens are preserved." % (pending_character_delete + 1))
		pending_character_delete = -1
		pending_character_digest = ""
		return
	var target=pending_character_delete;var digest=pending_character_digest;pending_character_delete=-1;pending_character_digest=""
	if transitioning or target<0:return
	var error=characters.delete_character(target,true,digest)
	notice.text="Character Slot %d deleted. Your Gardens are preserved."%(target+1) if error==OK else "That character changed or is in use. Reopen the confirmation." if error==ERR_BUSY else "Could not delete this character. Existing files are preserved (error %d)."%error
	refresh_characters();select_slot(selected)

func _finish_guarded_deletion(result: Dictionary, dialog: SaveLedger, success: String) -> void:
	if GuardedSession.completed(result):
		dialog.hide()
		notice.text = success
	else:
		notice.text = GuardedSession.notice(result)
		dialog.show_failure(notice.text)
	refresh_characters()
	select_slot(selected)

func _create_character_guarded(character_name: String, class_id: int, appearance: Array) -> void:
	var target := creating_slot
	if target < 0: return
	var boundary := characters.update_guarded(target, character_name, class_id, appearance, editing_profile_digest) if editing_profile else characters.create_guarded(target, character_name, class_id, appearance)
	var result := GuardedSession.outcome(boundary)
	if not GuardedSession.completed(result):
		creator.title = GuardedSession.notice(result)
		creator.get_ok_button().disabled = true
		creating_slot = -1
		refresh_characters()
		select_slot(selected)
		return
	creator.dismiss()
	selected_character = target
	creating_slot = -1
	var start_garden := start_garden_after_creation
	start_garden_after_creation = false
	var remembered := GuardedSession.outcome(characters.remember_guarded(target))
	notice.text = "%s is ready. Choose a Garden to start, continue, or join." % character_summary(target).name if GuardedSession.completed(remembered) else GuardedSession.notice(remembered)
	refresh_characters()
	select_slot(selected)
	if start_garden: new_game.call_deferred()

func _launch_guarded(join: bool, rejoin: Dictionary = {}, accepted_assignment: Dictionary = {}) -> void:
	if production_route and not production_backend_ready: return
	var profile := character_summary(selected_character)
	var garden := {} if join else garden_summary(selected)
	if profile.state != "healthy" or (not join and garden.state != "healthy"):
		notice.text = GuardedSession.label(profile.state if profile.state != "healthy" else garden.state)
		return
	var location := storage.paths(selected)
	var game = load("res://world.tscn").instantiate()
	game.name = "MysticalGarden"
	if get_tree().root.has_node(NodePath(game.name)):
		game.free()
		notice.text = "The previous session is still closing. Try again in a moment."
		return
	game.settings_path = settings_path
	game.network_session.configure_endpoint(network_address,network_port if join else host_port)
	game.active_slot = selected
	game.active_character_slot = selected_character
	game.character_storage_root = characters.root_path
	game.slot_storage_root = storage.root_path
	game.progress.path = location.garden
	game.local_character.path = characters.paths(selected_character).character
	game.guest_character.path = game.local_character.path
	game.network_session.configure_join_origin(join)
	if has_meta(&"experimental_terrain"):
		game.set_meta(&"experimental_terrain", true)
	var session_owner: GuardedSession = game.persistence_session
	var result := session_owner.start(game.progress, game.local_character, game.guest_character, null if join else storage, selected, garden.get("digest", ""), characters, selected_character, profile.digest, (production_route or game.has_meta(&"experimental_terrain")))
	if not GuardedSession.completed(result):
		game.free()
		notice.text = GuardedSession.notice(result)
		if join: coop_setup.show_failure(notice.text)
		refresh_characters()
		select_slot(selected)
		return
	game.portable_inventory=true
	var custody: Dictionary=game.local_character.inventory_custody
	if InventoryCustody.locked(custody) and ((join and custody.endpoint=="") or (not join and (custody.endpoint!="" or custody.origin!=game.progress.archive.origin))):
		session_owner.release();game.free()
		notice.text="Your personal inventory is held by another Garden. Open the original local Garden or reconnect to the original host first."
		return
	if not join and not InventoryCustody.locked(custody) and InventoryCustody.needs_host_assignment(game.progress):
		# A pre-Archive Garden can have a provisional random origin on each read.
		# Authorize the exact reviewed save paths and durable bytes, not that
		# transient value. Persist the new origin only in the guarded checkout.
		var reviewed: Dictionary={"character":game.local_character.identity,"character_path":game.local_character.path,"garden_path":game.progress.path,"profile":profile.digest,"garden":garden.digest}
		if accepted_assignment != reviewed:
			var traveler: String = game.local_character.data.name
			var garden_name: String = garden.get("garden_name", "")
			if garden_name.is_empty(): garden_name = "Garden Slot %d" % (selected + 1)
			session_owner.release()
			game.free()
			var prompt := _older_save_review(_launch_guarded.bind(false, {}, reviewed))
			prompt.open_assignment(garden_name, traveler, profile.get("class_name", ""))
			return
		game.legacy_inventory_assignment=true
	if not join:
		var preference := GuardedSession.outcome(storage.remember_slot_guarded(selected))
		if not GuardedSession.completed(preference):
			session_owner.release()
			game.free()
			notice.text = GuardedSession.notice(preference)
			return
	transitioning = true
	game.character_slot_claimed = true
	game.slot_claimed = not join
	get_tree().root.add_child(game)
	if join and game.session_world.join("", 0, rejoin) != OK:
		notice.text = game.status
		coop_setup.show_failure(notice.text)
		game.release_slot()
		game.queue_free()
		get_tree().auto_accept_quit = true
		transitioning = false
		return
	get_tree().current_scene = game
	preload("res://title_music.gd").set_playing(get_tree(),false)
	if not join and host_choice.button_pressed and not game.expedition_open_failed and game.network_session.role()=="Solo" and not game.participation.active(): game.request_host_session()
	queue_free()


## Passive presentation from the completed world. This cannot reopen a session,
## clear a recovery hold or authorize a write; recovery still inspects disk.
func accept_persistence_return(view: Dictionary) -> void:
	_persistence_return = view.duplicate(true)
	guarded_persistence = bool(_persistence_return.get("guarded", false))
	return_message = str(_persistence_return.get("message", ""))

func persistence_return_view() -> Dictionary:
	return _persistence_return.duplicate(true)
