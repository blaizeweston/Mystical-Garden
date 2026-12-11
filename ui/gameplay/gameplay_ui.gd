extends CanvasLayer
## Owns the gameplay HUD, overlay frames and checkpoint presentation.
## Receives display values and emits requests; it never receives Game or actors.
signal requested(command: String, data: Dictionary)
signal overlay_opened

const Style = preload("res://root_ui.gd")
const ExitSheet = preload("res://ui/gameplay/expedition_exit_sheet.gd")
const ReturnCard = preload("res://ui/gameplay/expedition_return_card.gd")
const Settings = preload("res://app_settings.gd")
const ReadyRoster = preload("res://ui/gameplay/ready_roster.gd")
const ExtractionCard = preload("res://ui/gameplay/extraction_vote_card.gd")
const Exploration = preload("res://exploration.gd")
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
var _exit_sheet: ExitSheet
var _in_arena := false
@onready var _inventory_mount: VBoxContainer = %InventoryMount
@onready var _bestiary_view: VBoxContainer = %BestiaryView
@onready var _travel_panel: ReadyRoster = %TravelPanel
@onready var _extraction_vote: ExtractionCard = %ExtractionVoteCard
const CrossingCard = preload("res://ui/gameplay/crossing_card.gd")
@onready var _connection_panel: CrossingCard = %ConnectionPanel
@onready var _deposit_menu: PanelContainer = %DepositMenu
@onready var _deposit_pick: ItemList = %DepositPick
var _deposit_items: Array = []
var _deposit_remaining := 0
@onready var _deposit_button: Button = %DepositButton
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
@onready var _return_card: ReturnCard = %ReturnCard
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
	_overlay.visibility_changed.connect(func():
		if _overlay.visible:
			_travel_panel.hide()
			_extraction_vote.hide())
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
	_exit_sheet = ExitSheet.new()
	_exit_sheet.name = "ExpeditionExitSheet"
	_exit_sheet.hide()
	_overlay.add_child(_exit_sheet)
	_exit_sheet.closed.connect(close_panels)
	_exit_sheet.requested.connect(func(command: String): requested.emit(command,{}))
	%ExitSheetButton.pressed.connect(func(): _open_exit_sheet(ExitSheet.View.CHOICES))
	%TitleButton.pressed.connect(func(): requested.emit("title",{}))
	_arena_button.pressed.connect(func(): requested.emit("arena_open",{}))
	_arena_setup_button.pressed.connect(func(): requested.emit("arena_setup",{}))
	_travel_panel.voted.connect(func(unready: bool): requested.emit("ready",{"unready":unready}))
	_extraction_vote.voted.connect(func(unready: bool): requested.emit("ready",{"unready":unready}))
	_connection_panel.cancelled.connect(func(): requested.emit("cancel_connection",{}))
	_return_card.confirmed.connect(func(): requested.emit("confirm_title",{}))
	_return_card.canceled.connect(close_panels)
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
		"deposit":_deposit_menu,"checkpoint":_checkpoint_menu,"exit":_exit_sheet})
	configure_arena_menu(false)
	close_panels()

func refresh_shortcuts() -> void:
	%MenuButton.text = _shortcut("Menu", "session_menu")
	%InventoryButton.text = _shortcut("Inventory", "pack_menu")
	%GuideButton.text = _shortcut("Field Guide", "field_guide")
	%GuideReference.refresh_bindings()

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
	_checkpoint_reroll.visible = not waiting and not offer.closed and not cards.is_empty()
	for child in _checkpoint_cards.get_children():
		_checkpoint_cards.remove_child(child)
		child.queue_free()
	%CheckpointFloor.text = "Checkpoint %d" % floor_number
	%CheckpointBudget.text = "%d Essence   ·   %d upgrades claimed" % [wallet, offer.acquired]
	if offer.closed:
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
	_checkpoint_skip.text = "Waiting for party…" if waiting else "Continue at the Gate" if offer.closed or cards.is_empty() else "Skip upgrade"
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
	scope.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scope.text = "%s · %s" % [data.scope,grade]
	var title := Style.label(card,19,WildsStyle.INK)
	title.name = "CardTitle"
	title.text = str(data.title)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 156
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_NONE
	var scrollbar := scroll.get_v_scroll_bar()
	scrollbar.visibility_changed.connect(func():
		scroll.focus_mode = Control.FOCUS_ALL if scrollbar.is_visible_in_tree() else Control.FOCUS_NONE)
	card.add_child(scroll)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = WIDTH - 58
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var summary := VBoxContainer.new()
	body.add_child(summary)
	var description := Style.label(summary,14,WildsStyle.INK)
	description.name = "CardDescription"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text = str(data.description)
	var preview: String = data.get("preview","")
	if not preview.is_empty():
		var forecast := Style.label(summary,13,accent)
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
			summary.visible = not expanded
			detail.visible = expanded
			scroll.scroll_vertical = 0)
	var choice := int(data.choice)
	var action: String = Settings.CHECKPOINT_INPUTS[choice] if choice >= 0 and choice < Settings.CHECKPOINT_INPUTS.size() else ""
	var key := Settings.hint(action)
	var caption := "Take upgrade" if key == "Unbound" else "%s · Take upgrade" % key
	var button := _button(card,caption,func(): requested.emit("checkpoint",{"revision":revision,"choice":str(choice)}))
	WildsStyle.action(button,false,WildsStyle.CARD_ACTION)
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
	var kind := str(state.get("kind", ""))
	var visible_travel: bool = not _overlay.visible and not state.get("hide_card", false) and not cinematic_active()
	_travel_panel.visible = visible_travel and kind in ["depart", "advance"]
	_extraction_vote.visible = visible_travel and kind == "extract"
	if _travel_panel.visible:
		_travel_panel.present(state)
	if kind == "extract":
		_extraction_vote.present(state)


## Receipt lines extend the current human-readable message over the existing RPC.
func accept_collection(message: String) -> String:
	if "{" in message:
		if "{pouch}" in message:
			var key := Settings.hint("pouch")
			message = message.replace("{pouch}","Open Inventory" if key=="Unbound" else "Use "+key)
		if "{pack_menu}" in message:
			var key := Settings.hint("pack_menu")
			message = message.replace("{pack_menu}","Inventory" if key=="Unbound" else "Inventory ("+key+")")
		message = message.replace("{interact}",Settings.hint("interact"))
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
	if panel_is_open("exit"): _exit_sheet.notice(_feedback.text)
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

func session_navigation_open() -> bool:
	return panel_is_open("session") or panel_is_open("exit") or is_instance_valid(_session_return) or _return_card.visible

func session_shortcut(event: InputEvent) -> bool:
	if not panel_is_open("session") and not is_instance_valid(_session_return): return false
	if event.is_action_pressed("pack_menu"):
		if panel_is_open("pack"): menu_input()
		else: _open_session_page("pack", %InventoryButton)
	elif event.is_action_pressed("field_guide"):
		if panel_is_open("guide"): menu_input()
		else: _open_session_page("guide", %GuideButton)
	else:
		return false
	return true

func toggle_panel(kind: String) -> void:
	if _panels.has(kind): toggle_external(_panels[kind])

func _open_session_page(kind: String, origin: Button) -> void:
	toggle_panel(kind)
	_session_return = origin
	if kind == "bestiary": requested.emit("refresh_bestiary",{})
	for button: Button in [%CloseInventory, %CloseGuide, %CloseBestiary]:
		button.text = "Back to Game Menu"

func menu_input() -> void:
	if _connection_panel.visible: return
	if panel_is_open("exit"):
		_exit_sheet.back()
		return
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
		if panel==_field_guide:%GuideReference.refresh_bindings()
		_interaction_cue.hide()
		overlay_opened.emit()
		_focus_panel.call_deferred(panel)

func _focus_panel(panel: PanelContainer) -> void:
	if not is_instance_valid(panel) or not panel.is_visible_in_tree():return
	var focused:=get_viewport().gui_get_focus_owner()
	if focused!=null and panel.is_ancestor_of(focused):return
	if panel == _checkpoint_menu and _checkpoint_cards.get_child_count() > 0:
		var details: Button = _checkpoint_cards.get_child(0).find_child("CardDetailsButton",true,false)
		if details:
			details.grab_focus()
			return
	if panel==_field_guide:
		%GuideReference.get_tab_bar().grab_focus()
		return
	if panel==_panels.get("loadout") and _features.has("loadout"):
		var gate: Control = _features.loadout
		if gate.focus_options.visible:
			gate.focus_buttons[0].grab_focus()
		else:
			gate.class_buttons[gate.displayed_class].grab_focus()
		return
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
	for kind in ["checkpoint","loadout","session","exit","graft","altar"]:
		if panel_is_open(kind):
			close_panels()
			return
	if panel_is_open("progression") and _features.progression.from_crafting: close_panels()

func choose_checkpoint(choice: String) -> void:
	if _checkpoint_offer_revision > 0:
		requested.emit("checkpoint",{"revision":_checkpoint_offer_revision,"choice":choice})

func checkpoint_revision() -> int:
	return _checkpoint_offer_revision

func _open_exit_sheet(view: int) -> void:
	ensure_panel("exit")
	_exit_sheet.show_view(view)


func show_abandon_confirmation() -> void:
	_open_exit_sheet(ExitSheet.View.ABANDON)

func show_title_confirmation(only_absent_explorers := false) -> void:
	if only_absent_explorers:
		_open_exit_sheet(ExitSheet.View.END)
		return
	_return_card.open()

func present_connection(waiting: bool, message: String, phase := "", context := {}) -> void:
	if waiting != _connection_panel.visible:
		_player_hud.visible = not waiting
		%MenuButton.visible = not waiting
	_connection_panel.present(waiting, message, phase, context)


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


func present_hud(state: Dictionary, chart_expanded: bool) -> void:
	if panel_is_open("summary") and not bool(state.get("wild",false)): close_panels()
	# At the Garden gate the workbench and the party vote can both be open.
	_player_hud.party_panel.loadout_left = _panels.loadout.get_global_rect().position.x if panel_is_open("loadout") else INF
	_player_hud.update_state(state.duplicate(true))
	var receipts_allowed := not is_overlay_open() and not cinematic_active() and not bool(state.get("fallen",false))
	var receipts_anchor: Vector2 = _player_hud.collection_anchor()
	if _extraction_vote.visible:
		var chart := Exploration.chart_bounds(_player_hud.size,chart_expanded)
		var skills: Rect2 = _player_hud.wilds_skills.get_rect() if _player_hud.wilds_skills.visible else Rect2()
		receipts_anchor = _extraction_vote.place_above(receipts_anchor,chart,skills)
	_collection.present(receipts_anchor, bool(state.get("wild",false)), receipts_allowed, Time.get_ticks_msec())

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
	if state.role == "Solo":
		%SessionHeading.text = "Expedition · Paused" if state.wild else "Garden · Paused"
	else:
		%SessionHeading.text = "Expedition · Live co-op" if state.wild else "Garden · Live co-op"
	_exit_sheet.present(state)
	_return_card.present_returning_root(bool(state.get("returning_root_unlocked", false)))
	var show_exit: bool = not _in_arena and (state.wild or state.get("can_resume_exit",false))
	%ExitSheetButton.visible = show_exit
	%TitleButton.visible = not show_exit or (state.wild and not state.get("can_resume_exit",false))
	_leave_button.visible = not show_exit and not _in_arena
	_host_button.text = "Share your Garden" if state.role == "Host" else "Host Co-op"
	_host_button.disabled = not state.can_host
	_join_button.disabled = not state.can_join
	_leave_button.disabled = not state.can_leave
	_save_button.disabled = not state.can_save
	_deposit_button.disabled = not state.can_bank or _deposit_remaining <= 0 or _deposit_pick.get_selected_items().is_empty()


func present_bestiary(entries: Array) -> void:
	_bestiary_view.present(entries)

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
	_in_arena = in_arena
	for button in [_save_button,_host_button,_join_button,_leave_button]:
		button.visible = not in_arena
