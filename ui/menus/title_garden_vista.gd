extends Control

const STILL = preload("res://assets/ui/title_garden_dormant.webp")
const FRAME_INTERVAL := 1.0 / 30.0
const MAX_RENDER_SIZE := Vector2(1120, 720)

var chrome: MarginContainer
var _art: TextureRect
var _viewport: SubViewport
var _scene: Node3D
var _moving := true
var _loading := false
var _elapsed := 0.0
var _pending := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = TextureRect.new()
	_art.texture = STILL
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_add_layer(_art)

	var shade := ColorRect.new()
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	float left = (1.0 - smoothstep(0.02, 0.61, UV.x)) * 0.70;
	float bottom = smoothstep(0.62, 1.0, UV.y) * 0.94;
	float edge = smoothstep(0.32, 0.78, length(UV - vec2(0.55, 0.44))) * 0.28;
	float opacity = 1.0 - (1.0 - left) * (1.0 - bottom) * (1.0 - edge);
	COLOR = vec4(0.038, 0.044, 0.026, opacity);
}
"""
	var ink := ShaderMaterial.new()
	ink.shader = shader
	shade.material = ink
	_add_layer(shade)

	chrome = MarginContainer.new()
	_add_layer(chrome)
	chrome.add_theme_constant_override("margin_left", 48)
	chrome.add_theme_constant_override("margin_top", 46)
	chrome.add_theme_constant_override("margin_right", 48)
	chrome.add_theme_constant_override("margin_bottom", 37)
	resized.connect(_resize_scene)
	set_process(false)


func _add_layer(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_scene(active: bool) -> void:
	visible = active
	if not active and _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if active:
		_resize_scene()
		if _viewport == null and not _loading and DisplayServer.get_name() != "headless":
			_loading = true
			_load_scene.call_deferred()
	set_process(active and _moving and _scene != null)


func set_motion(enabled: bool) -> void:
	_moving = enabled
	if not _moving and _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(visible and _moving and _scene != null)


func _load_scene() -> void:
	# Give the menu and its fallback art a frame before building the 3D scenery.
	await RenderingServer.frame_post_draw
	_loading = false
	if not is_visible_in_tree():
		return
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.gui_disable_input = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_scene = load("res://ui/menus/title_garden_scene.gd").new()
	_viewport.add_child(_scene)
	_art.texture = _viewport.get_texture()
	_resize_scene()
	set_process(_moving)


func _resize_scene() -> void:
	if _viewport == null or not visible or size.x < 2.0 or size.y < 2.0:
		return
	var fit := minf(1.0, minf(MAX_RENDER_SIZE.x / size.x, MAX_RENDER_SIZE.y / size.y))
	_viewport.size = Vector2i((size * fit).round())
	_scene.frame(_elapsed, size.x / size.y)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_elapsed += delta
	_pending += delta
	if _pending < FRAME_INTERVAL:
		return
	_pending = fmod(_pending, FRAME_INTERVAL)
	_scene.frame(_elapsed, size.x / size.y)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
