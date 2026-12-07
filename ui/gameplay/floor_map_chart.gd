extends PanelContainer
## A corner chart of the local traveler's remembered ground.

signal size_requested

const Root = preload("res://root_ui.gd")
const Settings = preload("res://app_settings.gd")
const ThiefView = preload("res://thief_escape_view.gd")
const INK := Color("#efe2c2")
const GOLD := Color("#f1c773")
const BLUE := Color("#62baff")
const GATE := Color("#8fdbc0")
const ALTAR := Color("#bdc9f0")
const TRAVELER := Color("#f3fae9")
const GROUND := Color("#a39673")
const OUTLINE := Color("#171a13")

var map: Node
var nearby := false
var hotkey_button: Button
var explored_button: Button
var nearby_button: Button
var plot: Control
var _viewport: Control
var _view_picker: HBoxContainer
var _legend: VBoxContainer
var _landmarks: HBoxContainer
var _altar_legend: Label
var _thief_legend: HBoxContainer
var _transform := Transform2D.IDENTITY


func _ready() -> void:
	name = "FloorChart"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Root.root_style(true)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		frame.set_content_margin(side,10)
	add_theme_stylebox_override("panel",frame)

	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",6)
	add_child(rows)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(header)
	var title := Label.new()
	title.text = "Floor Map"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",INK)
	title.add_theme_font_size_override("font_size",16)
	header.add_child(title)
	hotkey_button = _button(header,"M",func(): size_requested.emit())
	hotkey_button.custom_minimum_size.x = 34

	_view_picker = HBoxContainer.new()
	_view_picker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_view_picker)
	explored_button = _button(_view_picker,"Explored",func(): set_nearby(false))
	nearby_button = _button(_view_picker,"Nearby",func(): set_nearby(true))
	var views := ButtonGroup.new()
	for view in [explored_button,nearby_button]:
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.toggle_mode = true
		view.button_group = views
	explored_button.set_pressed_no_signal(true)

	_viewport = PanelContainer.new()
	_viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.clip_contents = true
	_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cradle := Root.flat_style(Color("#151911"),Color("#46422e"),1,3,0)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		cradle.set_content_margin(side,2)
	_viewport.add_theme_stylebox_override("panel",cradle)
	rows.add_child(_viewport)
	plot = Control.new()
	plot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plot.draw.connect(_draw_plot)
	plot.resized.connect(plot.queue_redraw)
	_viewport.add_child(plot)

	_legend = VBoxContainer.new()
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_theme_constant_override("separation",2)
	rows.add_child(_legend)
	_landmarks = _legend_row()
	_legend_label(_landmarks,"● You",TRAVELER)
	_legend_label(_landmarks,"□ Gate",GATE)
	_legend_label(_landmarks,"◆ Seeds",GOLD)
	_legend_label(_landmarks,"▲ Parts",BLUE)
	var extra := _legend_row()
	_altar_legend = _legend_label(extra,"⬡ Altar",ALTAR)
	_thief_legend = HBoxContainer.new()
	_thief_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thief_legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extra.add_child(_thief_legend)
	_legend_label(_thief_legend,"▾ Thief",ThiefView.TRAIL)
	_legend_label(_thief_legend,"○ Tunnel",ThiefView.TRAIL)
	_altar_legend.hide()
	_thief_legend.hide()
	extra.hide()
	_view_picker.hide()
	_legend.hide()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Root.button(parent,text,action,Control.FOCUS_NONE)
	button.add_theme_font_size_override("font_size",13)
	button.add_theme_color_override("font_color",INK)
	button.add_theme_stylebox_override("normal",_button_style(Color("#222619"),Color("#625638")))
	button.add_theme_stylebox_override("hover",_button_style(Color("#303622"),Color("#a58b56")))
	button.add_theme_stylebox_override("pressed",_button_style(Color("#3b3623"),Color("#bb9a59")))
	return button


func _button_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := Root.flat_style(fill,edge,1,4,2)
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side,7)
	return style


func _legend_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_child(row)
	return row


func _legend_label(row: HBoxContainer, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",12)
	row.add_child(label)
	return label


func present(bounds: Rect2, expanded: bool) -> void:
	_view_picker.visible = expanded
	_legend.visible = expanded
	var altar_seen: bool = map.has_shrine and map.seen(map.field.graft)
	var thief_seen: bool = not map.thief_routes.is_empty()
	_altar_legend.visible = altar_seen
	_thief_legend.visible = thief_seen
	_altar_legend.get_parent().visible = altar_seen or thief_seen
	var key := Settings.hint("floor_map")
	hotkey_button.text = key if key!="Unbound" else ("Close map" if expanded else "Open map")
	hotkey_button.tooltip_text = "Collapse map" if expanded else "Expand map"
	position = bounds.position
	size = bounds.size
	plot.queue_redraw()


func set_nearby(enabled: bool) -> void:
	nearby = enabled
	nearby_button.set_pressed_no_signal(enabled)
	explored_button.set_pressed_no_signal(not enabled)
	plot.queue_redraw()


static func view_transform(plot_size: Vector2, remembered: Rect2, player: Vector2,
		expanded: bool, is_nearby: bool) -> Transform2D:
	var center := player
	var extent := Vector2.ONE * (23.0 if expanded else 15.5)
	if expanded and not is_nearby and remembered.has_area():
		var area := remembered.expand(player).grow(1.5)
		center = area.get_center()
		extent = Vector2(maxf(extent.x,area.size.x),maxf(extent.y,area.size.y))
	var available := (plot_size - Vector2.ONE*16.0).max(Vector2.ONE)
	var zoom := minf(available.x/extent.x,available.y/extent.y)
	return Transform2D(0.0,Vector2.ONE*zoom,0.0,plot_size*.5-center*zoom)


func project_position(position: Vector3) -> Vector2:
	return _transform * Vector2(position.x,position.z)


func _draw_plot() -> void:
	if map == null or map.field == null:
		return
	var player := Vector2(map.player.x,map.player.z)
	_transform = view_transform(plot.size,map.walkable_bounds,player,map.expanded,nearby)
	var terrain: Rect2 = map.chart_extent
	plot.draw_texture_rect(map.chart_texture,_transform*terrain,false,GROUND)

	for marker in map.visible_markers():
		var at := project_position(marker.position)
		match marker.kind:
			&"gate":
				var edge := Rect2(at-Vector2.ONE*4.5,Vector2.ONE*9)
				plot.draw_rect(edge,OUTLINE)
				plot.draw_rect(edge,GATE,false,1.5)
			&"altar":
				var ring := PackedVector2Array()
				for index in 7: ring.append(at+Vector2.from_angle(index*TAU/6.0)*4.6)
				plot.draw_colored_polygon(ring,OUTLINE)
				plot.draw_polyline(ring,ALTAR,1.5,true)
			&"parts":
				_draw_marker(at,[Vector2(0,-5),Vector2(5,4),Vector2(-5,4)],BLUE)
			&"seeds":
				_draw_marker(at,[Vector2(0,-5),Vector2(5,0),Vector2(0,5),Vector2(-5,0)],GOLD)
	ThiefView.draw_routes(plot,project_position,map.thief_routes)
	var at := project_position(map.player)
	plot.draw_circle(at,5.5,OUTLINE,true,-1,true)
	plot.draw_circle(at,3.5,TRAVELER,true,-1,true)
	plot.draw_arc(at,6.5,0,TAU,24,GATE,1.1,true)


func _draw_marker(at: Vector2, offsets: Array[Vector2], color: Color) -> void:
	var path := PackedVector2Array()
	for offset in offsets: path.append(at+offset)
	plot.draw_colored_polygon(path,color)
	path.append(path[0])
	plot.draw_polyline(path,OUTLINE,1.5,true)
