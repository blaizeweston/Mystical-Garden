extends VBoxContainer
## Presents the host's graft quote. Browsing and closing spend nothing.
const UI = preload("res://root_ui.gd")
const Grafts = preload("res://expedition_grafts.gd")
const WildsStyle = preload("res://ui/gameplay/wilds_upgrade_style.gd")
const GLYPHS := {"strike":"✦","health":"◇","cooldown":"◔","silken_link":"◇","prismatic_echo":"✧"}
signal requested(command: String, data: Dictionary)

var data: Dictionary = {}
var selected := ""
var trophy := ""
var busy := false
var budget: Label
var notice: Label
var confirm: Button
var materials: OptionButton
var choice_list: ScrollContainer
var choices: VBoxContainer
var details: VBoxContainer
var offering: VBoxContainer
var cost: Label
var stock: Label
var choice_buttons: Dictionary = {}
var _group := ButtonGroup.new()


func _ready() -> void:
	add_theme_constant_override("separation",11)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",16)
	add_child(header)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	_label(heading,14,WildsStyle.ACCENT,"The Wilds")
	_label(heading,27,WildsStyle.INK,"Grafting Altar")
	budget = UI.label(header,16,WildsStyle.ACCENT)
	budget.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	budget.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(HSeparator.new())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	add_child(row)
	choice_list = ScrollContainer.new()
	choice_list.custom_minimum_size = Vector2(256,330)
	choice_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(choice_list)
	choices = VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation",5)
	choice_list.add_child(choices)

	var bench := PanelContainer.new()
	bench.custom_minimum_size.x = 423
	bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bench.add_theme_stylebox_override("panel",WildsStyle.panel(WildsStyle.PANEL))
	row.add_child(bench)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation",8)
	bench.add_child(right)
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation",7)
	right.add_child(details)
	offering = VBoxContainer.new()
	offering.add_theme_constant_override("separation",4)
	right.add_child(offering)
	offering.add_child(HSeparator.new())
	var quote := HBoxContainer.new()
	offering.add_child(quote)
	UI.label(quote,14,WildsStyle.INK).text = "Offering"
	cost = _label(quote,14,WildsStyle.ACCENT,"")
	cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	materials = OptionButton.new()
	materials.fit_to_longest_item = false
	materials.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	materials.tooltip_text = "Choose the carried trophy to spend."
	WildsStyle.action(materials)
	offering.add_child(materials)
	materials.item_selected.connect(func(index: int):
		trophy = str(materials.get_item_metadata(index))
		update_confirm())
	stock = _label(offering,13,WildsStyle.MUTED,"")

	add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",10)
	add_child(footer)
	notice = _label(footer,13,WildsStyle.MUTED,"")
	notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := UI.button(footer,"Close",func(): requested.emit("close",{}))
	WildsStyle.action(close)
	confirm = UI.button(footer,"Apply graft",send_purchase)
	WildsStyle.action(confirm,true)
	confirm.disabled = true
	offering.hide()
	_label(details,15,WildsStyle.MUTED,"Choose a graft to see its effect and offering.")


func _label(parent: Control, size: int, color: Color, text: String) -> Label:
	var value := UI.label(parent,size,color)
	value.text = text
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return value


func set_data(value: Dictionary) -> void:
	data = value.duplicate(true)
	busy = false
	budget.text = "Expedition grafts left\n%d of %d" % [data.remaining,data.limit]
	var focused: bool = choice_buttons.has(selected) and choice_buttons[selected].has_focus()
	_clear(choices)
	choice_buttons.clear()
	_group = ButtonGroup.new()
	_add_group("Reinforcements",false)
	_add_group("Adaptations",true)
	choice_list.visible = not choice_buttons.is_empty()
	if not choice_buttons.has(selected): selected = ""
	else:
		choice_buttons[selected].set_pressed_no_signal(true)
		if focused: choice_buttons[selected].grab_focus()
	show_selection()


func _add_group(title: String, unique: bool) -> void:
	var first := true
	var tint := WildsStyle.ADAPTATION if unique else WildsStyle.REINFORCEMENT
	for option: Dictionary in data.options:
		if bool(option.unique) != unique: continue
		var can_offer: bool = int(option.material.carried) > 0 if unique else not data.materials.is_empty()
		if not can_offer and int(option.count) == 0: continue
		if first:
			_label(choices,13,WildsStyle.MUTED,title)
			first = false
		var id := str(option.id)
		var choice := Button.new()
		choice.text = ("      " if id == "reach" else str(GLYPHS.get(id,"✧")) + "  ") + str(option.name)
		if int(option.count) > 0:
			choice.text += " · Acquired" if unique else " ×%d" % int(option.count)
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choice.toggle_mode = true
		choice.button_group = _group
		choice.tooltip_text = str(option.text)
		choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		WildsStyle.action(choice)
		choice.add_theme_stylebox_override("pressed",WildsStyle.panel(Color("#3d2b41"),WildsStyle.ACCENT,6))
		choice.add_theme_stylebox_override("hover_pressed",WildsStyle.panel(Color("#45314a"),WildsStyle.ACCENT,6))
		choice.add_theme_color_override("font_pressed_color",tint)
		# A layout or focus change can move the list again before its rows are sorted.
		choice.focus_entered.connect(func():
			if choice.has_focus(): choice_list.ensure_control_visible(choice), CONNECT_DEFERRED)
		choice.pressed.connect(func(): _choose(id))
		choices.add_child(choice)
		if id == "reach":
			var mark := ReachMark.new(17.0)
			mark.position = Vector2(10,7)
			choice.add_child(mark)
		choice_buttons[id] = choice
	if first:
		_label(choices,13,WildsStyle.MUTED,title)
		var hint := "Bring a monster trophy to reveal its adaptation." if unique else "Bring an ordinary trophy to pay for a reinforcement."
		_label(choices,13,WildsStyle.MUTED,hint)


func _choose(id: String) -> void:
	selected = id
	choice_buttons[id].set_pressed_no_signal(true)
	show_selection()


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func selected_option() -> Dictionary:
	for option: Dictionary in data.get("options", []):
		if option.id == selected: return option
	return {}


func show_selection() -> void:
	_clear(details)
	materials.clear()
	var choice := selected_option()
	offering.visible = not choice.is_empty()
	if choice.is_empty():
		var prompt := "Choose a graft to see its effect and offering."
		if choice_buttons.is_empty(): prompt = "Bring a monster trophy to reveal its adaptation. Ordinary trophies can also pay for a reinforcement."
		_label(details,15,WildsStyle.MUTED,prompt)
		update_confirm()
		return
	var accent := WildsStyle.ADAPTATION if choice.unique else WildsStyle.REINFORCEMENT
	var heading := HBoxContainer.new()
	details.add_child(heading)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_label(title,13,accent,"Unique adaptation" if choice.unique else "Repeatable reinforcement")
	_label(title,23,WildsStyle.INK,str(choice.name))
	if choice.id == "reach":
		var mark := ReachMark.new()
		mark.name = "ExtendedReachMark"
		heading.add_child(mark)
	else:
		_label(heading,25,accent,GLYPHS.get(str(choice.id),"✧"))
	_show_effect(choice,accent)
	_label(details,14,WildsStyle.MUTED,str(choice.detail))
	if choice.id in ["silken_link","prismatic_echo","chorus_pulse","cinder_field"]:
		_label(details,13,WildsStyle.MUTED,"A full effect queue keeps the graft ready for your next qualifying hit.")
	materials.visible = not choice.unique
	if not choice.unique:
		materials.add_item("No ordinary trophies carried" if data.materials.is_empty() else "Choose an ordinary trophy")
		materials.set_item_metadata(0,"")
		for part: Dictionary in data.materials:
			materials.add_item("%s · %d carried" % [part.name,part.carried])
			var index := materials.item_count-1
			materials.set_item_metadata(index,part.id)
			if part.id == trophy: materials.select(index)
		materials.disabled = materials.item_count < 2
	update_confirm()


func _show_effect(choice: Dictionary, accent: Color) -> void:
	var inset := PanelContainer.new()
	inset.add_theme_stylebox_override("panel",WildsStyle.panel(WildsStyle.INSET,WildsStyle.BORDER,6))
	details.add_child(inset)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",4)
	inset.add_child(content)
	if choice.unique:
		if choice.has("trigger"):
			_label(content,12,accent,"Trigger")
			_label(content,14,WildsStyle.INK,str(choice.trigger))
		_label(content,12,accent,"Effect")
		_label(content,14,WildsStyle.INK,str(choice.get("effect",choice.text)))
		return
	var comparison: Array = choice.get("comparison",[])
	for change: Dictionary in comparison:
		_label(content,12,accent,str(change.label))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		content.add_child(row)
		for field in ["before","after"]:
			if field == "after": UI.label(row,20,accent).text = "→"
			var column := VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(column)
			_label(column,12,WildsStyle.MUTED,"Current" if field == "before" else "After graft")
			_label(column,21,WildsStyle.INK if field == "before" else accent,str(change[field]))
	if comparison.is_empty() and not str(choice.get("values","")).is_empty():
		_label(content,14,WildsStyle.INK,str(choice.values))
	if not str(choice.text).is_empty(): _label(content,13,WildsStyle.MUTED,str(choice.text))


func _material(choice: Dictionary) -> Dictionary:
	if choice.is_empty(): return {}
	if choice.unique: return choice.material
	if materials.selected < 0: return {}
	var item: String = materials.get_item_metadata(materials.selected)
	if item.is_empty(): return {}
	for part: Dictionary in data.materials:
		if part.id == item: return part
	return {}


func update_confirm() -> void:
	var choice := selected_option()
	var part := _material(choice)
	var offered := not part.is_empty()
	cost.text = "%d × %s" % [part.cost,part.name] if offered else "1 ordinary trophy"
	stock.visible = offered
	if offered:
		var carried := int(part.carried)
		var balance := "%d carried" % carried
		if carried >= int(part.cost) and not data.used and int(data.remaining) > 0 and str(choice.reason).is_empty():
			balance += " → %d after graft" % (carried-int(part.cost))
		var source := str(part.get("source",""))
		stock.text = balance if source.is_empty() else "%s · %s" % [source,balance]
	var message := str(data.get("status",""))
	if message.is_empty(): message = "One graft per altar · This expedition"
	var reason := str(choice.get("reason",""))
	if not reason.is_empty(): message += "\n" + reason
	notice.text = message
	confirm.text = "Altar used" if data.used else "Expedition graft limit reached" if int(data.remaining) == 0 else "Apply graft"
	confirm.disabled = busy or not offered or data.used or int(data.remaining) == 0 or not reason.is_empty() or int(part.carried) < int(part.cost)


func send_purchase() -> void:
	if confirm.disabled: return
	var part := _material(selected_option())
	busy = true
	confirm.disabled = true
	requested.emit("garden_action",{"action":Grafts.request(data,selected,str(part.id))})


class ReachMark extends Control:
	var _extent: float

	func _init(extent := 36.0) -> void:
		_extent = extent
		custom_minimum_size = Vector2.ONE*extent
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var thorn := PackedVector2Array([
			Vector2(2,33),Vector2(6,27),Vector2(12,21),Vector2(13,14),Vector2(16,18),
			Vector2(20,13),Vector2(22,6),Vector2(25,9),Vector2(28,6),Vector2(32,3),
			Vector2(35,4),Vector2(36,9),Vector2(32,12),Vector2(33,7),Vector2(31,6),
			Vector2(26,13),Vector2(22,17),Vector2(19,23),Vector2(18,21),Vector2(14,24),
			Vector2(11,31),Vector2(9,28),Vector2(5,34),Vector2(1,35),
		])
		var center := (size - Vector2.ONE*_extent)*0.5
		draw_set_transform(center,0.0,Vector2.ONE*(_extent/36.0))
		draw_arc(Vector2(16,20),11.5,-0.1,TAU-1.0,30,Color("#849079"),1.3,true)
		draw_colored_polygon(thorn,WildsStyle.REINFORCEMENT)
