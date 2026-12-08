extends VBoxContainer

const Style = preload("res://root_ui.gd")
const Network = preload("res://network_settings.gd")
const Traveler = preload("res://title_traveler_preview.gd")
const BRASS := Color("#deba88")
const EDGE := Color("#594431")

signal join_requested(address: String, port: int)
signal host_requested(port: int)
signal back_requested

var traveler: Traveler
var address_field: LineEdit
var join_port: SpinBox
var host_port: SpinBox
var connect_button: Button
var feedback: Label
var _join_tab: Button
var _host_tab: Button
var _join: VBoxContainer
var _host: VBoxContainer


func _ready() -> void:
	name = "CoopSetup"
	add_theme_constant_override("separation", 12)
	var header := HBoxContainer.new()
	add_child(header)
	var title := Style.label(header, 32, Style.INK)
	title.text = "Co-op"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.style_title(title)
	var back := Style.button(header, "Back to Main Menu", back_requested.emit)
	back.tooltip_text = "Esc"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.flat_style(Color("#1c1713"), EDGE, 1, 7, 9))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.7
	row.add_child(panel)
	var fields := VBoxContainer.new()
	fields.add_theme_constant_override("separation", 10)
	panel.add_child(fields)
	var tabs := HBoxContainer.new()
	fields.add_child(tabs)
	_join_tab = action(tabs, "Join a Garden", func(): show_join())
	_host_tab = action(tabs, "Host a Garden", func(): show_join(false))
	for tab in [_join_tab, _host_tab]:
		tab.toggle_mode = true
	fields.add_child(HSeparator.new())
	build_join(fields)
	build_host(fields)
	traveler = Traveler.new()
	row.add_child(traveler)
	traveler.name = "CoopTraveler"
	show_join()


func build_join(fields: VBoxContainer) -> void:
	_join = VBoxContainer.new()
	_join.add_theme_constant_override("separation", 9)
	fields.add_child(_join)
	caption(_join, "Join a friend", 22)
	caption(_join, "Enter the address and UDP port your host shared.", 14, Style.MUTED)
	var endpoint := HBoxContainer.new()
	endpoint.add_theme_constant_override("separation", 10)
	_join.add_child(endpoint)
	var address := VBoxContainer.new()
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	endpoint.add_child(address)
	caption(address, "Host address", 15)
	address_field = LineEdit.new()
	address_field.name = "CoopAddress"
	address_field.custom_minimum_size = Vector2(175, 34)
	address_field.placeholder_text = "192.168.1.20 or 192.168.1.20:24576"
	address_field.max_length = 80
	address.add_child(address_field)
	address_field.text_submitted.connect(func(_text): submit_join())
	var port := VBoxContainer.new()
	endpoint.add_child(port)
	join_port = port_field(port, "UDP port")
	join_port.get_line_edit().text_submitted.connect(func(_text): submit_join())
	feedback = caption(_join, "", 14, Color("#efb79b"))
	feedback.hide()
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	_join.add_child(actions)
	connect_button = action(actions, "Connect", submit_join, true)
	address_field.text_changed.connect(func(_text): clear_failure())
	join_port.value_changed.connect(func(_value): clear_failure())


func build_host(fields: VBoxContainer) -> void:
	_host = VBoxContainer.new()
	_host.add_theme_constant_override("separation", 9)
	fields.add_child(_host)
	caption(_host, "Invite friends to your Garden", 22)
	caption(_host, "Host up to three guests. Share your address and UDP port after you open a Garden.", 14, Style.MUTED)
	host_port = port_field(_host, "Hosting port")
	host_port.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	_host.add_child(actions)
	action(actions, "Choose Garden to Host", func():
		host_port.apply()
		host_requested.emit(int(host_port.value)), true)


func action(parent: Control, text: String, callback: Callable, primary := false) -> Button:
	var value := Style.button(parent, text, callback)
	value.custom_minimum_size.y = 34
	value.add_theme_stylebox_override("normal", Style.flat_style(BRASS if primary else Color("#292017"), EDGE, 1, 5, 5))
	value.add_theme_stylebox_override("hover", Style.flat_style(Color("#f0c99a") if primary else Color("#392921"), BRASS, 1, 5, 5))
	value.add_theme_stylebox_override("pressed", Style.flat_style(BRASS if primary else Color("#392921"), BRASS, 1, 5, 5))
	if primary:
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			value.add_theme_color_override(state, Color("#24170d"))
	return value


func caption(parent: Control, text: String, size: int, color := Style.INK) -> Label:
	var value := Style.label(parent, size, color)
	value.text = text
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return value


func port_field(parent: Control, title: String) -> SpinBox:
	caption(parent, title, 15)
	var port := SpinBox.new()
	port.min_value = 1024
	port.max_value = 65535
	port.step = 1
	port.custom_minimum_size = Vector2(103, 34)
	parent.add_child(port)
	return port


func show_join(joining := true) -> void:
	_join.visible = joining
	_host.visible = not joining
	_join_tab.set_pressed_no_signal(joining)
	_host_tab.set_pressed_no_signal(not joining)


func configure(address: String, remote_port: int, listening_port: int) -> void:
	address_field.text = address
	join_port.set_value_no_signal(remote_port)
	host_port.set_value_no_signal(listening_port)


func submit_join() -> void:
	if connect_button.disabled:
		return
	join_port.apply()
	var endpoint := Network.parse_endpoint(address_field.text, int(join_port.value))
	if not endpoint.error.is_empty():
		show_failure(endpoint.error, false)
		return
	address_field.text = endpoint.address
	join_port.set_value_no_signal(endpoint.port)
	clear_failure()
	join_requested.emit(endpoint.address, endpoint.port)


func show_failure(message: String, retry := true) -> void:
	show_join()
	feedback.text = message
	feedback.visible = not message.is_empty()
	connect_button.text = "Retry" if retry else "Connect"


func clear_failure() -> void:
	feedback.hide()
	connect_button.text = "Connect"


func focus_section() -> void:
	if _join.visible:
		address_field.grab_focus()
	else:
		_host_tab.grab_focus()
