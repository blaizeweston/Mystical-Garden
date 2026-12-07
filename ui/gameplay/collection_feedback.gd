extends VBoxContainer
## Each recently acquired item keeps a single, short-lived receipt.

const DURATION_MS := 2800
const FADE_MS := 240
const MAX_ROWS := 3
const MAX_QUANTITY := 9223372036854775807

var _entries: Dictionary = {}
var _styles: Array[StyleBoxFlat] = []


func _ready() -> void:
	name = "CollectionFeedback"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	_styles = [_style(Color("#211711"), Color("#8b5c3f")), _style(Color("#1a1811"), Color("#74613b"))]
	hide()


func accept(line: String, now: int) -> bool:
	if not line.begins_with("+") or not line.contains(" "):
		return false
	var split := line.split(" ", true, 1)
	var item := split[1]
	if item.is_empty() or not split[0].is_valid_int() or int(split[0]) <= 0:
		return false
	var amount := int(split[0])
	_expire(now)
	var entry: Dictionary = _entries.get(item, {})
	if entry.is_empty():
		if _entries.size() == MAX_ROWS:
			_remove(_entries.keys()[0])
		entry = _make_row(item)
	else:
		_entries.erase(item)
		move_child(entry.panel, -1)
	entry.count = mini(int(entry.count), MAX_QUANTITY - amount) + amount
	entry.amount.text = "+%d" % entry.count
	entry.expires = now + DURATION_MS
	_entries[item] = entry
	return true


func present(anchor: Vector2, wild: bool, allowed: bool, now: int) -> void:
	_expire(now)
	visible = allowed and not _entries.is_empty()
	if not visible:
		return
	var tint := Color("#c9d8a0") if wild else Color("#f2c297")
	var style := _styles[int(wild)]
	for entry: Dictionary in _entries.values():
		if entry.panel.get_theme_stylebox("panel") != style:
			entry.panel.add_theme_stylebox_override("panel", style)
			entry.amount.add_theme_color_override("font_color", tint)
		entry.panel.modulate.a = minf(1.0, float(entry.expires - now) / FADE_MS)
	reset_size()
	position = anchor - size


func _expire(now: int) -> void:
	for item: String in _entries.keys():
		if int(_entries[item].expires) <= now:
			_remove(item)


func _remove(item: String) -> void:
	var panel: PanelContainer = _entries[item].panel
	_entries.erase(item)
	remove_child(panel)
	panel.queue_free()


func _make_row(item: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var amount := _label(row, "", 13)
	var caption := _label(row, item, 13)
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.custom_minimum_size.x = minf(220.0, ceilf(caption.get_theme_font("font").get_string_size(item, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x))
	return {"panel": panel, "amount": amount, "count": 0, "expires": 0}


func _label(row: HBoxContainer, text: String, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", Color("#f3e9d2"))
	row.add_child(label)
	return label


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style
