extends VBoxContainer
## The presentation sees only the local traveler's discovered catalog entries.
const Style = preload("res://root_ui.gd")

var _records: Array = []
var _selection := ""
var _choices := ButtonGroup.new()
@onready var _rows: VBoxContainer = %BestiaryEntries
@onready var _model = %BestiaryModel
@onready var _name: Label = %BestiaryName
@onready var _left: Button = %BestiaryLeft
@onready var _right: Button = %BestiaryRight


func _ready() -> void:
	_left.pressed.connect(_model.turn.bind(-1))
	_right.pressed.connect(_model.turn.bind(1))
	%BestiaryDisplay.add_theme_stylebox_override("panel",Style.flat_style(Color("#211913"),Color("#634d3a"),1,6,0))
	visibility_changed.connect(_visibility)
	get_window().size_changed.connect(_fit_type)
	_fit_type()


func _fit_type() -> void:
	var factor := clampf(760.0 / maxf(1.0, get_window().size.x), 1.0, 1.34)
	_rows.get_parent().custom_minimum_size.x = roundf(217.0 * factor)
	%BestiaryDisplay.custom_minimum_size.x = roundf(405.0 + 75.0 * (factor - 1.0))
	$Title.add_theme_font_size_override("font_size",roundi(26.0 * factor))
	%BestiaryEmpty.add_theme_font_size_override("font_size",roundi(15.0 * factor))
	_name.add_theme_font_size_override("font_size",roundi(19.0 * factor))
	%BestiaryRotateHint.add_theme_font_size_override("font_size",roundi(13.0 * factor))
	for button in [_left,_right,%CloseBestiary]:
		button.add_theme_font_size_override("font_size",roundi(15.0 * factor))
	for button in _rows.get_children():
		button.add_theme_font_size_override("font_size",roundi(16.0 * factor))


func present(entries: Array) -> void:
	if entries == _records: return
	var focus := get_viewport().gui_get_focus_owner()
	var restore_focus := is_instance_valid(focus) and _rows.is_ancestor_of(focus)
	_records = entries.duplicate(true)
	%BestiaryEmpty.visible = entries.is_empty()
	%BestiaryContent.visible = not entries.is_empty()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if _records.is_empty():
		_selection = ""
		_model.show_enemy(-1)
		return
	if not _records.any(func(entry): return entry.id == _selection): _selection = _records[0].id
	for entry: Dictionary in _records:
		var button := Style.button(_rows, str(entry.name), _select.bind(entry))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = str(entry.name)
		button.toggle_mode = true
		button.button_group = _choices
		button.set_pressed_no_signal(entry.id == _selection)
		button.add_theme_stylebox_override("normal",Style.flat_style(Color("#211914"),Color("#504034"),1,5,7))
		button.add_theme_stylebox_override("hover",Style.flat_style(Color("#3f2f24"),Color("#947454"),1,5,7))
		button.add_theme_stylebox_override("pressed",Style.flat_style(Color("#483527"),Color("#c7a578"),1,5,7))
		if restore_focus and button.button_pressed: button.grab_focus()
	_fit_type()
	_visibility()


func _visibility() -> void:
	if not is_visible_in_tree() or _records.is_empty(): return
	for entry: Dictionary in _records:
		if entry.id == _selection:
			_select(entry)
			return


func _select(entry: Dictionary) -> void:
	_selection = entry.id
	_name.text = entry.name
	_name.tooltip_text = entry.name
	var has_model: bool = _model.show_enemy(int(entry.kind))
	_left.disabled = not has_model
	_right.disabled = not has_model
