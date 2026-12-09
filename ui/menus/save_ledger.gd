extends ConfirmationDialog

const RootUI = preload("res://root_ui.gd")
const INK := Color("#f2e5cc")
const MUTED := Color("#d4bea4")
const AMBER := Color("#e3b680")

enum Action { DELETE_GARDEN, DELETE_CHARACTER, REPLACE_GARDEN }

const ACTIONS := {
	Action.DELETE_GARDEN: {
		"heading": "Delete Garden?", "confirm": "Delete Garden", "keep": "Keep Garden",
		"impact_heading": "Garden progress",
		"impact": "Removes this Garden from Play. Your travelers keep their progression.",
		"backup": "A recovery copy of this Garden is kept."
	},
	Action.DELETE_CHARACTER: {
		"heading": "Delete Character?", "confirm": "Delete Character", "keep": "Keep Character",
		"impact_heading": "Character progression",
		"impact": "Removes this traveler’s class progression and plant familiarity from the roster.",
		"backup": "A recovery copy of this traveler’s profile is kept."
	},
	Action.REPLACE_GARDEN: {
		"heading": "Replace Garden?", "confirm": "Replace Garden", "keep": "Keep Garden",
		"impact_heading": "New Garden",
		"impact": "Starts a new Garden in this slot. Your travelers keep their progression.",
		"backup": "A recovery copy of the current Garden is kept."
	}
}

var _action: Action
var _name_input: LineEdit
var _scroll: ScrollContainer
var _columns: BoxContainer
var _target: Label
var _status: Label
var _failure: Label

func _init(action: Action, name_input: LineEdit = null) -> void:
	_action = action
	_name_input = name_input

func _ready() -> void:
	var copy: Dictionary = ACTIONS[_action]
	title = copy.heading
	ok_button_text = copy.confirm
	cancel_button_text = copy.keep
	borderless = true
	theme = RootUI.make_theme()
	theme.set_stylebox("panel", "AcceptDialog", RootUI.flat_style(Color("#241b14"), Color("#835f42"), 1, 9, 11))
	get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_label().hide()

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	_scroll.add_child(body)
	var title_row := HBoxContainer.new()
	body.add_child(title_row)
	var heading := _ledger_label(title_row, title, 25, INK)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	heading.add_theme_font_override("font", serif)
	var close := Button.new()
	title_row.add_child(close)
	close.text = "×"
	close.tooltip_text = "Close confirmation"
	close.custom_minimum_size = Vector2(36, 36)
	close.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#2c221a"), Color("#745839"), 1, 5, 3))
	close.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#493825"), Color("#ab8359"), 1, 5, 3))
	close.pressed.connect(func():
		hide()
		canceled.emit())

	var target_panel := PanelContainer.new()
	target_panel.add_theme_stylebox_override("panel", RootUI.flat_style(Color("#35281a"), Color("#705238"), 1, 6, 8))
	body.add_child(target_panel)
	var identity := VBoxContainer.new()
	target_panel.add_child(identity)
	_target = _ledger_label(identity, "", 23, INK)
	_target.name = "SaveLedgerTarget"
	_target.add_theme_font_override("font", serif)
	_status = _ledger_label(identity, "", 14, MUTED)
	_status.name = "SaveLedgerStatus"

	_failure = _ledger_label(body, "", 15, Color("#efb89d"))
	_failure.name = "SaveLedgerFailure"
	_failure.hide()

	_columns = BoxContainer.new()
	_columns.add_theme_constant_override("separation", 18)
	body.add_child(_columns)
	_add_column(copy.impact_heading, copy.impact)
	_add_column("Recovery copy", copy.backup)

	if _name_input != null:
		_ledger_label(body, "New Garden name", 14, AMBER)
		body.add_child(_name_input)
		register_text_enter(_name_input)

	body.add_child(HSeparator.new())

	var keep := get_cancel_button()
	var confirm := get_ok_button()
	var footer := confirm.get_parent() as HBoxContainer
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	for child in footer.get_children():
		if child != keep and child != confirm:
			child.hide()
	footer.move_child(keep, 0)
	footer.move_child(confirm, 1)
	footer.add_spacer(true)
	keep.custom_minimum_size.y = 42
	confirm.custom_minimum_size.y = 42
	keep.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#493825"), Color("#ab8359"), 1, 6, 7))
	keep.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#634b32"), Color("#ddae76"), 1, 6, 7))
	confirm.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#3c251d"), Color("#bd765f"), 1, 6, 7))
	confirm.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#593226"), Color("#d9967b"), 1, 6, 7))

func open(target_name: String, current_status: String) -> void:
	var copy: Dictionary = ACTIONS[_action]
	_target.text = target_name
	_status.text = current_status
	_status.add_theme_color_override("font_color", Color("#b9cc94") if _action == Action.DELETE_CHARACTER else MUTED)
	dialog_text = "%s\n%s\n%s\n%s" % [target_name, current_status, copy.impact, copy.backup]
	get_label().hide()
	_failure.hide()
	_columns.show()
	get_ok_button().disabled = false
	if _name_input != null:
		_name_input.clear()

	var bounds := RootUI.dialog_bounds(self, Vector2i(550, 410))
	_columns.vertical = bounds.x < 435
	var preferred_height := 323 if _name_input == null else 397
	if _columns.vertical:
		preferred_height += 58
	popup_centered(Vector2i(bounds.x, mini(preferred_height, bounds.y)))
	_scroll.scroll_vertical = 0
	if _name_input != null:
		_name_input.grab_focus()
	else:
		get_cancel_button().grab_focus()

func show_failure(message: String) -> void:
	dialog_text = message
	get_label().hide()
	_failure.text = message
	_failure.show()
	_columns.hide()
	get_ok_button().disabled = true
	get_cancel_button().grab_focus()
	_scroll.scroll_vertical = 0

func _add_column(heading: String, message: String) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.add_child(column)
	_ledger_label(column, heading, 14, AMBER)
	_ledger_label(column, message, 15, MUTED)

func _ledger_label(parent: Control, text_value: String, font_size: int, color: Color) -> Label:
	var label := RootUI.label(parent, font_size, color)
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("outline_size", 0)
	return label
