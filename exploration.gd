extends Node

const CornerChart = preload("res://ui/gameplay/floor_map_chart.gd")
const Field=preload("res://battlefield.gd")
const MINIMUM := Vector2(Field.REGION.position)
const GRID := Field.REGION.size*2
const CELL := 0.5
const SIGHT := 6.8
const COMPACT_CHART := Vector2(176, 150)
const EXPANDED_CHART := Vector2(340, 350)
const CHART_MARGIN := Vector2(14, 14)
var explored := Image.create(GRID.x, GRID.y, false, Image.FORMAT_R8)
var texture: ImageTexture
var fog: ColorRect
var chart: CornerChart
var field: RefCounted
var floor_key := ""
var chart_extent := Rect2(MINIMUM, Vector2(GRID)*CELL)
var walkable_bounds := Rect2()
var chart_texture: ImageTexture
var _remembered_surface := Image.create(GRID.x, GRID.y, false, Image.FORMAT_RGBA8)
var _charted_ground: RefCounted
var _seen_cells: Array[Vector2i] = []
var player := Vector3.ZERO
var item_drops: Array=[]
var thief_routes: Array=[]
var thief_tunnels: Dictionary={}
const ThiefView = preload("res://thief_escape_view.gd")
var has_cache := false
var has_shrine := false
var expanded := false
var last_reveal := Vector2.INF

func _ready() -> void:
	if not InputMap.has_action("floor_map"):
		InputMap.add_action("floor_map");InputMap.action_add_event("floor_map",preload("res://app_settings.gd").event_for({"kind":"key","code":KEY_M}))
	explored.fill(Color.BLACK)
	texture = ImageTexture.create_from_image(explored)
	_remembered_surface.fill(Color(1,1,1,0))
	chart_texture = ImageTexture.create_from_image(_remembered_surface)
	var fog_layer := CanvasLayer.new()
	fog_layer.layer = -1
	add_child(fog_layer)
	fog = ColorRect.new()
	fog_layer.add_child(fog)
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D memory_map : filter_linear, repeat_disable;
uniform vec2 memory_minimum;
uniform vec2 memory_extent;
uniform vec2 world_origin;
uniform vec2 world_right;
uniform vec2 world_down;
uniform vec2 observer;
void fragment() {
	vec2 p = world_origin + SCREEN_UV.x * world_right + SCREEN_UV.y * world_down;
	vec2 uv = (p - memory_minimum) / memory_extent;
	float known = texture(memory_map, uv).r;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) { known = 0.0; }
	float near_player = 1.0 - smoothstep(5.7, 6.8, distance(p, observer));
	float opacity = mix(0.995, 0.62, known) * (1.0 - near_player);
	COLOR = vec4(vec3(0.025, 0.022, 0.015), opacity);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("memory_map", texture)
	material.set_shader_parameter("memory_minimum", MINIMUM)
	material.set_shader_parameter("memory_extent", Vector2(GRID)*CELL)
	fog.material = material
	var map_layer := CanvasLayer.new()
	map_layer.layer = 2
	add_child(map_layer)
	chart = CornerChart.new()
	chart.map = self
	map_layer.add_child(chart)
	chart.size_requested.connect(_toggle_chart)
	chart.hide()
	fog.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton: _unhandled_key_input(event)

func _unhandled_key_input(event: InputEvent) -> void:
	if chart.visible and event.is_action_pressed("floor_map") and not event.is_echo():
		_toggle_chart()
		get_viewport().set_input_as_handled()

func _toggle_chart() -> void:
	expanded = not expanded
	chart.present(chart_bounds(get_viewport().get_visible_rect().size,expanded),expanded)

func seen(position: Vector3) -> bool:
	var cell := Vector2i(((Vector2(position.x, position.z) - MINIMUM) / CELL).floor())
	return Rect2i(Vector2i.ZERO, GRID).has_point(cell) and explored.get_pixelv(cell).r > 0.5

func update_floor(new_field: RefCounted, key: String, position: Vector3, camera: Camera3D,
		wild: bool, cache_pending: bool, menus_open: bool, shrine_available: bool = false, drops: Array=[]) -> void:
	item_drops=drops
	fog.visible = wild
	chart.visible = wild and not menus_open
	if not wild:
		floor_key = ""
		ThiefView.update_tunnels(self,thief_tunnels,[],camera)
		return
	field = new_field
	player = position
	has_cache = cache_pending and field.has_seed_cache()
	has_shrine = shrine_available
	var reset := key != floor_key
	if reset:
		floor_key = key
		explored.fill(Color.BLACK)
		_seen_cells.clear()
		_charted_ground = null
		last_reveal = Vector2.INF
	var center := Vector2(player.x, player.z)
	_remember_ground(center, reset)
	var viewport_size := get_viewport().get_visible_rect().size
	var a := ground_point(camera, Vector2.ZERO)
	var b := ground_point(camera, Vector2(viewport_size.x, 0))
	var c := ground_point(camera, Vector2(0, viewport_size.y))
	var material := fog.material as ShaderMaterial
	material.set_shader_parameter("world_origin", a)
	material.set_shader_parameter("world_right", b - a)
	material.set_shader_parameter("world_down", c - a)
	material.set_shader_parameter("observer", center)
	chart.present(chart_bounds(viewport_size, expanded),expanded)
	ThiefView.update_tunnels(self,thief_tunnels,thief_routes,camera)

func _remember_ground(center: Vector2, reset: bool) -> void:
	var first := _seen_cells.size()
	if last_reveal.distance_to(center)>0.2:
		var start := Vector2i(((center-Vector2.ONE*SIGHT-MINIMUM)/CELL).floor())
		var end := Vector2i(((center+Vector2.ONE*SIGHT-MINIMUM)/CELL).ceil())
		for x in range(maxi(0,start.x),mini(GRID.x,end.x+1)):
			for y in range(maxi(0,start.y),mini(GRID.y,end.y+1)):
				var point := MINIMUM+(Vector2(x,y)+Vector2.ONE*.5)*CELL
				if point.distance_squared_to(center)<=SIGHT*SIGHT and explored.get_pixel(x,y).r<.5:
					explored.set_pixel(x,y,Color.WHITE)
					_seen_cells.append(Vector2i(x,y))
		last_reveal = center
	if reset or first<_seen_cells.size():
		texture.update(explored)

	# Phase-driven changes replace the floor surface even if the viewer stays still.
	if field.ground!=_charted_ground:
		_charted_ground = field.ground
		_remembered_surface.fill(Color(1,1,1,0))
		walkable_bounds = Rect2()
		first = 0
	elif first==_seen_cells.size():
		return
	for index in range(first,_seen_cells.size()):
		var cell := _seen_cells[index]
		var edge := MINIMUM+Vector2(cell)*CELL
		var point := edge+Vector2.ONE*CELL*.5
		if field.occupied(Vector3(point.x,0,point.y)):
			continue
		_remembered_surface.set_pixelv(cell,Color.WHITE)
		var area := Rect2(edge,Vector2.ONE*CELL)
		walkable_bounds = walkable_bounds.merge(area) if walkable_bounds.has_area() else area
	chart_texture.update(_remembered_surface)

func ground_point(camera: Camera3D, screen: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var point := origin + direction * (-origin.y / direction.y)
	point -= Vector3(80, 0, 0)
	return Vector2(point.x, point.z)

static func chart_bounds(viewport_size: Vector2, large: bool) -> Rect2:
	var dimensions := EXPANDED_CHART if large else COMPACT_CHART
	var top := 180.0 if large else 68.0
	return Rect2(Vector2(viewport_size.x-dimensions.x-CHART_MARGIN.x,top),dimensions)

func visible_markers() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if field==null: return result
	if seen(field.advance): result.append({"kind":&"gate","position":field.advance})
	if has_shrine and seen(field.graft): result.append({"kind":&"altar","position":field.graft})
	if has_cache and seen(field.cache): result.append({"kind":&"seeds","position":field.cache})
	for item in item_drops:
		var coordinates: Array = item.position
		var position := Vector3(coordinates[0],coordinates[1],coordinates[2])
		if seen(position):
			var parts := drop_color(str(item.item))==CornerChart.BLUE
			result.append({"kind":&"parts" if parts else &"seeds","position":position})
	return result

static func drop_color(item_id: String) -> Color:
	return Color("#62baff") if preload("res://item_catalog.gd").get_item(item_id).get("category","")=="monster_part" else Color("#f1c773")
