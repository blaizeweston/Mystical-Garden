extends PanelContainer

const Appearance = preload("res://character_appearance.gd")
const Avatar = preload("res://traveller_avatar.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Style = preload("res://root_ui.gd")

const REST_YAW := .34
const DRAG_RADIANS_PER_PIXEL := .013
const KEY_STEP := PI / 12.0

signal selected(slot: int)
signal create_requested

var roster_mode := false
var thumbnail_only := false
var picker: OptionButton
var title: Label
var status: Label
var _stage: Control
var _light_pool: GradientTexture2D
var _selection_caption: Label
var _view: SubViewportContainer
var _rotation_input: Control
var _rotation_hint: Label
var _dragging := false
var _selected_slot := -1
var _yaw := REST_YAW
var _viewport: SubViewport
var _heading: Label
var _create: Button
var _actor: Dictionary = {}
var _appearance: Array = []
var _choices: Array[String] = []
var _current_class := ""


func _ready() -> void:
	name = "RejoinPortrait" if thumbnail_only else "RosterTraveler" if roster_mode else "PlayTraveler"
	custom_minimum_size.x = 68 if thumbnail_only else 240
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if thumbnail_only else Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	_heading = Style.label(column,22,Style.INK)
	_heading.text = "Traveler"
	_heading.visible = not roster_mode
	_build_portrait_stage(column)
	title = Style.label(column,20,Style.INK)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status = Style.label(column,14,Style.MUTED)
	if thumbnail_only:
		title.hide()
		status.hide()
	if roster_mode:
		var serif := SystemFont.new()
		serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
		title.add_theme_font_override("font", serif)
		title.add_theme_font_size_override("font_size", 25)
		_selection_caption = Style.label(column, 14, Color("#d7bc93"))
		_selection_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		picker = OptionButton.new()
		picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		picker.tooltip_text = "Choose a traveler"
		picker.custom_minimum_size.y = 34
		column.add_child(picker)
		picker.item_selected.connect(selected.emit)
		_create = Style.button(column,"Create Character",create_requested.emit)
	_apply_palette("")
	visibility_changed.connect(_show_avatar, CONNECT_DEFERRED)
	set_process_input(false)


func _build_portrait_stage(parent: Control) -> void:
	_stage = Control.new()
	_stage.name = "TravelerPortrait"
	_stage.custom_minimum_size.y = 76 if thumbnail_only else 199
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	parent.add_child(_stage)
	var backdrop := TextureRect.new()
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_pool = GradientTexture2D.new()
	_light_pool.gradient = Gradient.new()
	_light_pool.gradient.set_color(0,Color("#67462d"))
	_light_pool.gradient.set_color(1,Color("#1d150f"))
	_light_pool.gradient.add_point(.56,Color("#322218"))
	_light_pool.fill = GradientTexture2D.FILL_RADIAL
	_light_pool.fill_from = Vector2(.51,.62)
	_light_pool.fill_to = Vector2(.08,.09)
	backdrop.texture = _light_pool
	_stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = SubViewportContainer.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.stretch = true
	_stage.add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotation_hint = Style.label(parent,13,Color("#e0c5a3"))
	_rotation_hint.text = "Drag to rotate"
	_rotation_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotation_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotation_input = Control.new()
	_rotation_input.name = "RotateTraveler"
	_rotation_input.focus_mode = Control.FOCUS_NONE if thumbnail_only else Control.FOCUS_ALL
	_rotation_input.mouse_filter = Control.MOUSE_FILTER_IGNORE if thumbnail_only else Control.MOUSE_FILTER_STOP
	_rotation_input.mouse_default_cursor_shape = Control.CURSOR_ARROW if thumbnail_only else Control.CURSOR_DRAG
	if not thumbnail_only: _rotation_input.tooltip_text = "Drag to rotate. Use Left and Right when focused."
	_stage.add_child(_rotation_input)
	_rotation_input.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotation_input.gui_input.connect(_portrait_input)
	var focus_outline := Panel.new()
	focus_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_outline.add_theme_stylebox_override("panel",Style.flat_style(Color.TRANSPARENT,Color("#d0a068"),2,4,0))
	_stage.add_child(focus_outline)
	focus_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_outline.hide()
	_rotation_input.focus_entered.connect(focus_outline.show)
	_rotation_input.focus_exited.connect(focus_outline.hide)


func _build_avatar() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_view.add_child(_viewport)
	_actor = Avatar.build(_viewport)
	_actor.model.rotation.y = _yaw
	var camera := Camera3D.new()
	_viewport.add_child(camera)
	camera.position = Vector3(0,1.66,4.35)
	camera.look_at(Vector3(0,.88,0))
	camera.fov = 29.0 if roster_mode else 34.0
	camera.current = true
	var sunlight := DirectionalLight3D.new()
	_viewport.add_child(sunlight)
	sunlight.rotation_degrees = Vector3(-35,-32,0)
	sunlight.light_energy = 1.26
	sunlight.light_color = Color("#f0d4b0")
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_max_distance = 7.0
	var rim := DirectionalLight3D.new()
	_viewport.add_child(rim)
	rim.rotation_degrees = Vector3(-27,137,0)
	rim.light_color = Color("#ffc993")
	rim.light_energy = .52
	var ground := MeshInstance3D.new()
	var plinth := CylinderMesh.new()
	plinth.top_radius = .61
	plinth.bottom_radius = .71
	plinth.height = .09
	ground.mesh = plinth
	ground.position.y = -.046
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#483224")
	wood.roughness = .91
	ground.material_override = wood
	_viewport.add_child(ground)
	var ambient := WorldEnvironment.new()
	_viewport.add_child(ambient)
	ambient.environment = Environment.new()
	ambient.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color = Color("#c7b7a9")
	ambient.environment.ambient_light_energy = .56


func present(summaries: Array[Dictionary], index: int, roster_status := "") -> void:
	if not roster_mode:
		var choices: Array[String] = []
		for data: Dictionary in summaries:
			choices.append(str(data.name) if data.exists else "Empty character")
		if choices != _choices:
			_choices = choices
			picker.clear()
			for text: String in choices:
				picker.add_item(text)
		if picker.selected != index:
			picker.select(index)
	var current: Dictionary = summaries[index]
	var available: bool = current.exists and current.error == OK and not current.active
	_stage.visible = available and DisplayServer.get_name() != "headless"
	_rotation_hint.visible = _stage.visible and not thumbnail_only
	if index != _selected_slot:
		_selected_slot = index
		_yaw = REST_YAW
		_stop_drag()
	if roster_mode:
		var empty: bool = not current.exists and current.error == OK and not current.active
		title.text = str(current.name) if available else "Empty" if empty else "Traveler unavailable"
		status.text = roster_status
		_selection_caption.text = "Inventory held by Garden" if current.get("inventory_held", false) else "Selected for Play and Co-op" if available else ""
		_selection_caption.visible = not thumbnail_only and not _selection_caption.text.is_empty()
	else:
		_create.visible = not current.exists and current.error == OK and not current.active
		title.text = str(current.name) if available else "Choose a traveler"
		status.text = "%s · Level %d" % [current.class_name,current.level] if available else ""
		if not available and (current.active or current.error != OK):
			status.text = "In use in another window" if current.active else "Profile needs attention"
	var class_name_text: String = str(current.class_name).to_lower() if available else ""
	if class_name_text != _current_class:
		_apply_palette(class_name_text)
	_appearance = current.get("appearance",Appearance.DEFAULT) if available else []
	_show_avatar()


func _show_avatar() -> void:
	var show_portrait := _view.is_visible_in_tree() and not _appearance.is_empty()
	set_process(show_portrait)
	if not show_portrait:
		_stop_drag()
		if is_instance_valid(_viewport): _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _actor.is_empty(): _build_avatar()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var before: String = _actor.get("look_key", "")
	Appearance.apply(_actor,_appearance)
	_actor.model.rotation.y = _yaw
	if _actor.look_key != before: Avatar.animate(_actor,false,0.0,"",{},.35)


func _portrait_input(event: InputEvent) -> void:
	if _actor.is_empty(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_rotation_input.grab_focus()
		_dragging = true
		_rotation_input.mouse_default_cursor_shape = Control.CURSOR_MOVE
		set_process_input(true)
		_rotation_input.accept_event()
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		_rotate(KEY_STEP if event.is_action("ui_right") else -KEY_STEP)
		_rotation_input.accept_event()


func _input(event: InputEvent) -> void:
	if not _dragging: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_stop_drag()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_stop_drag()
			return
		_rotate(event.relative.x * DRAG_RADIANS_PER_PIXEL)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _dragging: _stop_drag()


func _stop_drag() -> void:
	_dragging = false
	_rotation_input.mouse_default_cursor_shape = Control.CURSOR_DRAG
	set_process_input(false)


func _rotate(amount: float) -> void:
	_yaw = wrapf(_yaw + amount, -PI, PI)
	_actor.model.rotation.y = _yaw


func _process(delta: float) -> void:
	if not _actor.is_empty():
		_actor.phase += delta * 3.0
		Avatar.animate(_actor,false,0.0,"",{},delta)


func _apply_palette(class_name_text: String) -> void:
	_current_class = class_name_text
	var palette: Dictionary = GateArt.PALETTES.get(class_name_text,GateArt.PALETTES.warden)
	var border: Color = palette.line if roster_mode and not class_name_text.is_empty() else Color("#785b40")
	add_theme_stylebox_override("panel", Style.flat_style(Color("#251b13"), border, 1, 5, 0 if thumbnail_only else 11))
	if roster_mode:
		var stage_color: Color = palette.surface if not class_name_text.is_empty() else Color("#322218")
		_light_pool.gradient.set_color(0, stage_color.lightened(.09))
		_light_pool.gradient.set_color(1, stage_color.darkened(.22))
		_light_pool.gradient.set_color(2, Color("#1b1916"))
	_heading.add_theme_color_override("font_color",Color("#f5dfbe"))
	title.add_theme_color_override("font_color",Color("#f2e1ca"))
	var class_ink: Color = palette.accent
	if class_ink.get_luminance() < .42: class_ink = class_ink.lerp(Color("#f7e0b6"),.62)
	status.add_theme_color_override("font_color",class_ink)
