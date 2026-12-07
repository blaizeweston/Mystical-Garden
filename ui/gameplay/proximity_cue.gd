extends Control
## A single local target. The camera projects its name and actions beside the model.

const Settings = preload("res://app_settings.gd")
const Style = preload("res://root_ui.gd")
const WORLD_TEXT_HEIGHT := 0.288 # Existing seed pod's 36px Label3D at .008 world units per pixel.
var _title := Label.new()
var _rows := VBoxContainer.new()
var _actions: Array[HBoxContainer] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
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
	var commands: Array=target.actions
	for index in _actions.size():
		var row := _actions[index]
		row.visible=index<commands.size()
		if not row.visible: continue
		var command: Dictionary=commands[index]
		var key: Label=row.get_child(0)
		var action: Label=row.get_child(1)
		key.text=str(command.get("key","")) if command.binding.is_empty() else Settings.hint(command.binding)
		key.visible=not key.text.is_empty()
		_size_text(key,font_size)
		action.text=command.text
		_size_text(action,font_size)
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
	show()


func _size_text(label: Label, font_size: int) -> void:
	if label.has_theme_font_size_override("font_size") and label.get_theme_font_size("font_size")==font_size: return
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_outline_color",Color("#0c0b08"))
	label.add_theme_constant_override("outline_size",maxi(1,roundi(font_size*.15)))
