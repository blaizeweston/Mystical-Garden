extends Control
## A single local target. The camera projects its name and actions beside the model.

const Settings = preload("res://app_settings.gd")
const Style = preload("res://root_ui.gd")
const WORLD_TEXT_HEIGHT := 0.288 # Existing seed pod's 36px Label3D at .008 world units per pixel.
const REVIVAL_RADIUS := .88
const REVIVAL_AMBER := Color("#e5c18b")
const REVIVAL_BLOCKED := Color("#b08461")
var _title: Label
var _rows: VBoxContainer
var _actions: Array[HBoxContainer] = []
var _revival_cost: Label
var _ground_ring: MeshInstance3D
var _ring_material := StandardMaterial3D.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Label.new()
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation",2)
	add_child(_rows)
	for index in 2:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation",4)
		_rows.add_child(row)
		var key := Label.new()
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_color_override("font_color",Color("#ffe1a7"))
		key.add_theme_stylebox_override("normal",Style.flat_style(Color("#2d2619"),Color("#b99860"),1,3,2))
		row.add_child(key)
		row.add_child(Label.new())
		_actions.append(row)
	_revival_cost = Label.new()
	_revival_cost.name = "RevivalCost"
	_revival_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_revival_cost.add_theme_color_override("font_color", Color("#e7d0a5"))
	_revival_cost.hide()
	_rows.add_child(_revival_cost)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = REVIVAL_RADIUS - .048
	ring_mesh.outer_radius = REVIVAL_RADIUS
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 8
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ground_ring = MeshInstance3D.new()
	_ground_ring.name = "RevivalGroundRing"
	_ground_ring.mesh = ring_mesh
	_ground_ring.material_override = _ring_material
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_ring.hide()
	add_child(_ground_ring)
	visibility_changed.connect(func():
		if not is_visible_in_tree(): _ground_ring.hide())
	hide()


func present(target: Dictionary, camera: Camera3D, offset: Vector3, player_marker: Vector3) -> void:
	if target.is_empty() or not is_instance_valid(camera):
		hide()
		return
	var point: Vector3=target.position+offset
	var label_point := point+Vector3.UP*float(target.height)
	var action_point := point+Vector3.UP*minf(.70,float(target.height)*.55)
	if not point.is_finite() or camera.is_position_behind(label_point):
		hide()
		return
	var title_at := camera.unproject_position(label_point)
	var view := get_viewport_rect()
	if not view.has_point(title_at):
		hide()
		return
	var at := camera.unproject_position(action_point)
	var right := camera.global_basis.x
	var projected_size := camera.unproject_position(label_point+camera.global_basis.y*WORLD_TEXT_HEIGHT)
	var font_size := maxi(1,roundi(projected_size.distance_to(title_at)))
	var title_width := minf(264.0,view.size.x-12.0)
	_title.visible=target.get("show_name",true)
	_title.text = str(target.name).replace("\n"," ").replace("\r"," ").replace("\t"," ")
	_size_text(_title,font_size)
	_title.size=Vector2(minf(title_width,_title.get_theme_font("font").get_string_size(_title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+4.0),font_size*1.35)
	_title.position=Vector2(clampf(title_at.x-_title.size.x*.5,6.0,view.end.x-_title.size.x-6.0),
		maxf(4.0,title_at.y-_title.size.y*.8))
	var player_at := camera.unproject_position(player_marker) if player_marker.is_finite() else Vector2.INF
	if _title.visible and player_at.is_finite():
		# Reserve the projected YOU marker before giving the object its name.
		var player_label := Rect2(player_at-Vector2(1.46 * font_size,.78 * font_size),Vector2(2.92,1.56)*font_size)
		if _title.get_rect().intersects(player_label):
			_title.position.y=maxf(4.0,player_label.position.y-_title.size.y-2.0)
	var revival: Dictionary = target.get("revival", {})
	var commands: Array=target.actions
	for index in _actions.size():
		var row := _actions[index]
		row.visible=index<commands.size()
		if not row.visible: continue
		row.alignment = BoxContainer.ALIGNMENT_CENTER if not revival.is_empty() else BoxContainer.ALIGNMENT_BEGIN
		var command: Dictionary=commands[index]
		var key: Label=row.get_child(0)
		var action: Label=row.get_child(1)
		key.text=str(command.get("key","")) if command.binding.is_empty() else Settings.hint(command.binding)
		key.visible=not key.text.is_empty()
		_size_text(key,font_size)
		action.text=command.text
		_size_text(action,font_size)
	_revival_cost.visible = revival.get("allowed", false)
	if _revival_cost.visible:
		_revival_cost.text = "Ally loses %d max HP" % int(revival.cost)
		_size_text(_revival_cost, maxi(1, roundi(font_size * .9)))
	_rows.reset_size()
	var right_edge := camera.unproject_position(action_point+right*float(target.width)).x
	var left_edge := camera.unproject_position(action_point-right*float(target.width)).x
	var row_width := _rows.size.x
	var right_x := right_edge+5.0
	var left_x := left_edge-row_width-5.0
	var prefer_left := player_at.is_finite() and player_at.x>at.x+font_size*1.1
	var x := left_x if (prefer_left and left_x>=6.0) or right_x+row_width>=view.end.x-6.0 else right_x
	_rows.position=Vector2(clampf(x,6.0,maxf(6.0,view.end.x-row_width-6.0)),
		clampf(at.y-_rows.size.y*.5,4.0,maxf(4.0,view.end.y-_rows.size.y-4.0)))
	if not revival.is_empty():
		var ground := point + Vector3.UP * .055
		_ground_ring.global_position = ground
		_ring_material.albedo_color = REVIVAL_AMBER if revival.allowed else REVIVAL_BLOCKED
		# Place the prompt just past the screen-facing edge of the ring.
		var toward_bottom := -camera.global_basis.y
		toward_bottom.y = 0.0
		var edge := camera.unproject_position(ground + toward_bottom.normalized() * REVIVAL_RADIUS)
		if edge.y + _rows.size.y + 7.0 <= view.end.y:
			_rows.position = Vector2(clampf(edge.x - row_width * .5, 6.0, maxf(6.0, view.end.x - row_width - 6.0)), edge.y + 3.0)
	show()
	_ground_ring.visible = not revival.is_empty() and is_visible_in_tree()


func _size_text(label: Label, font_size: int) -> void:
	if label.has_theme_font_size_override("font_size") and label.get_theme_font_size("font_size")==font_size: return
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_outline_color",Color("#0c0b08"))
	label.add_theme_constant_override("outline_size",maxi(1,roundi(font_size*.15)))
