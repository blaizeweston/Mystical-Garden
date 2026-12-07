extends PanelContainer

const Appearance = preload("res://character_appearance.gd")
const Avatar = preload("res://traveller_avatar.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Style = preload("res://root_ui.gd")

signal selected(slot: int)
signal create_requested

var picker: OptionButton
var title: Label
var status: Label
var _view: SubViewportContainer
var _viewport: SubViewport
var _heading: Label
var _create: Button
var _actor: Dictionary = {}
var _appearance: Array = []
var _choices: Array[String] = []
var _current_class := ""


func _ready() -> void:
	name = "PlayTraveler"
	custom_minimum_size.x = 240
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	_heading = Style.label(column,22,Style.INK)
	_heading.text = "Traveler"
	_view = SubViewportContainer.new()
	_view.custom_minimum_size.y = 176
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.stretch = true
	column.add_child(_view)
	title = Style.label(column,20,Style.INK)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status = Style.label(column,14,Style.MUTED)
	picker = OptionButton.new()
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.tooltip_text = "Choose a traveler"
	picker.custom_minimum_size.y = 34
	column.add_child(picker)
	picker.item_selected.connect(selected.emit)
	_create = Style.button(column,"Create Character",create_requested.emit)
	_apply_palette("")
	visibility_changed.connect(_show_avatar, CONNECT_DEFERRED)


func _build_avatar() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_view.add_child(_viewport)
	_actor = Avatar.build(_viewport)
	_actor.model.rotation.y = .34
	var camera := Camera3D.new()
	_viewport.add_child(camera)
	camera.position = Vector3(0,1.5,3.8)
	camera.look_at(Vector3(0,1.1,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.72
	camera.current = true
	var sunlight := DirectionalLight3D.new()
	_viewport.add_child(sunlight)
	sunlight.rotation_degrees = Vector3(-35,-32,0)
	sunlight.light_energy = 1.32
	var ambient := WorldEnvironment.new()
	_viewport.add_child(ambient)
	ambient.environment = Environment.new()
	ambient.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color = Color("#d5d0b7")
	ambient.environment.ambient_light_energy = .64


func present(summaries: Array[Dictionary], index: int) -> void:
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
	_view.visible = available and DisplayServer.get_name() != "headless"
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
		if is_instance_valid(_viewport): _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _actor.is_empty(): _build_avatar()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var before: String = _actor.get("look_key", "")
	Appearance.apply(_actor,_appearance)
	if _actor.look_key != before: Avatar.animate(_actor,false,0.0,"",{},.35)


func _process(delta: float) -> void:
	if not _actor.is_empty():
		_actor.phase += delta * 3.0
		Avatar.animate(_actor,false,0.0,"",{},delta)


func _apply_palette(class_name_text: String) -> void:
	_current_class = class_name_text
	var palette: Dictionary = GateArt.PALETTES.get(class_name_text,GateArt.PALETTES.warden)
	add_theme_stylebox_override("panel",Style.flat_style(palette.ground,palette.line,1,5,11))
	_heading.add_theme_color_override("font_color",palette.ink)
	title.add_theme_color_override("font_color",palette.ink)
	status.add_theme_color_override("font_color",palette.accent)
