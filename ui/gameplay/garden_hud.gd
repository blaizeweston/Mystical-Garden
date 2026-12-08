extends PanelContainer
## The two Garden layouts share a lower-right Storage shortcut.

signal storage_requested

const Settings = preload("res://app_settings.gd")
const INK := Color("#f0dfca")
const LABEL_INK := Color("#e8c6b0")
const CORNER_GAP := Vector2(16, 14)

var resources: VBoxContainer
var seeds: Label
var knowledge: Label
var storage: Button
var _ledger_frame: StyleBox
var _quiet_frame: StyleBox
var _layout := Settings.DEFAULT_GARDEN_HUD


func configure(ledger_frame: StyleBox, quiet_frame: StyleBox, storage_hover: StyleBox) -> void:
	_ledger_frame = ledger_frame
	_quiet_frame = quiet_frame
	add_theme_stylebox_override("panel", _ledger_frame)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "GardenHud"

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	add_child(column)

	resources = VBoxContainer.new()
	resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resources.custom_minimum_size.x = 126
	resources.add_theme_constant_override("separation", 3)
	column.add_child(resources)
	seeds = _resource("Seeds")
	knowledge = _resource("Knowledge")
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = Color("#74513b83")
	rule.custom_minimum_size.y = 1
	resources.add_child(rule)

	storage = Button.new()
	storage.name = "GardenStorage"
	storage.focus_mode = Control.FOCUS_NONE
	storage.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	storage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	storage.custom_minimum_size.y = 24
	storage.add_theme_font_size_override("font_size", 13)
	storage.add_theme_color_override("font_color", INK)
	storage.add_theme_color_override("font_hover_color", Color("#ffe0be"))
	storage.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	storage.add_theme_stylebox_override("hover", storage_hover)
	storage.add_theme_stylebox_override("pressed", storage_hover)
	storage.pressed.connect(storage_requested.emit)
	column.add_child(storage)
	hide()


func _ready() -> void:
	resized.connect(_place)
	get_parent().resized.connect(_place)


func present(layout: String, seed_count: int, available_knowledge: int, storage_hint: String = "") -> void:
	if _layout != layout:
		_layout = layout
		resources.visible = layout == Settings.DEFAULT_GARDEN_HUD
		add_theme_stylebox_override("panel", _ledger_frame if resources.visible else _quiet_frame)
	seeds.text = str(seed_count)
	knowledge.text = str(available_knowledge)
	var key := Settings.hint("pack_menu") if storage_hint.is_empty() else storage_hint
	storage.text = "Storage" if key == "Unbound" else "%s   Storage" % key
	show()
	reset_size()
	_place()


func _resource(title: String) -> Label:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	resources.add_child(row)
	var caption := Label.new()
	caption.text = title
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_theme_color_override("font_color", LABEL_INK)
	caption.add_theme_font_size_override("font_size", 13)
	row.add_child(caption)
	var count := Label.new()
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override("font_color", INK)
	count.add_theme_font_size_override("font_size", 13)
	row.add_child(count)
	return count


func _place() -> void:
	position = get_parent().size - size - CORNER_GAP
