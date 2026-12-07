extends Node
## Owns spectator selection and controls; receives no gameplay actor records.

signal refresh_requested(local_id: int)

const Root = preload("res://root_ui.gd")
const Classes = preload("res://class_catalog.gd")
const STRIP_WIDTH := 496.0
const EDGE_GAP := 14.0
const INK := Color("#f6ebd6")
const MUTED := Color("#d0ba9f")

var _ui: Node
var _facts: Dictionary = {}
var _palettes: Dictionary
var _target_id := 0
var _local_id := 0
var _was_fallen := false
var panel: PanelContainer
var caption: Label
var class_caption: Label
var health_caption: Label
var revival_caption: Label
var next_button: Button
var _health: ProgressBar
var _vitals: HBoxContainer
var _divider: ColorRect


func configure(ui: Node) -> void:
	_ui = ui


func present(facts: Dictionary) -> void:
	_facts = facts.duplicate(true)


func target_peer() -> int:
	return _target_id


func hide_panel() -> void:
	panel.hide()


func _ready() -> void:
	_palettes = load("res://ui/gameplay/wilds_gate_art.gd").PALETTES
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	var frame := Root.root_style(true)
	frame.content_margin_left = 16
	frame.content_margin_right = 16
	frame.content_margin_top = 10
	frame.content_margin_bottom = 11
	panel.add_theme_stylebox_override("panel", frame)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var identity := VBoxContainer.new()
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 0)
	row.add_child(identity)
	_label(identity, "FALLEN", 11, Color("#eac781"))
	caption = _label(identity, "", 20, INK)
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	class_caption = _label(identity, "", 13, MUTED)
	next_button = Button.new()
	next_button.text = "Next ally ›"
	next_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_button.custom_minimum_size = Vector2(90, 32)
	next_button.add_theme_font_size_override("font_size", 14)
	next_button.add_theme_color_override("font_color", INK)
	next_button.add_theme_stylebox_override("normal", Root.flat_style(Color("#302219"), Color("#795d43"), 1, 5, 8))
	next_button.add_theme_stylebox_override("hover", Root.flat_style(Color("#443023"), Color("#eac781"), 1, 5, 8))
	next_button.add_theme_stylebox_override("pressed", Root.flat_style(Color("#3b2b20"), Color("#eac781"), 1, 5, 8))
	row.add_child(next_button)
	next_button.pressed.connect(cycle)

	_vitals = HBoxContainer.new()
	_vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals.add_theme_constant_override("separation", 10)
	column.add_child(_vitals)
	_health = ProgressBar.new()
	_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health.show_percentage = false
	_health.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_health.custom_minimum_size.y = 6
	_health.add_theme_stylebox_override("background", Root.flat_style(Color("#372b24"), Color.TRANSPARENT, 0, 3, 0))
	_health.add_theme_stylebox_override("fill", Root.flat_style(Color("#ae4d4d"), Color.TRANSPARENT, 0, 3, 0))
	_vitals.add_child(_health)
	health_caption = _label(_vitals, "", 13, INK)
	_divider = ColorRect.new()
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_divider.color = Color("#795d4380")
	_divider.custom_minimum_size.y = 1
	column.add_child(_divider)
	revival_caption = _label(column, "", 13, MUTED)
	revival_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.resized.connect(_place)
	get_viewport().size_changed.connect(_fit)
	_fit()
	panel.hide()


func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _fit() -> void:
	var width := minf(STRIP_WIDTH, get_viewport().get_visible_rect().size.x - 2.0 * EDGE_GAP)
	panel.size = Vector2(width, 0)
	_place()


func _place() -> void:
	var bounds := get_viewport().get_visible_rect()
	panel.position = Vector2(roundf(bounds.get_center().x - panel.size.x * .5), bounds.end.y - panel.size.y - EDGE_GAP)


func cycle() -> void:
	refresh_requested.emit(_local_id)
	var ids: Array[int] = []
	for person in _facts.get("living", []):
		ids.append(int(person.id))
	_target_id = 0 if ids.is_empty() else ids[(ids.find(_target_id) + 1) % ids.size()]


func focus_id(local_id: int, allow_strip: bool = true) -> int:
	_local_id = local_id
	refresh_requested.emit(local_id)
	var fallen := bool(_facts.get("fallen", false))
	panel.visible = fallen and allow_strip and not _ui.is_overlay_open()
	# A committed report can arrive before the snapshot moves its recipient to the Garden.
	if fallen and not _was_fallen and not _ui.panel_is_open("expedition_results"):
		_ui.close_panels()
	_was_fallen = fallen
	if not fallen:
		_target_id = 0
		return local_id
	var living: Array = _facts.get("living", [])
	var target: Dictionary = {}
	for person in living:
		if int(person.id) == _target_id:
			target = person
			break
	if target.is_empty() and not living.is_empty():
		target = living[0]
	_target_id = int(target.get("id", 0))
	_show_target(target, living.size() > 1)
	return _target_id if _target_id != 0 else local_id


func _show_target(target: Dictionary, can_cycle: bool) -> void:
	var watching := not target.is_empty()
	next_button.visible = can_cycle
	class_caption.visible = watching
	_vitals.visible = watching
	_divider.visible = watching
	revival_caption.visible = watching
	if watching:
		var name_text := str(target.name).replace("\n", " ").replace("\r", " ").replace("\t", " ")
		var definition: Dictionary = Classes.DEFINITIONS[clampi(int(target.get("frame", 0)), 0, Classes.DEFINITIONS.size() - 1)]
		caption.text = "Watching " + name_text
		if class_caption.text != definition.name:
			class_caption.text = definition.name
			class_caption.add_theme_color_override("font_color", Color("#ffe5bc") if definition.id == "oracle" else _palettes[definition.id].ink)
		health_caption.text = "%d / %d HP" % [int(target.hp), int(target.max_hp)]
		_health.max_value = maxf(1, float(target.max_hp))
		_health.value = float(target.hp)
		if _facts.get("revive_eligible", true):
			var help := "A nearby ally can revive you." if _facts.has("revive_eligible") else "A nearby ally can attempt a revival."
			revival_caption.text = "%s\nRevival costs %d max HP until return to the Garden." % [help, int(_facts.revive_cost)]
		else:
			revival_caption.text = "Your max HP is too low for another revival."
	else:
		caption.text = "No living allies"
	_fit()
