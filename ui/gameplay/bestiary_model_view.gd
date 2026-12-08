extends Control
## An isolated, still enemy body centered about a fixed world-space turntable.
const Models = preload("res://enemy_display_models.gd")
const Style = preload("res://root_ui.gd")
const REST_YAW := -.40
const KEY_STEP := PI / 12.0
const DRAG_RADIANS_PER_PIXEL := .014
const ELEVATION := .18

var _view: SubViewport
var _surface: TextureRect
var _camera: Camera3D
var _pivot: Node3D
var _model: Node3D
var _half_extents := Vector3.ZERO
var _kind := -1
var _yaw := REST_YAW
var _framed := false
var _mouse_dragging := false
var _touch_index := -1


func _ready() -> void:
	set_process_input(false)
	var pool := GradientTexture2D.new()
	pool.gradient = Gradient.new()
	pool.gradient.set_color(0, Color("#504034"))
	pool.gradient.set_color(1, Color("#1b1615"))
	pool.gradient.add_point(.50, Color("#302421"))
	pool.fill = GradientTexture2D.FILL_RADIAL
	pool.fill_from = Vector2(.5,.43)
	pool.fill_to = Vector2(.03,.97)
	var backdrop := TextureRect.new()
	backdrop.texture = pool
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outline := Panel.new()
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.add_theme_stylebox_override("panel",Style.flat_style(Color.TRANSPARENT,Color("#d0a068"),2,4,0))
	add_child(outline)
	outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outline.hide()
	focus_entered.connect(outline.show)
	focus_exited.connect(outline.hide)
	visibility_changed.connect(_update_rendering)
	resized.connect(_fit_camera)


func show_enemy(kind: int) -> bool:
	if kind == _kind: return is_instance_valid(_model)
	_kind = kind
	_yaw = REST_YAW
	_framed = false
	if _surface != null: _surface.hide()
	_stop_drag()
	if is_instance_valid(_model): _model.free()
	_model = Models.base_model(kind) if kind >= 0 else null
	if _model == null:
		_update_rendering()
		return false
	if _view == null: _build_viewport()
	_pivot.rotation.y = 0.0
	_pivot.add_child(_model)
	_frame_model(_model)
	return true


func _frame_model(model: Node3D) -> void:
	# A rig's initial animation pose reaches the renderer on the first draw.
	# Keep that sample off-screen so it cannot appear at the imported origin.
	if DisplayServer.get_name() != "headless" and not model.find_children("*","Skeleton3D",true,false).is_empty():
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_instance_valid(model) or model != _model: return
	var bounds := visible_model_bounds(model, _pivot)
	model.position -= bounds.get_center()
	_half_extents = bounds.size * .5
	_pivot.rotation.y = _yaw
	_framed = true
	_fit_camera()
	_surface.show()
	_update_rendering()


static func visible_model_bounds(model: Node3D, pivot: Node3D) -> AABB:
	var bounds := AABB()
	var to_pivot := pivot.global_transform.affine_inverse()
	var meshes := model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D: meshes.push_front(model)
	for mesh: MeshInstance3D in meshes:
		if mesh.mesh == null or not mesh.is_visible_in_tree(): continue
		var box := mesh.get_aabb()
		if DisplayServer.get_name() != "headless" and mesh.get_skin_reference() != null:
			var posed := mesh.bake_mesh_from_current_skeleton_pose()
			if posed != null: box = posed.get_aabb()
		var part := (to_pivot * mesh.global_transform) * box
		bounds = part if not bounds.has_volume() else bounds.merge(part)
	return bounds


func _build_viewport() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_surface = TextureRect.new()
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_surface.texture = _view.get_texture()
	_surface.hide()
	add_child(_surface)
	move_child(_surface, 1)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pivot = Node3D.new()
	_pivot.name = "ModelPivot"
	_view.add_child(_pivot)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_view.add_child(_camera)
	_camera.make_current()
	var ambient := WorldEnvironment.new()
	ambient.environment = Environment.new()
	ambient.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color = Color("#d1c7d6")
	ambient.environment.ambient_light_energy = .82
	_view.add_child(ambient)
	_add_light(Color("#ffe4cd"), 1.25, Vector3(-34,-38,0))
	_add_light(Color("#969ae1"), 1.15, Vector3(-25,140,0))


func _add_light(color: Color, energy: float, angles: Vector3) -> void:
	var light := DirectionalLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.rotation_degrees = angles
	_view.add_child(light)


func _fit_camera() -> void:
	if not _framed: return
	var image_size := Vector2i(size).max(Vector2i(2,2))
	if _view.size != image_size: _view.size = image_size
	var radius := Vector2(_half_extents.x, _half_extents.z).length()
	var height := _half_extents.y * cos(ELEVATION) + radius * sin(ELEVATION)
	var aspect := maxf(.25, float(image_size.x) / image_size.y)
	_camera.size = maxf(maxf(height, radius / aspect) * 2.30, .20)
	var distance := maxf(2.0, _half_extents.length() * 5.0)
	_camera.far = distance * 3.0
	_camera.position = Vector3(0.0, sin(ELEVATION), cos(ELEVATION)) * distance
	_camera.look_at(Vector3.ZERO)
	_request_frame()


func _update_rendering() -> void:
	if not is_visible_in_tree(): _stop_drag()
	if _view == null: return
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_request_frame()


func _request_frame() -> void:
	if _framed and is_visible_in_tree():
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func turn(direction: int) -> void:
	_rotate(direction * KEY_STEP)


func _rotate(radians: float) -> void:
	if not is_instance_valid(_model): return
	_yaw = wrapf(_yaw + radians, -PI, PI)
	if _framed:
		_pivot.rotation.y = _yaw
		_request_frame()


func _gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_model): return
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_mouse_dragging = true
		_begin_drag()
	elif event is InputEventScreenTouch and event.pressed and _touch_index < 0:
		_touch_index = event.index
		_begin_drag()
	elif event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true):
		turn(1 if event.is_action("ui_right") else -1)
		accept_event()


func _begin_drag() -> void:
	grab_focus()
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	set_process_input(true)
	accept_event()


func _input(event: InputEvent) -> void:
	if _mouse_dragging and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_stop_drag()
			return
		_rotate(event.relative.x * DRAG_RADIANS_PER_PIXEL)
	elif _mouse_dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_stop_drag()
	elif _touch_index >= 0 and event is InputEventScreenDrag and event.index == _touch_index:
		_rotate(event.relative.x * DRAG_RADIANS_PER_PIXEL)
	elif _touch_index >= 0 and event is InputEventScreenTouch and event.index == _touch_index and not event.pressed:
		_stop_drag()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _stop_drag()


func _stop_drag() -> void:
	_mouse_dragging = false
	_touch_index = -1
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	set_process_input(false)
