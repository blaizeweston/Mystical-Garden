extends PanelContainer

signal requested(command: String)
signal closed

const Style = preload("res://root_ui.gd")
const WARM_TEXT := Color("#d8bd9a")
const LOSS_TEXT := Color("#e6a794")
const SAFE := {
	"Solo": ["Save & Quit", "Resume from Play", "This saves your expedition. Select Continue Expedition to pick up where you left off."],
	"Host": ["Save & Quit", "Resume the party’s expedition", "This suspends the expedition for the party. Host it again from Continue Expedition."],
	"Guest": ["Disconnect & rejoin later", "Continue with the same traveler", "Rejoin the host with this traveler while the expedition is still available. Your party can keep exploring."],
}

enum View { CHOICES, ABANDON, END }

var _view := View.CHOICES
var _role := "Solo"
var _can_resume := false
var _can_abandon := false
var _can_end := false
var _returning_root_unlocked := false
var _layout: VBoxContainer
var _heading: Label
var _choices: VBoxContainer
var _safe: Button
var _abandon: Button
var _end: Button
var _consequence: PanelContainer
var _consequence_title: Label
var _description: Label
var _keep: Label
var _back: Button
var _confirm: Button
var _notice: Label


func _ready() -> void:
	var frame := Style.root_style()
	frame.modulate_color = Color("#d1ad86")
	add_theme_stylebox_override("panel", frame)
	_layout = VBoxContainer.new()
	_layout.add_theme_constant_override("separation", 12)
	add_child(_layout)
	_heading = Style.label(_layout, 24, Style.INK)
	_heading.name = "ExitHeading"
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	_layout.add_child(_choices)
	_safe = Style.button(_choices, "", func(): requested.emit("save_quit"))
	_safe.name = "SuspendExpedition"
	_safe.add_theme_stylebox_override("normal", Style.flat_style(Color("#493522"), Color("#af865a")))
	_safe.add_theme_stylebox_override("hover", Style.flat_style(Color("#61462e"), Color("#dfb782")))
	_safe.add_theme_stylebox_override("pressed", Style.flat_style(Color("#3b2b1c"), Color("#dfb782")))
	_abandon = Style.button(_choices, "Abandon expedition", func(): show_view(View.ABANDON))
	_abandon.name = "ReviewAbandonExpedition"
	_end = Style.button(_choices, "End expedition & return to title", func(): show_view(View.END))
	_end.name = "ReviewEndExpedition"
	for choice in [_abandon, _end]:
		choice.add_theme_stylebox_override("normal", Style.flat_style(Color("#2c211d"), Color("#755040")))
		choice.add_theme_stylebox_override("hover", Style.flat_style(Color("#492d25"), Color("#c78669")))
		choice.add_theme_color_override("font_color", LOSS_TEXT)
	_consequence = PanelContainer.new()
	_consequence.add_theme_stylebox_override("panel", Style.flat_style(Color("#211b17"), Color("#614c37"), 1, 7, 10))
	_layout.add_child(_consequence)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 6)
	_consequence.add_child(details)
	_consequence_title = Style.label(details, 16, WARM_TEXT)
	_description = _body(details)
	_keep = _body(details)
	_keep.name = "ExitKeptProgress"
	_notice = _body(_layout)
	_notice.add_theme_color_override("font_color", LOSS_TEXT)
	_notice.hide()
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	_layout.add_child(actions)
	_back = Style.button(actions, "Keep exploring", back)
	_back.name = "ExitSheetBack"
	_confirm = Style.button(actions, "Abandon & return", _confirm_exit)
	_confirm.name = "ConfirmExpeditionExit"
	_confirm.add_theme_stylebox_override("normal", Style.flat_style(Color("#572f24"), Color("#bb775d")))
	_confirm.add_theme_stylebox_override("hover", Style.flat_style(Color("#703d30"), Color("#e4aa89")))
	_confirm.add_theme_stylebox_override("pressed", Style.flat_style(Color("#3e251d"), Color("#bb775d")))
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	show_view()


func _fit_window() -> void:
	var scale_factor := clampf(780.0 / maxf(1.0, get_window().size.x), 1.0, 1.6)
	_layout.custom_minimum_size.x = roundf(400.0 * scale_factor)
	_heading.add_theme_font_size_override("font_size", roundi(24.0 * scale_factor))
	_consequence_title.add_theme_font_size_override("font_size", roundi(16.0 * scale_factor))
	for label in [_description, _keep, _notice]:
		label.add_theme_font_size_override("font_size", roundi(15.0 * scale_factor))
	for button in [_safe, _abandon, _end, _back, _confirm]:
		button.add_theme_font_size_override("font_size", roundi(16.0 * scale_factor))


func _body(parent: Control) -> Label:
	var label := Style.label(parent, 14, Style.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func present(state: Dictionary) -> void:
	var role: String = state.role
	var can_resume := bool(state.get("can_resume_exit", false))
	var can_abandon := bool(state.wild)
	var can_end := bool(state.get("only_absent_explorers", false))
	var returning_root_unlocked := bool(state.get("returning_root_unlocked", false))
	if role == _role and can_resume == _can_resume and can_abandon == _can_abandon and can_end == _can_end \
			and returning_root_unlocked == _returning_root_unlocked: return
	_returning_root_unlocked = returning_root_unlocked
	_role = role
	_can_resume = can_resume
	_can_abandon = can_abandon
	_can_end = can_end
	if not _can_resume and not _can_abandon and not _can_end and is_visible_in_tree():
		closed.emit()
	if (_view == View.ABANDON and not _can_abandon) or (_view == View.END and not _can_end):
		_view = View.CHOICES
	_render()


func show_view(view := View.CHOICES) -> void:
	_view = view
	notice("")
	_render()
	if not is_visible_in_tree(): return
	if view == View.CHOICES and _safe.visible: _safe.grab_focus()
	else: _back.grab_focus()


func notice(message: String) -> void:
	_notice.text = message
	_notice.visible = not message.is_empty()


func back() -> void:
	if _view == View.CHOICES: closed.emit()
	else: show_view()


func _confirm_exit() -> void:
	if _view == View.ABANDON:
		requested.emit("confirm_abandon")
	elif _view == View.END:
		requested.emit("confirm_title")


func _render() -> void:
	var choosing := _view == View.CHOICES
	var safe_copy: Array = SAFE[_role]
	_choices.visible = choosing
	_safe.visible = _can_resume
	_safe.text = safe_copy[0]
	_abandon.visible = _can_abandon
	_end.visible = _can_end
	_confirm.visible = not choosing
	_back.text = "Keep exploring" if choosing else "Back"
	_consequence.visible = not choosing or _can_resume
	_keep.visible = _view == View.ABANDON
	match _view:
		View.CHOICES:
			_heading.text = "Leave expedition"
			_consequence_title.text = safe_copy[1]
			_description.text = safe_copy[2]
		View.ABANDON:
			_heading.text = "Abandon this expedition?"
			_consequence_title.text = "Return to the Garden"
			_description.text = "Forfeit  ·  This run’s cargo, including the safe pouch, earned Class XP, monster familiarity, and expedition rewards."
			_keep.text = "Keep  ·  Progress earned outside this expedition."
			if _returning_root_unlocked:
				_keep.text = "Keep  ·  Returning Root deliveries and progress earned outside this expedition."
			_confirm.text = "Abandon & return"
		View.END:
			_heading.text = "End the party’s expedition?"
			_consequence_title.text = "Return to title"
			_description.text = "Disconnected travelers can no longer rejoin this run. Their protected cargo will return to the Garden."
			_confirm.text = "End expedition"
