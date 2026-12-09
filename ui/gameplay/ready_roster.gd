extends PanelContainer
## Shows the host's travel confirmations while leaving the playfield interactive.
signal voted(unready: bool)

const Style = preload("res://root_ui.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const INK := Color("#f5e9d1")
const MUTED := Color("#d7c3a4")
const GOLD := Color("#e6c48c")
const READY := Color("#c8e4a6")
const WAITING := Color("#e1b99b")
const WIDTH := 360.0

var _context: Label
var _destination: Label
var _count: Label
var _rows: VBoxContainer
var _hint: Label
var _action: Button
var _members: Array = []
var _local_id := 0
var _confirmed := false
var _advance := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Style.root_style(true)
	frame.modulate_color = Color("#d7b38c")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_content_margin(side, 9 if side in [SIDE_TOP, SIDE_BOTTOM] else 12)
	add_theme_stylebox_override("panel", frame)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 5)
	add_child(content)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(header)
	_context = Style.label(header, 14, MUTED)
	_context.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count = Style.label(header, 14, GOLD)
	_count.name = "ReadyRosterCount"
	_destination = Style.label(content, 20, INK)
	_destination.name = "ReadyRosterDestination"
	_destination.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_rows = VBoxContainer.new()
	_rows.name = "ReadyRosterRows"
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", 3)
	content.add_child(_rows)
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(footer)
	_hint = Style.label(footer, 13, MUTED)
	_hint.name = "ReadyRosterHint"
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_action = Style.button(footer, "Ready at gate", func(): voted.emit(_confirmed), Control.FOCUS_NONE)
	_action.name = "ReadyRosterAction"
	_action.theme_type_variation = &"PrimaryButton"
	_action.custom_minimum_size.y = 32
	_action.size_flags_horizontal = Control.SIZE_SHRINK_END
	get_parent().resized.connect(_fit_panel)
	minimum_size_changed.connect(_fit_panel)
	_fit_panel()


func present(state: Dictionary) -> void:
	var members: Array = state.members
	var local_id := int(state.local_id)
	if members != _members or local_id != _local_id:
		_members = members.duplicate(true)
		_local_id = local_id
		_update_rows()
	var advance: bool = state.kind == "advance"
	if advance != _advance:
		_advance = advance
		_fit_panel()
	_context.text = "Continue the expedition" if _advance else "Leave the Garden"
	_destination.text = str(state.goal)
	_confirmed = bool(state.ready)
	var nearby := bool(state.can_ready)
	_action.text = "Withdraw readiness" if _confirmed else "Ready at gate"
	_action.disabled = not _confirmed and not nearby
	_hint.text = "Return to the gate to ready up." if not _confirmed and not nearby else ""


func _fit_panel() -> void:
	var surface: Control = get_parent()
	if surface.size.x <= 0:
		return
	var width := minf(WIDTH, surface.size.x - 24.0)
	size = Vector2(width, 0)
	# Keep the floor trail and its upgrade and extraction markers visible.
	var top := 110.0 if _advance else (42.0 if surface.size.y >= 500 else 14.0)
	position = Vector2(roundf((surface.size.x - size.x) * 0.5), minf(top, maxf(8.0, surface.size.y - size.y - 8.0)))


func _update_rows() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var count := 0
	for member: Dictionary in _members:
		var ready := bool(member.ready)
		count += int(ready)
		var palette: Dictionary = GateArt.PALETTES.get(member.class_id, GateArt.PALETTES.warden)
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := Style.flat_style(Color("#201915").lerp(palette.surface, 0.23), palette.line, 1, 4, 4)
		style.set_border_width(SIDE_LEFT, 3)
		style.shadow_size = 0
		row.add_theme_stylebox_override("panel", style)
		_rows.add_child(row)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 9)
		row.add_child(line)
		var caption := Style.label(line, 14, INK)
		var is_local := int(member.id) == _local_id
		caption.text = str(member.name)
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.tooltip_text = caption.text
		if is_local:
			Style.label(line, 12, MUTED).text = "You"
		var class_name_label := Style.label(line, 12, palette.metal.lightened(0.42))
		class_name_label.text = str(member.class_name)
		var result := Style.label(line, 12, READY if ready else WAITING)
		result.custom_minimum_size.x = 49
		result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		result.text = "Ready" if ready else "Waiting"
	_count.text = "%d / %d ready" % [count, _members.size()]
