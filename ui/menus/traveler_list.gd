extends BoxContainer

const Style = preload("res://root_ui.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Portrait = preload("res://title_traveler_preview.gd")

signal selected(slot: int)

var rows: Array[Button] = []
var portrait: Portrait
var _list: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	name = "TravelerList"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 16)
	_scroll = ScrollContainer.new()
	_scroll.name = "TravelerRows"
	_scroll.custom_minimum_size = Vector2(235, 132)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 6)
	_scroll.add_child(margin)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	margin.add_child(_list)
	portrait = Portrait.new()
	portrait.roster_mode = true
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(portrait)
	resized.connect(func(): vertical = size.x < 530)


func present(summaries: Array[Dictionary], active_slot: int, statuses: Array[String]) -> void:
	if rows.size() != summaries.size():
		for row in rows:
			row.free()
		rows.clear()
		for slot in summaries.size():
			var row := Button.new()
			row.toggle_mode = true
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.custom_minimum_size.y = 56
			row.pressed.connect(func(): selected.emit(slot))
			_list.add_child(row)
			rows.append(row)
	for slot in rows.size():
		var data: Dictionary = summaries[slot]
		var row: Button = rows[slot]
		var occupied: bool = data.exists or data.active or data.error != OK
		var title := str(data.name) if occupied and data.error == OK else "Unavailable character" if occupied else "Empty"
		var caption: String = statuses[slot]
		if bool(data.get("inventory_held", false)):
			caption = "%s\nInventory held by Garden" % caption
		row.text = title if caption.is_empty() else "%s\n%s" % [title, caption]
		row.tooltip_text = row.text
		if bool(data.get("inventory_held", false)):
			var endpoint := str(data.get("inventory_endpoint", ""))
			row.tooltip_text += "\nReconnect to " + endpoint if not endpoint.is_empty() else "\nOpen the original local Garden to recover personal inventory."
		row.set_pressed_no_signal(slot == active_slot)
		var class_key := str(data.class_name).to_lower() if data.exists and data.error == OK else ""
		if row.get_meta(&"class_palette", "-") != class_key:
			_style_row(row, class_key)
	portrait.present(summaries, active_slot, statuses[active_slot])


func focus_selected(slot: int) -> void:
	rows[slot].grab_focus()
	_scroll.ensure_control_visible(rows[slot])


func _style_row(row: Button, class_key: String) -> void:
	row.set_meta(&"class_palette", class_key)
	var palette: Dictionary = GateArt.PALETTES.get(class_key, GateArt.PALETTES.warden)
	var line: Color = palette.line if not class_key.is_empty() else Color("#6b5338")
	var selected_fill := Color("#252019").lerp(palette.selected, 0.38)
	var regular_fill := Color("#2d2319")
	var normal := Style.flat_style(regular_fill, line.darkened(.21), 1, 6, 8)
	normal.set_border_width(SIDE_LEFT, 3)
	var focus := Style.flat_style(Color.TRANSPARENT, Color("#e7c185"), 2, 6, 0)
	focus.draw_center = false
	var selected_style := Style.flat_style(selected_fill, line.lightened(.22), 1, 6, 8)
	selected_style.set_border_width(SIDE_LEFT, 3)
	row.add_theme_stylebox_override("normal", normal)
	row.add_theme_stylebox_override("hover", Style.flat_style(regular_fill.lightened(.13), line.lightened(.22), 1, 6, 8))
	row.add_theme_stylebox_override("focus", focus)
	row.add_theme_stylebox_override("pressed", selected_style)
	row.add_theme_stylebox_override("hover_pressed", selected_style)
