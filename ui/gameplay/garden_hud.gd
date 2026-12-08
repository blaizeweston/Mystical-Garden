extends PanelContainer
## The two Garden layouts share a lower-right Storage shortcut.

signal storage_requested

const Settings = preload("res://app_settings.gd")
const INK := Color("#f0dfca")
const LABEL_INK := Color("#e8c6b0")
const CORNER_GAP := Vector2(16, 14)
const SHORTCUT_HEIGHT := 24.0
const WATER_INK := Color("#b6efe6")
const WATER_FRAME := Color("#203c38")
const WATER_FLASH := Color("#395950")

var resources: VBoxContainer
var seeds: Label
var knowledge: Label
var storage: Button
var vessel: PanelContainer
var _vessel_frame: StyleBoxFlat
var _fill_pulse: Tween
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

	_add_vessel(column)

	storage = Button.new()
	storage.name = "GardenStorage"
	storage.focus_mode = Control.FOCUS_NONE
	storage.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	storage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	storage.custom_minimum_size.y = SHORTCUT_HEIGHT
	storage.add_theme_font_size_override("font_size", 13)
	storage.add_theme_color_override("font_color", INK)
	storage.add_theme_color_override("font_hover_color", Color("#ffe0be"))
	storage.add_theme_stylebox_override("normal", _shortcut_frame(Color("#241a14"), Color("#755640")))
	storage.add_theme_stylebox_override("hover", storage_hover)
	storage.add_theme_stylebox_override("pressed", storage_hover)
	storage.pressed.connect(storage_requested.emit)
	column.add_child(storage)
	hide()


func _ready() -> void:
	# The shared column assigns the same width to both rows. Reserve room for the
	# vessel caption even when hidden so binding changes or a fill cannot shift Storage.
	storage.custom_minimum_size.x = vessel.get_combined_minimum_size().x
	resized.connect(_place)
	get_parent().resized.connect(_place)


func present(layout: String, seed_count: int, available_knowledge: int, storage_hint: String = "",
		water_carried: bool = false, reduced_motion: bool = false) -> void:
	if _layout != layout:
		_layout = layout
		resources.visible = layout == Settings.DEFAULT_GARDEN_HUD
		add_theme_stylebox_override("panel", _ledger_frame if resources.visible else _quiet_frame)
	seeds.text = str(seed_count)
	knowledge.text = str(available_knowledge)
	var key := Settings.hint("pack_menu") if storage_hint.is_empty() else storage_hint
	storage.text = "Storage" if key == "Unbound" else "%s   Storage" % key
	_present_vessel(water_carried, reduced_motion)
	show()
	reset_size()
	_place()


func _add_vessel(column: VBoxContainer) -> void:
	vessel = PanelContainer.new()
	vessel.name = "GardenVessel"
	vessel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vessel.custom_minimum_size.y = SHORTCUT_HEIGHT
	_vessel_frame = _shortcut_frame(WATER_FRAME, Color("#82bfb1"))
	vessel.add_theme_stylebox_override("panel", _vessel_frame)
	column.add_child(vessel)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 5)
	vessel.add_child(row)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(14, 18)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var pottery := StyleBoxFlat.new()
	pottery.bg_color = Color("#559e91")
	pottery.border_color = Color("#d3c2a4")
	pottery.set_border_width_all(1)
	pottery.set_corner_radius_all(3)
	icon.draw.connect(func():
		icon.draw_style_box(pottery, Rect2(1, 5, 12, 12))
		icon.draw_rect(Rect2(4, 2, 6, 3), Color("#b49a77"))
		icon.draw_line(Vector2(4, 8), Vector2(10, 8), WATER_INK, 1.0))
	var caption := Label.new()
	caption.text = "Vessel full"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", WATER_INK)
	row.add_child(caption)
	vessel.hide()


func _shortcut_frame(surface: Color, rim: Color) -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = surface
	frame.border_color = rim
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(4)
	frame.content_margin_left = 6
	frame.content_margin_right = 6
	return frame


func _present_vessel(water_carried: bool, reduced_motion: bool) -> void:
	if vessel.visible == water_carried and (not reduced_motion or _fill_pulse == null):
		return
	if _fill_pulse != null:
		_fill_pulse.kill()
		_fill_pulse = null
	_vessel_frame.bg_color = WATER_FRAME
	if vessel.visible == water_carried:
		return
	vessel.visible = water_carried
	if water_carried and not reduced_motion:
		_vessel_frame.bg_color = WATER_FLASH
		_fill_pulse = create_tween()
		_fill_pulse.tween_property(_vessel_frame, "bg_color", WATER_FRAME, 0.55)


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
