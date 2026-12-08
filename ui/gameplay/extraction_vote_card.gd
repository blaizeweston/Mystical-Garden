extends PanelContainer
## Presentation of a live vote. Only its two buttons handle gameplay input.
signal voted(unready: bool)

const Style = preload("res://root_ui.gd")
const Palettes = preload("res://ui/gameplay/wilds_gate_art.gd")
const INK := Color("#eee3ca")
const MUTED := Color("#d1c2a9")
const GOLD := Color("#dfc489")
const AGREED := Color("#c9dda6")
const WAITING := Color("#e0bc92")

var _count: Label
var _status: Label
var _roster: VBoxContainer
var _agree: Button
var _decline: Button
var _members: Array = []
var _local_id := 0
var _row_styles := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Style.root_style(true)
	frame.modulate_color = Color("#d0b089")
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		frame.set_content_margin(side,12)
	add_theme_stylebox_override("panel",frame)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.custom_minimum_size.x = 276
	content.add_theme_constant_override("separation",7)
	add_child(content)
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(heading)
	var title := Style.label(heading,18,INK)
	title.text = "Extraction vote"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count = Style.label(heading,14,GOLD)
	_count.name = "ExtractionCount"
	_roster = VBoxContainer.new()
	_roster.name = "ExtractionVoters"
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster.add_theme_constant_override("separation",3)
	content.add_child(_roster)
	_status = Style.label(content,13,MUTED)
	_status.name = "ExtractionStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 36
	var buttons := HBoxContainer.new()
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(buttons)
	_agree = Style.button(buttons,"Agree to extract",func(): voted.emit(false),Control.FOCUS_NONE)
	_agree.name = "ExtractionAgree"
	_agree.theme_type_variation = &"PrimaryButton"
	_decline = Style.button(buttons,"Decline",func(): voted.emit(true),Control.FOCUS_NONE)
	_decline.name = "ExtractionDecline"


func present(state: Dictionary) -> void:
	var members: Array = state.members
	var local_id := int(state.get("local_id",0))
	if members != _members or local_id != _local_id:
		_members = members.duplicate(true)
		_local_id = local_id
		_update_roster()
	var ready := bool(state.ready)
	var nearby := bool(state.get("can_agree",true))
	_agree.disabled = ready or not nearby
	_agree.text = "Vote recorded" if ready else "Agree to extract"
	_decline.text = "Withdraw vote" if ready else "Decline"
	if ready:
		_status.text = "Waiting for the rest of the party to agree."
	elif not nearby:
		_status.text = "Return to the gate when you’re ready to vote."
	else:
		_status.text = "The party extracts when everyone agrees."


func place_above(anchor: Vector2, chart: Rect2, skills: Rect2) -> Vector2:
	reset_size()
	position = anchor - size
	if Rect2(position,size).intersects(chart):
		position.x = maxf(14.0,chart.position.x - size.x - 8.0)
	if Rect2(position,size).intersects(skills):
		position.y = skills.position.y - size.y - 8.0
	return Vector2(position.x + size.x,position.y - 6.0)


func _update_roster() -> void:
	for row in _roster.get_children():
		_roster.remove_child(row)
		row.queue_free()
	var count := 0
	for member: Dictionary in _members:
		var ready := bool(member.ready)
		count += int(ready)
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var class_id := str(member.get("class_id","warden"))
		frame.add_theme_stylebox_override("panel",_row_style(class_id))
		_roster.add_child(frame)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(line)
		var caption := Style.label(line,14,INK)
		caption.text = str(member.name)
		if int(member.get("id",0)) == _local_id and _local_id > 0: caption.text += " (you)"
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.tooltip_text = caption.text
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var result := Style.label(line,12,AGREED if ready else WAITING)
		result.text = "Agreed" if ready else "Waiting"
	_count.text = "%d of %d agree" % [count,_members.size()]


func _row_style(class_id: String) -> StyleBoxFlat:
	if not _row_styles.has(class_id):
		var palette: Dictionary = Palettes.PALETTES.get(class_id,Palettes.PALETTES.warden)
		var tone: Color = palette.line
		var style := Style.flat_style(Color("#261d16"),tone,1,4,3)
		style.shadow_size = 0
		style.set_border_width(SIDE_LEFT,2)
		_row_styles[class_id] = style
	return _row_styles[class_id]
