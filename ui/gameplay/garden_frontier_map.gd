extends Control
## Draws the same offer polygons that receive pointer and touch selection.
signal frontier_selected(sector: int)

const PAD := 16.0
const GROUND := Color("#55553b")
const BORDER := Color("#9b9268")
const FRONTIER := Color("#5c4b31")
const GOLD := Color("#edc68c")

var selected_sector := -1
var _hovered := -1
var _outline := PackedVector2Array()
var _areas: Dictionary = {}
var _sectors: Array[int] = []
var _water: Array[PackedVector2Array] = []
var _paths: Array[PackedVector2Array] = []
var _heart := Vector2.ZERO
var _world_bounds := Rect2()
var _map_to_control := Transform2D.IDENTITY


func _ready() -> void:
	name = "GardenFrontierMap"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 225
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	accessibility_name = "Garden frontier map"
	accessibility_description = "Use the arrow keys to select a frontier. Confirm below the map."
	resized.connect(_fit)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_exited.connect(_update_hover.bind(-1))


func present(outline: PackedVector2Array, plans: Dictionary, water: Array[PackedVector2Array],
		paths: Array[PackedVector2Array], heart: Vector2) -> void:
	_outline = outline
	_water = water
	_paths = paths
	_heart = heart
	selected_sector = -1
	_update_hover(-1)
	_sectors.clear()
	_areas.clear()
	_world_bounds = Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		_world_bounds = _world_bounds.expand(point)
	for sector: int in plans:
		var area: PackedVector2Array = plans[sector].new_area
		_areas[sector] = area
		_sectors.append(sector)
		for point in area:
			_world_bounds = _world_bounds.expand(point)
	_sectors.sort()
	focus_mode = Control.FOCUS_NONE if _sectors.is_empty() else Control.FOCUS_ALL
	_fit()


func _fit() -> void:
	if _outline.is_empty(): return
	var room := (size - Vector2.ONE * (PAD * 2)).max(Vector2.ONE)
	var zoom := minf(room.x / maxf(1.0, _world_bounds.size.x), room.y / maxf(1.0, _world_bounds.size.y))
	_map_to_control = Transform2D(Vector2(zoom, 0), Vector2(0, zoom), size * 0.5 - _world_bounds.get_center() * zoom)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _sectors.is_empty(): return
	if event is InputEventMouseMotion:
		_update_hover(_sector_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_select_pointer(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_select_pointer(event.position)
	elif event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_up", true):
		_step(-1)
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_down", true):
		_step(1)


func _select_pointer(position_in_map: Vector2) -> void:
	var sector := _sector_at(position_in_map)
	if sector < 0: return
	grab_focus()
	_choose(sector)
	accept_event()


func _sector_at(position_in_map: Vector2) -> int:
	var point := _map_to_control.affine_inverse() * position_in_map
	if selected_sector >= 0 and Geometry2D.is_point_in_polygon(point, _areas[selected_sector]):
		return selected_sector
	# The last drawn offer gets a hit where two unselected offers overlap.
	for index in range(_sectors.size() - 1, -1, -1):
		var sector := _sectors[index]
		if Geometry2D.is_point_in_polygon(point, _areas[sector]): return sector
	return -1


func _update_hover(sector: int) -> void:
	_hovered = sector
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if sector >= 0 else Control.CURSOR_ARROW
	queue_redraw()


func _step(direction: int) -> void:
	var current := _sectors.find(selected_sector)
	if current < 0 and direction < 0: current = 0
	_choose(_sectors[posmod(current + direction, _sectors.size())])
	accept_event()


func _choose(sector: int) -> void:
	if selected_sector == sector: return
	selected_sector = sector
	queue_redraw()
	frontier_selected.emit(sector)


func _draw() -> void:
	var frame := Rect2(Vector2.ONE, size - Vector2(2, 2))
	draw_rect(frame, Color("#1e261a"))
	if not _outline.is_empty():
		_draw_area(_outline, GROUND, BORDER, 1.4)
		for path in _paths:
			if path.size() >= 2:
				draw_polyline(_map_to_control * path, Color("#aa946253"), 3.0, true)
		for shore in _water:
			_draw_area(shore, Color("#345852"), Color("#90a890"), 1.0)
		var center := _map_to_control * _heart
		draw_circle(center, 10, Color("#d28b5c54"), true, -1.0, true)
		draw_circle(center, 4, GOLD, true, -1.0, true)
		for sector in _sectors:
			if sector != selected_sector:
				_draw_area(_areas[sector], Color("#685736") if sector == _hovered else FRONTIER,
					GOLD if sector == _hovered else Color("#ad996d"), 1.5)
		if selected_sector >= 0:
			_draw_area(_areas[selected_sector], Color("#b38b54"), GOLD, 2.3)
	draw_rect(frame, GOLD if has_focus() else Color("#6a6745"), false, 1.5)


func _draw_area(area: PackedVector2Array, fill: Color, line: Color, width: float) -> void:
	if area.size() < 3: return
	var points := _map_to_control * area
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, line, width, true)
