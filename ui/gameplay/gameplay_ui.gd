extends CanvasLayer
## Owns the gameplay HUD, overlay frames and checkpoint presentation.
## Receives display values and emits requests; it never receives Game or actors.
signal requested(command: String, data: Dictionary)
signal overlay_opened

const Style = preload("res://root_ui.gd")
const Settings = preload("res://app_settings.gd")
const WildsStyle = preload("res://ui/gameplay/wilds_upgrade_style.gd")
const CARD_BORDERS: Dictionary[String, Texture2D] = {
	"Common": preload("res://assets/ui/card_borders/common_paper_birch.png"),
	"Uncommon": preload("res://assets/ui/card_borders/uncommon_moss_green.png"),
	"Rare": preload("res://assets/ui/card_borders/rare_slate_blue.png"),
	"Epic": preload("res://assets/ui/card_borders/epic_amethyst.png"),
	"Unique": preload("res://assets/ui/card_borders/unique_dusty_rose.png"),
	"Mythic": preload("res://assets/ui/card_borders/mythic_garnet.png"),
}
var _panels: Dictionary = {}
var _features: Dictionary = {}
var _cinematic: Node
var _collection: VBoxContainer
var _collection_status := ""
var _session_return: Button
@onready var _inventory_mount: VBoxContainer = %InventoryMount
@onready var _bestiary_entries: VBoxContainer = %BestiaryEntries
var _bestiary_records: Array = []
@onready var _travel_panel: PanelContainer = %TravelPanel
@onready var _travel_label: Label = %TravelLabel
@onready var _ready_button: Button = %ReadyButton
@onready var _unready_button: Button = %UnreadyButton
@onready var _connection_panel: PanelContainer = %ConnectionPanel
@onready var _connection_label: Label = %ConnectionLabel
var _connection_steps: VBoxContainer
const CONNECTION_PHASES := {
	"connect": "Connect to host",
	"compatibility": "Check game versions",
	"character": "Register your traveler",
	"garden": "Load the host’s Garden",
}
@onready var _deposit_menu: PanelContainer = %DepositMenu
@onready var _deposit_pick: ItemList = %DepositPick
var _deposit_items: Array = []
var _deposit_remaining := 0
@onready var _deposit_button: Button = %DepositButton
@onready var _abandon_confirmation: ConfirmationDialog = %AbandonConfirmation
@onready var _abandon_button: Button = %AbandonButton
@onready var _checkpoint_menu: PanelContainer = %CheckpointMenu
@onready var _checkpoint_cards: HBoxContainer = %CheckpointCards
@onready var _checkpoint_notice: Label = %CheckpointNotice
@onready var _checkpoint_skip: Button = %CheckpointSkip
@onready var _checkpoint_reroll: Button = %CheckpointReroll
var _checkpoint_offer_revision := 0
var checkpoint_motion_enabled: Callable
@onready var _guide: Label = %Guide
@onready var _feedback: Label = %Feedback
@onready var _session_label: Label = %SessionLabel
@onready var _field_guide: PanelContainer = %FieldGuide
@onready var _overlay: Container = %Overlay
@onready var _overlay_shade: ColorRect = %OverlayShade
@onready var _session_menu: PanelContainer = %SessionMenu
@onready var _pack_menu: PanelContainer = %PackMenu
@onready var _menu_notice: Label = %MenuNotice
@onready var _detail_label: Label = %DetailLabel
@onready var _bestiary_menu: PanelContainer = %BestiaryMenu
@onready var _player_hud: Control = %PlayerHud
@onready var _prompt_panel: PanelContainer = %PromptPanel
@onready var _interaction_cue: Control = %InteractionCue
@onready var _toast_panel: PanelContainer = %ToastPanel
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _leave_button: Button = %LeaveButton
@onready var _save_button: Button = %SaveButton
@onready var _title_confirmation: ConfirmationDialog = %TitleConfirmation
@onready var _title_exit_warning: String = _title_confirmation.dialog_text
@onready var _arena_button: Button = %ArenaButton
@onready var _arena_setup_button: Button = %ArenaSetupButton

func _enter_tree() -> void:
	# Apply the shared theme before scene-authored children initialize their sizes.
	$Surface.theme = Style.make_theme()

func _ready() -> void:
	%MenuButton.pressed.connect(menu_input)
	_collection = preload("res://ui/gameplay/collection_feedback.gd").new()
	_player_hud.add_child(_collection)
	_overlay.visibility_changed.connect(_collection.hide)
	_player_hud.garden_hud.storage_requested.connect(func():
		if not is_overlay_open() and not cinematic_active(): toggle_panel("pack"))
	refresh_shortcuts()
	%Resume.pressed.connect(close_panels)
	_session_menu.visibility_changed.connect(func():
		if _session_menu.visible and _overlay.visible: %Resume.grab_focus())
	%InventoryButton.pressed.connect(func(): _open_session_page("pack", %InventoryButton))
	%GuideButton.pressed.connect(func(): _open_session_page("guide", %GuideButton))
	%BestiaryButton.pressed.connect(func(): _open_session_page("bestiary", %BestiaryButton))
	%SettingsButton.pressed.connect(func(): requested.emit("settings",{}))
	_save_button.pressed.connect(func(): requested.emit("save",{}))
	_host_button.pressed.connect(func(): requested.emit("host",{}))
	_join_button.pressed.connect(func(): requested.emit("join",{}))
	_leave_button.pressed.connect(func(): requested.emit("leave",{}))
	_abandon_button.pressed.connect(func(): requested.emit("abandon",{}))
	%SaveQuitButton.visible = false
	_title_confirmation.theme = $Surface.theme
	_abandon_confirmation.theme = $Surface.theme
	%SaveQuitButton.pressed.connect(func(): requested.emit("save_quit",{}))
	%TitleButton.pressed.connect(func(): requested.emit("title",{}))
	_arena_button.pressed.connect(func(): requested.emit("arena_open",{}))
	_arena_setup_button.pressed.connect(func(): requested.emit("arena_setup",{}))
	_ready_button.pressed.connect(func(): requested.emit("ready",{"unready":false}))
	_unready_button.pressed.connect(func(): requested.emit("ready",{"unready":true}))
	build_connection_progress()
	%CancelConnection.pressed.connect(func(): requested.emit("cancel_connection",{}))
	_title_confirmation.confirmed.connect(func(): requested.emit("confirm_title",{}))
	_abandon_confirmation.confirmed.connect(func(): requested.emit("confirm_abandon",{}))
	for button: Button in [%CloseInventory, %CloseGuide, %CloseBestiary]:
		button.pressed.connect(menu_input)
	_deposit_button.pressed.connect(_request_deposit)
	_deposit_pick.item_selected.connect(func(_index: int): _present_deposit_selection())
	WildsStyle.darken(_deposit_menu,Color("#20251f"))
	%RootPreview.add_theme_stylebox_override("panel",WildsStyle.panel(Color("#19201b"),Color("#4c5446"),8))
	_deposit_pick.add_theme_stylebox_override("panel",WildsStyle.panel(Color("#1f241f"),Color("#4c5446"),6))
	_deposit_pick.add_theme_stylebox_override("selected",WildsStyle.panel(Color("#363d30"),Color("#d4c08a"),4))
	_deposit_pick.add_theme_stylebox_override("selected_focus",WildsStyle.panel(Color("#363d30"),Color("#d4c08a"),4))
	WildsStyle.action(_deposit_button,true)
	%KeepExploring.pressed.connect(close_panels)
	_checkpoint_skip.pressed.connect(func():
		if _checkpoint_offer_revision > 0: choose_checkpoint("skip"))
	_checkpoint_reroll.pressed.connect(func(): choose_checkpoint("reroll"))
	WildsStyle.action(_checkpoint_reroll)
	WildsStyle.action(_checkpoint_skip)
	WildsStyle.darken(_checkpoint_menu)
	_overlay.inventory_drop_requested.connect(func(data: Dictionary): requested.emit("inventory_drop",data))
	_overlay.bind_inventory_panel(_pack_menu)
	_panels.merge({"session":_session_menu,"pack":_pack_menu,"guide":_field_guide,
		"bestiary":_bestiary_menu,
		"deposit":_deposit_menu,"checkpoint":_checkpoint_menu})
	configure_arena_menu(false)
	close_panels()

func refresh_shortcuts() -> void:
	%MenuButton.text = _shortcut("Menu", "session_menu")
	%InventoryButton.text = _shortcut("Inventory", "pack_menu")
	%GuideButton.text = _shortcut("Field Guide", "field_guide")
	var sections := [
		"CONTROLS",
		_shortcut("Move", "up") + " / " + Settings.hint("left") + " / " + Settings.hint("down") + " / " + Settings.hint("right"),
		_shortcut("Attack", "attack") + "    " + _shortcut("Dodge", "dodge"),
		_shortcut("Class skills", "class_skill") + " / " + Settings.hint("class_skill_two") + "    " + _shortcut("Core skill", "core_skill"),
		"Hold the attack button to charge certain weapons. Release to attack.",
		"",
		"IN THE GARDEN",
		_shortcut("Interact", "interact") + " at the Heart to research, the Altar to combine items, or the Wilds Gate to craft and depart.",
		"Interact at beds to plant or harvest, and at water to fill your vessel.",
		_shortcut("Harvest seeds", "flower") + "    " + _shortcut("Inventory", "pack_menu") + "    " + _shortcut("Progression", "progression"),
		"",
		"IN THE WILDS",
		"Interact to collect loot, use grafting altars or continue at the gate.",
		_shortcut("Extract", "extract") + " at every sixth cleared gate.",
		_shortcut("Run summary", "run_summary") + "    " + _shortcut("Floor map", "floor_map"),
	]
	%GuideControls.text = "\n".join(sections)

func _shortcut(caption: String, action: String) -> String:
	return "%s  ·  %s" % [caption, Settings.hint(action)]

func _request_deposit() -> void:
	var selection := _deposit_pick.get_selected_items()
	if _deposit_button.disabled or selection.is_empty() or not panel_is_open("deposit"): return
	_deposit_button.disabled = true
	requested.emit("bank",{"command":_deposit_pick.get_item_metadata(selection[0])})
	close_panels()

func show_checkpoint_offer(offer: Dictionary, wallet: int, floor_number: int, waiting: bool) -> void:
	# Rendering receives detached host-owned offer data; it never rolls or acquires.
	offer = offer.duplicate(true)
	var cards: Array = offer.choices
	_checkpoint_offer_revision = int(offer.revision)
	_checkpoint_reroll.visible = not waiting and not offer.closed and not offer.exhausted
	for child in _checkpoint_cards.get_children():
		_checkpoint_cards.remove_child(child)
		child.queue_free()
	%CheckpointFloor.text = "Checkpoint %d" % floor_number
	%CheckpointBudget.text = "%d Essence   ·   %d/%d upgrades claimed" % [wallet,offer.acquired,offer.limit]
	if offer.exhausted:
		_checkpoint_notice.text = "Upgrade limit reached. Continue at the Gate."
	elif offer.closed:
		_checkpoint_notice.text = "This checkpoint choice is complete."
	elif cards.is_empty():
		_checkpoint_notice.text = "No eligible upgrades for your build. Continue at the Gate."
	else:
		_checkpoint_notice.text = "Choose one free upgrade."
	var cost: int = offer.reroll_cost
	_checkpoint_reroll.text = "Reroll · %d Essence" % cost if cost > 0 else "Rerolls used"
	_checkpoint_reroll.disabled = not offer.reroll_enabled
	_checkpoint_reroll.tooltip_text = offer.reroll_reason
	if waiting:
		_checkpoint_notice.text = "Ready. Waiting for party."
	for data in cards:
		_add_checkpoint_card(data,int(offer.revision),waiting)
	_checkpoint_skip.text = "Waiting for party…" if waiting else "Continue at the Gate" if offer.exhausted or offer.closed or cards.is_empty() else "Skip upgrade"
	_checkpoint_skip.disabled = waiting
	if not _checkpoint_menu.visible:
		toggle_panel("checkpoint")


func _add_checkpoint_card(data: Dictionary, revision: int, waiting: bool) -> void:
	const WIDTH := 222.0
	var grade: String = "Unique" if data.unique else data.rarity
	var accent: Color = WildsStyle.CARD_TINTS.get(grade,WildsStyle.ACCENT)
	var frame := Style.panel(_checkpoint_cards,WildsStyle.PANEL,Vector2(22,22))
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.custom_minimum_size = Vector2(WIDTH,302)
	var border: StyleBoxTexture = frame.get_theme_stylebox("panel")
	border.texture = CARD_BORDERS.get(grade,border.texture)
	border.draw_center = false
	var backing := ColorRect.new()
	backing.color = WildsStyle.INSET
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(backing)
	var corruption := WildsStyle.Corruption.new(frame,border,checkpoint_motion_enabled)
	corruption.name = "Corruption"
	frame.add_child(corruption)
	frame.mouse_entered.connect(corruption.pulse)

	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation",6)
	frame.add_child(card)
	var crest := PanelContainer.new()
	crest.add_theme_stylebox_override("panel",WildsStyle.panel(Color("#291b30"),Color("#3c2b43"),5))
	card.add_child(crest)
	var sigil := Style.label(crest,22,accent)
	sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sigil.text = {"Core":"✿","Form":"◆","Catalyst":"✧","Weapon":"✦"}.get(data.scope,"◇")
	var scope := Style.label(card,13,accent)
	scope.name = "Grade"
	scope.text = "%s · %s" % [data.scope,grade]
	var title := Style.label(card,19,WildsStyle.INK)
	title.name = "CardTitle"
	title.text = str(data.title)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 92
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = WIDTH - 58
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var description := Style.label(body,14,WildsStyle.INK)
	description.name = "CardDescription"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text = str(data.description)
	var preview: String = data.get("preview","")
	if not preview.is_empty():
		var forecast := Style.label(body,13,accent)
		forecast.name = "CardForecast"
		forecast.text = preview
		forecast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var detail := Style.label(body,13,WildsStyle.MUTED)
	detail.name = "CardDetail"
	detail.text = str(data.get("detail",""))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.hide()

	if not detail.text.is_empty():
		var toggle := Style.WrappedTooltipButton.new()
		toggle.name = "CardDetailsButton"
		toggle.text = "Details"
		toggle.toggle_mode = true
		toggle.tooltip_text = detail.text
		card.add_child(toggle)
		WildsStyle.action(toggle)
		toggle.focus_entered.connect(corruption.pulse)
		toggle.toggled.connect(func(expanded: bool):
			toggle.text = "Hide details" if expanded else "Details"
			detail.visible = expanded
			scroll.focus_mode = Control.FOCUS_ALL if expanded else Control.FOCUS_NONE
			if expanded: scroll.ensure_control_visible.call_deferred(detail)
			else: scroll.scroll_vertical = 0)
	var choice := int(data.choice)
	var action: String = Settings.CHECKPOINT_INPUTS[choice] if choice >= 0 and choice < Settings.CHECKPOINT_INPUTS.size() else ""
	var key := Settings.hint(action)
	var caption := "Take upgrade" if key == "Unbound" else "%s · Take upgrade" % key
	var button := _button(card,caption,func(): requested.emit("checkpoint",{"revision":revision,"choice":str(choice)}))
	WildsStyle.action(button,true)
	button.focus_entered.connect(corruption.pulse)
	button.disabled = waiting or not bool(data.enabled)

var _results_panel: PanelContainer
var _results_content: PanelContainer
var _results_binding := ""
var _results_run := 0
var _visible_report := {}
var _results_opened := false

func expedition_result(connection: String, run: int, report: Dictionary) -> void:
	if run <= 0 or (not report.is_empty() and report.get("run",0) != run): return
	if connection != _results_binding:
		_results_opened = false
		_visible_report.clear()
		_results_binding = connection
		_results_run = 0
	if run < _results_run: return
	if run > _results_run:
		_results_opened = false
		_visible_report.clear()
		if panel_is_open("expedition_results"): close_panels()
	_results_run = run
	if report.is_empty() or _results_opened: return
	_visible_report = report.duplicate(true)
	_results_opened = true
	if _results_panel == null:
		_results_panel = create_overlay_panel(Color("#21191b"),Vector2.ZERO)
		_results_panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
		_panels["expedition_results"] = _results_panel
		_results_content = preload("res://ui/gameplay/expedition_summary.gd").new()
		_results_panel.add_child(_results_content)
		_results_content.connect("dismissed",close_panels)
	_results_content.call("present",report)
	ensure_panel("expedition_results")
	_results_content.call("focus_navigation")

func visible_expedition_result() -> Dictionary:
	return _visible_report.duplicate(true) if panel_is_open("expedition_results") else {}

func present_travel(state: Dictionary) -> void:
	_travel_panel.visible=not state.is_empty() and not _overlay.visible
	if state.is_empty(): return
	var count := 0
	for member in state.members:
		count += int(member.ready)
	var extraction: bool=state.kind=="extract"
	if extraction:
		_travel_label.text="Extraction vote · %d/%d agree\nThe party returns when everyone agrees."%[count,state.members.size()]
	else:
		var title: String="Enter "+str(state.get("goal","the Wilds")) if state.kind=="depart" else "Next stage"
		_travel_label.text="%s - %d/%d ready"%[title,count,state.members.size()]
	_ready_button.text="Agree to extract" if extraction else "Ready at Gate"
	_unready_button.text=("Withdraw vote" if state.ready else "Decline") if extraction else "Not Ready"
	_ready_button.disabled=bool(state.ready)
	_unready_button.disabled=not extraction and not bool(state.ready)

## Receipt lines extend the current human-readable message over the existing RPC.
func accept_collection(message: String) -> String:
	if not is_instance_valid(_collection) or not message.contains("\n+"):
		return message
	var prose := PackedStringArray()
	var now := Time.get_ticks_msec()
	var lines := message.split("\n")
	for line: String in lines:
		if not _collection.accept(line,now): prose.append(line)
	if not prose.is_empty() and prose.size() < lines.size(): _collection_status = prose[0]
	return "\n".join(prose)

func present_feedback(message: String, pending: bool) -> void:
	_feedback.text = message
	if not _collection_status.is_empty():
		if message == _collection_status: _feedback.text = ""
		else: _feedback.text = message.trim_prefix(_collection_status + "\n")
	if pending: _interaction_cue.hide()
	var message_width := 0.0
	for line in _feedback.text.split("\n"):
		message_width = maxf(message_width, _feedback.get_theme_font("font").get_string_size(line,
			HORIZONTAL_ALIGNMENT_LEFT, -1, _feedback.get_theme_font_size("font_size")).x)
	_feedback.custom_minimum_size.x = minf(message_width + 2.0, 500.0)
	var fresh_notice := not _feedback.text.is_empty()
	_toast_panel.z_index = 1 if pending else 0
	_toast_panel.visible = fresh_notice and (not _overlay.visible or (pending and not _session_menu.visible))
	_menu_notice.text = _feedback.text
	_menu_notice.visible = not message.is_empty()


# Only variable offer/feature content is constructed at runtime. Static shell layout is scene-authored.
func _button(parent: Control, caption: String, action: Callable) -> Button:
	return Style.button(parent,caption,action,Control.FOCUS_ALL if is_instance_valid(_overlay) and _overlay.is_ancestor_of(parent) else Control.FOCUS_NONE)

## The view owns active playback; the shell exposes it as input eligibility.
func bind_cinematic(view: Node) -> void:
	assert(not is_instance_valid(_cinematic))
	_cinematic=view
func cinematic_active() -> bool:
	return is_instance_valid(_cinematic) and _cinematic.is_active()

func is_overlay_open() -> bool:
	return _overlay.visible

func panel_is_open(kind: String) -> bool:
	return is_overlay_open() and _panels.has(kind) and _panels[kind].visible

func toggle_panel(kind: String) -> void:
	if _panels.has(kind): toggle_external(_panels[kind])

func _open_session_page(kind: String, origin: Button) -> void:
	toggle_panel(kind)
	_session_return = origin
	if kind == "bestiary": requested.emit("refresh_bestiary",{})
	for button: Button in [%CloseInventory, %CloseGuide, %CloseBestiary]:
		button.text = "Back to Game Menu"

func menu_input() -> void:
	if is_instance_valid(_session_return):
		var origin := _session_return
		toggle_panel("session")
		origin.grab_focus()
	elif is_overlay_open():
		close_panels()
	else:
		toggle_panel("session")

func close_panels() -> void:
	toggle_external(null)

func ensure_panel(kind: String) -> void:
	if not panel_is_open(kind): toggle_panel(kind)

func toggle_external(panel: PanelContainer) -> void:
	# All overlay frames, including feature-owned Garden views, share one lifecycle.
	assert(panel == null or panel.get_parent() == _overlay)
	if is_instance_valid(_session_return):
		_session_return = null
		for button: Button in [%CloseInventory, %CloseGuide, %CloseBestiary]:
			button.text = "Close"
	var open := panel != null and not (_overlay.visible and panel.visible)
	_overlay.visible = open
	_overlay_shade.visible = open
	for child in _overlay.get_children():
		if child is Control: child.visible = open and child == panel
	if open:
		_interaction_cue.hide()
		overlay_opened.emit()
		_focus_panel.call_deferred(panel)

func _focus_panel(panel: PanelContainer) -> void:
	if not is_instance_valid(panel) or not panel.is_visible_in_tree():return
	var focused:=get_viewport().gui_get_focus_owner()
	if focused!=null and panel.is_ancestor_of(focused):return
	# Opening inventory must not initially focus its policy-mutation control.
	if panel==_pack_menu and _features.has("inventory"):
		_features.inventory.storage_pick.grab_focus()
		return
	for candidate in panel.find_children("*","Control",true,false):
		if candidate.is_visible_in_tree() and candidate.focus_mode==Control.FOCUS_ALL and not (candidate is BaseButton and candidate.disabled):
			candidate.grab_focus()
			return

func create_overlay_panel(color: Color, margin: Vector2) -> PanelContainer:
	var panel := Style.panel(_overlay,color,margin)
	panel.hide()
	return panel

func mount_prompt_control(control: Control) -> void:
	_detail_label.get_parent().add_child(control)

func mount_feature(kind: String, view: Control) -> void:
	# The shell owns frames. The feature owns its content and existing domain port.
	assert(not _features.has(kind))
	_features[kind] = view
	if kind == "progression":
		view.refresh_requested.connect(func(selection: Dictionary): requested.emit("refresh_progression",selection.duplicate(true)))
		view.requested.connect(_feature_request)
	if kind in ["inventory","loadout","summary"]:
		view.refresh_requested.connect(func(): requested.emit("refresh_"+kind,{}))
	if kind != "progression": view.requested.connect(_feature_request)
	view.name = kind.to_pascal_case()+"View"
	if kind == "inventory":
		_inventory_mount.add_child(view)
		_inventory_mount.move_child(view,0)
	elif kind == "summary":
		_overlay.add_child(view)
		_panels[kind] = view
	else:
		var frame := create_overlay_panel(Color("#14262b"),Vector2(20,14))
		frame.name = kind.to_pascal_case()+"Menu"
		if kind == "graft":
			frame.self_modulate = WildsStyle.FRAME_TINT
			WildsStyle.darken(frame)
		if kind == "loadout":
			frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_panels[kind] = frame
		frame.add_child(view)
	if kind != "inventory": _panels[kind].hide()

func refresh_inventory() -> void:
	_features.inventory.refresh()

func show_loadout() -> void:
	ensure_panel("loadout")
	_features.loadout.refresh()

func show_progression(from_crafting := false, heart := false) -> void:
	var view: Control = _features.progression
	if from_crafting:
		view.open_from_crafting()
	elif heart:
		view.tabs.current_tab = 1
		view.refresh()
		toggle_panel("progression")
		view.request_tree_base()
	else:
		toggle_panel("progression")

func show_graft(data: Dictionary) -> void:
	_features.graft.set_data(data)
	ensure_panel("graft")

func show_altar(data: Dictionary) -> void:
	_features.altar.begin(data)
	ensure_panel("altar")

func update_altar(data: Dictionary) -> void:
	_features.altar.set_data(data)

func show_planting(slot: int, stock: Array, selection_enabled := true,shared: Array=[]) -> void:
	_features.planting.begin(slot,stock,shared)
	_features.planting.set_selection_enabled(selection_enabled)
	ensure_panel("planting")

## World integration supplies eligibility; views never query actors or terrain.
func present_world_access(kind: String, allowed: bool) -> void:
	if not allowed and panel_is_open(kind): close_panels()

func present_planting_access(allowed: bool) -> void:
	if panel_is_open("planting"): _features.planting.set_selection_enabled(allowed)

func toggle_summary() -> void:
	if is_overlay_open() and not panel_is_open("summary"): return
	toggle_panel("summary")
	if panel_is_open("summary"): _features.summary.opened()

func close_run_flow() -> void:
	for kind in ["checkpoint","loadout","session","graft","altar"]:
		if panel_is_open(kind):
			close_panels()
			return
	if panel_is_open("progression") and _features.progression.from_crafting: close_panels()

func choose_checkpoint(choice: String) -> void:
	if _checkpoint_offer_revision > 0:
		requested.emit("checkpoint",{"revision":_checkpoint_offer_revision,"choice":choice})

func checkpoint_revision() -> int:
	return _checkpoint_offer_revision

func show_abandon_confirmation() -> void:
	_abandon_confirmation.popup_centered()

func show_title_confirmation(only_absent_explorers := false) -> void:
	if only_absent_explorers:
		_title_confirmation.dialog_text = "End the expedition for the disconnected explorers? Their protected cargo will return to the Garden. They can no longer rejoin this run."
	else:
		_title_confirmation.dialog_text = _title_exit_warning
	_title_confirmation.popup_centered(Vector2i(540,220))

func build_connection_progress() -> void:
	var content := _connection_label.get_parent() as VBoxContainer
	content.add_theme_constant_override("separation", 8)
	var heading := Style.label(content, 23, Style.INK)
	heading.text = "Joining a Garden"
	content.move_child(heading, 0)
	_connection_label.custom_minimum_size.y = 40
	_connection_steps = VBoxContainer.new()
	_connection_steps.name = "ConnectionSteps"
	content.add_child(_connection_steps)
	content.move_child(_connection_steps, 2)
	for caption: String in CONNECTION_PHASES.values():
		Style.label(_connection_steps, 15, Style.MUTED).text = caption


func present_connection(waiting: bool, message: String, phase := "") -> void:
	_connection_panel.visible = waiting
	if not waiting:
		return
	_connection_label.text = message
	var step := CONNECTION_PHASES.keys().find(phase)
	_connection_steps.visible = step >= 0
	if step < 0:
		return
	for index in _connection_steps.get_child_count():
		var label: Label = _connection_steps.get_child(index)
		var marker := "✓" if index < step else "●" if index == step else "○"
		label.text = "%s   %s" % [marker, CONNECTION_PHASES.values()[index]]
		label.add_theme_color_override("font_color", Color("#a6c088") if index < step else Color("#efd1a6") if index == step else Style.MUTED)

func show_deposit(items: Array, remaining: int) -> void:
	_deposit_items = items.duplicate(true)
	_deposit_remaining = remaining
	_deposit_pick.clear()
	for item: Dictionary in _deposit_items:
		var index := _deposit_pick.add_item(str(item.label))
		_deposit_pick.set_item_metadata(index,item.command)
	%RootAllowance.text = "%d deposit%s left" % [remaining,"" if remaining==1 else "s"] if remaining>0 else "Root used"
	if not items.is_empty(): _deposit_pick.select(0)
	_present_deposit_selection()
	ensure_panel("deposit")
	if _deposit_button.disabled: %KeepExploring.grab_focus()
	else: _deposit_pick.grab_focus()


func _present_deposit_selection() -> void:
	var selection := _deposit_pick.get_selected_items()
	_deposit_button.disabled = selection.is_empty() or _deposit_remaining <= 0
	%RootCarried.hide()
	if selection.is_empty():
		%RootSending.text = "No eligible carried resources."
		return
	var item: Dictionary = _deposit_items[selection[0]]
	%RootSending.text = "Sending 1 × %s" % item.name if item.has("name") else "Sending one unit from %s" % item.label
	if item.has("quantity"):
		%RootCarried.text = "Carried after sending · %d" % maxi(0,int(item.quantity)-1)
		%RootCarried.show()


func present_hud(state: Dictionary, _chart_expanded: bool) -> void:
	if panel_is_open("summary") and not bool(state.get("wild",false)): close_panels()
	# At the Garden gate the workbench and the party vote can both be open.
	_player_hud.party_panel.loadout_left = _panels.loadout.get_global_rect().position.x if panel_is_open("loadout") else INF
	_player_hud.update_state(state.duplicate(true))
	var receipts_allowed := not is_overlay_open() and not cinematic_active() and not bool(state.get("fallen",false))
	_collection.present(_player_hud.collection_anchor(), bool(state.get("wild",false)), receipts_allowed, Time.get_ticks_msec())

func redraw_hud() -> void:
	_player_hud.queue_redraw()

func clear_boss_health() -> void:
	_player_hud.boss_panel.update_view({})

func set_prompt(text: String) -> void:
	_guide.text = text
	_refresh_prompt()

func present_context(prompt: String, details: String) -> void:
	_guide.text = prompt
	_detail_label.text = details
	_refresh_prompt()

func present_interaction(target: Dictionary, camera: Camera3D, offset: Vector3, player_marker: Vector3) -> void:
	_interaction_cue.present({} if is_overlay_open() or cinematic_active() else target,camera,offset,player_marker)

func _refresh_prompt() -> void:
	if is_overlay_open(): _interaction_cue.hide()
	_detail_label.visible = not _detail_label.text.is_empty()
	_prompt_panel.visible = not is_overlay_open() and (not _guide.text.is_empty() or _detail_label.visible)

func present_menu(state: Dictionary) -> void:
	_session_label.text = state.session_text
	%SessionHeading.text = "Expedition" if state.wild else "Garden & Co-op" if state.role == "Solo" else "Co-op Session"
	%SaveQuitButton.visible = state.get("can_resume_exit",false)
	%SaveQuitButton.text = "Disconnect & Rejoin Later" if state.role=="Guest" else "Save & Quit"
	%TitleButton.visible = not %SaveQuitButton.visible or state.get("only_absent_explorers",false)
	%TitleButton.text = "End Expedition & Return to Title" if state.get("only_absent_explorers",false) else "Return to Main Menu"
	_host_button.text = "Share Join Address" if state.role == "Host" else "Host Co-op"
	_host_button.disabled = not state.can_host
	_join_button.disabled = not state.can_join
	_leave_button.disabled = not state.can_leave
	_save_button.disabled = not state.can_save
	_deposit_button.disabled = not state.can_bank or _deposit_remaining <= 0 or _deposit_pick.get_selected_items().is_empty()
	_abandon_button.disabled = not state.wild


func present_bestiary(entries: Array) -> void:
	if entries == _bestiary_records: return
	_bestiary_records = entries.duplicate(true)
	%BestiaryEmpty.visible = entries.is_empty()
	_bestiary_entries.get_parent().visible = not entries.is_empty()
	for row in _bestiary_entries.get_children():
		_bestiary_entries.remove_child(row)
		row.queue_free()
	for entry in _bestiary_records:
		Style.label(_bestiary_entries,16,Color("#e6ddbd")).text = entry.name
		var description := Style.label(_bestiary_entries,13,Color("#bdbda9"))
		description.custom_minimum_size.x = 520
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.text = entry.description

func _feature_request(command: String, data: Dictionary) -> void:
	match command:
		"close": close_panels()
		"build_class_tree": show_progression(true)
		"open_progression": toggle_panel("progression")
		_: requested.emit(command,data.duplicate(true))

func present_inventory(data: Dictionary) -> void:
	_features.inventory.present(data)

func present_loadout(data: Dictionary) -> void:
	_features.loadout.present(data)

func present_summary(data: Dictionary) -> void:
	_features.summary.present(data)

func summary_input(event: InputEvent, allowed: bool) -> bool:
	if not allowed or not event.is_action_pressed("run_summary"): return false
	if is_overlay_open() and not panel_is_open("summary"): return false
	toggle_summary()
	return true

func present_progression(data: Dictionary) -> void:
	_features.progression.present(data)

func configure_arena_menu(available: bool, in_arena: bool = false) -> void:
	_arena_button.visible = available and not in_arena
	_arena_setup_button.visible = in_arena
	for button in [_save_button,_host_button,_join_button,_leave_button,_abandon_button]:
		button.visible = not in_arena
