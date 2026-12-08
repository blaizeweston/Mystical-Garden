extends Window

const Style = preload("res://root_ui.gd")
const Settings = preload("res://network_settings.gd")
signal applied(address: String, port: int, join: bool)

var address_field: LineEdit
var port_field: SpinBox
var feedback: Label
var submit: Button
var joining := false
var close_on_apply := true
var share_port := 0
var form: GridContainer
var address_label: Label
var instructions: Label
var share: VBoxContainer
var panel: PanelContainer
var share_tabs: TabContainer
var share_tab_buttons: Array[Button] = []
var share_name: Label
var share_availability: Label
var share_occupancy: Label
var share_rows: Array[BoxContainer] = []
var local_address: LineEdit
var local_hint: Label
var public_hint: Label
var share_refresh: Timer
var share_status: Callable
var lan_choices: OptionButton
var public_address: LineEdit
var close_button: Button
var preferred_size := Vector2i.ZERO


func _ready() -> void:
	transient = true
	unresizable = true
	theme = Style.make_theme()
	get_tree().root.size_changed.connect(fit_to_viewport)
	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel",Style.root_style())
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 12)
	panel.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	content.add_theme_constant_override("separation",12)

	instructions = wrap_label(content)
	form = GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation",16)
	form.add_theme_constant_override("v_separation",8)
	content.add_child(form)
	address_label = Label.new()
	address_label.text = "Host address"
	form.add_child(address_label)
	address_field = LineEdit.new()
	address_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address_field.placeholder_text = "192.168.1.20 or 192.168.1.20:24576"
	address_field.max_length = 80
	form.add_child(address_field)
	var port_label := Label.new()
	port_label.text = "UDP port"
	form.add_child(port_label)
	port_field = SpinBox.new()
	port_field.min_value = 1024
	port_field.max_value = 65535
	port_field.step = 1
	form.add_child(port_field)

	_build_share(content)

	feedback = wrap_label(frame)
	feedback.custom_minimum_size.y = 28
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	frame.add_child(buttons)
	close_button = Button.new()
	close_button.custom_minimum_size = Vector2(110,40)
	buttons.add_child(close_button)
	close_button.pressed.connect(dismiss)
	submit = Button.new()
	submit.custom_minimum_size = Vector2(140,40)
	buttons.add_child(submit)
	submit.theme_type_variation = &"PrimaryButton"
	submit.pressed.connect(confirm)
	close_requested.connect(dismiss)
	address_field.text_submitted.connect(func(_text): confirm())
	hide()


func _build_share(content: VBoxContainer) -> void:
	share = VBoxContainer.new()
	share.name = "InviteCard"
	share.add_theme_constant_override("separation", 10)
	content.add_child(share)
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", Style.flat_style(Color("#2d3423"), Color("#766044"), 1, 6, 9))
	share.add_child(header)
	var header_content := VBoxContainer.new()
	header_content.add_theme_constant_override("separation", 3)
	header.add_child(header_content)
	share_name = wrap_label(header_content)
	share_name.add_theme_font_size_override("font_size", 26)
	Style.style_title(share_name)
	var status_row := BoxContainer.new()
	header_content.add_child(status_row)
	share_availability = wrap_label(status_row)
	share_availability.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_occupancy = Label.new()
	status_row.add_child(share_occupancy)
	share_occupancy.add_theme_color_override("font_color", Color("#bdcf9f"))

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 7)
	share.add_child(tab_row)
	var group := ButtonGroup.new()
	for caption in ["Same network", "Over the internet"]:
		var tab := Button.new()
		var index := share_tab_buttons.size()
		tab.text = caption
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 14)
		tab.add_theme_stylebox_override("normal", Style.flat_style(Color("#2a2319"), Color("#6e563d"), 1, 5, 5))
		var selected := Style.flat_style(Color("#473620"), Color("#c4a16a"), 1, 5, 5)
		tab.add_theme_stylebox_override("pressed", selected)
		tab.add_theme_stylebox_override("hover_pressed", selected)
		tab_row.add_child(tab)
		share_tab_buttons.append(tab)
		tab.pressed.connect(func(): share_tabs.current_tab = index)
	share_tabs = TabContainer.new()
	share_tabs.tabs_visible = false
	share_tabs.add_theme_stylebox_override("panel", Style.flat_style(Color("#2a2319"), Color("#6e563d"), 1, 5, 7))
	share.add_child(share_tabs)
	share_tab_buttons[0].set_pressed_no_signal(true)

	var local := VBoxContainer.new()
	local.name = "Same network"
	local.add_theme_constant_override("separation", 7)
	share_tabs.add_child(local)
	wrap_label(local).text = "Address to share"
	var lan_row := BoxContainer.new()
	local.add_child(lan_row)
	share_rows.append(lan_row)
	lan_choices = OptionButton.new()
	lan_choices.fit_to_longest_item = false
	lan_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_row.add_child(lan_choices)
	local_address = LineEdit.new()
	local_address.editable = false
	local_address.add_theme_color_override("font_uneditable_color", Style.INK)
	local_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_row.add_child(local_address)
	_add_copy_button(lan_row, func(): copy_endpoint(lan_choices.get_item_text(lan_choices.selected), local_address if local_address.visible else null))
	local_hint = wrap_label(local)

	var internet := VBoxContainer.new()
	internet.name = "Over the internet"
	internet.add_theme_constant_override("separation", 7)
	share_tabs.add_child(internet)
	wrap_label(internet).text = "Your public IP and port"
	var internet_row := BoxContainer.new()
	internet.add_child(internet_row)
	share_rows.append(internet_row)
	public_address = LineEdit.new()
	public_address.placeholder_text = "Public IP or IP:port"
	public_address.max_length = 64
	public_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	internet_row.add_child(public_address)
	_add_copy_button(internet_row, func(): copy_endpoint(public_address.text, public_address))
	public_address.text_submitted.connect(func(value): copy_endpoint(value, public_address))
	public_hint = wrap_label(internet)
	for hint in [local_hint, public_hint]:
		hint.add_theme_color_override("font_color", Color("#c8b89d"))
	share_tabs.tab_changed.connect(func(index):
		for tab in share_tab_buttons.size():
			share_tab_buttons[tab].set_pressed_no_signal(tab == index)
		_set_share_feedback(""))
	share.resized.connect(func():
		for row in share_rows: row.vertical = share.size.x < 390.0)
	share_refresh = Timer.new()
	share_refresh.wait_time = 0.25
	share_refresh.timeout.connect(_refresh_share_status)
	add_child(share_refresh)


func _add_copy_button(row: BoxContainer, action: Callable) -> void:
	var copy := Button.new()
	copy.text = "Copy address"
	copy.custom_minimum_size.y = 38
	copy.add_theme_stylebox_override("normal", Style.flat_style(Color("#d6ad70"), Color("#d6ad70"), 1, 5, 6))
	copy.add_theme_stylebox_override("hover", Style.flat_style(Color("#ebc48c"), Color("#ebc48c"), 1, 5, 6))
	for color in ["font_color", "font_hover_color", "font_focus_color"]:
		copy.add_theme_color_override(color, Color("#241a10"))
	row.add_child(copy)
	copy.pressed.connect(action)


func _refresh_share_status() -> void:
	if not share_status.is_valid(): return
	var state: Dictionary = share_status.call()
	share_occupancy.text = "%d / %d travelers" % [state.travelers, Settings.MAX_PLAYERS]
	share_availability.text = state.availability
	share_availability.add_theme_color_override("font_color", Color("#bdcf9f") if state.open else Color("#e6bc85"))


func wrap_label(parent: Control) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func begin(host: String, port: int, join: bool, character_name: String = "", failure: String = "") -> void:
	joining = join
	share_refresh.stop()
	share_status = Callable()
	share.hide()
	instructions.show()
	form.show()
	panel.add_theme_stylebox_override("panel", Style.root_style())
	address_label.visible = join
	address_field.visible = join
	address_field.text = host
	port_field.value = port
	feedback.show()
	feedback.text = failure
	title = ("Join as " + character_name if not character_name.is_empty() else "Join by IP") if join else "Hosting port"
	instructions.text = "Paste the address your host shared, or enter their IP and UDP port." if join else "Choose the UDP port your Garden will listen on when you host."
	submit.show()
	submit.text = "Connect" if join else "Save port"
	close_button.text = "Cancel"
	feedback.custom_minimum_size.y = 28
	open_dialog(Vector2i(580,275))
	if join:
		address_field.grab_focus()
		address_field.select_all()
	else:
		port_field.get_line_edit().grab_focus()


func begin_host(port: int, addresses: Array[String], garden: String, status: Callable) -> void:
	share_port = port
	share_status = status
	joining = false
	form.hide()
	instructions.hide()
	share.show()
	submit.hide()
	close_button.text = "Done"
	feedback.custom_minimum_size.y = 20
	title = "Share your Garden"
	panel.add_theme_stylebox_override("panel", Style.flat_style(Color("#211c15"), Color("#786044"), 1, 7, 13))
	share_name.text = garden if not garden.is_empty() else "Your Garden"
	lan_choices.clear()
	for host in addresses:
		var display := Settings.address(host)
		if display.is_valid_ip_address():
			lan_choices.add_item(Settings.format_endpoint(display, port))
	var only_this_pc := lan_choices.item_count == 0
	if only_this_pc:
		lan_choices.add_item(Settings.format_endpoint("127.0.0.1", port))
	lan_choices.select(0)
	lan_choices.visible = lan_choices.item_count > 1
	local_address.visible = not lan_choices.visible
	local_address.text = lan_choices.get_item_text(0)
	local_hint.text = "Only this computer can use this address." if only_this_pc else "Your friend can paste this address into Co-op → Join."
	public_address.clear()
	public_hint.text = "Allow the game through the firewall. If needed, forward UDP to this computer on port %d." % port
	share_tabs.current_tab = 0
	_set_share_feedback("")
	_refresh_share_status()
	share_refresh.start()
	open_dialog(Vector2i(560, 368))
	close_button.grab_focus()


func open_dialog(dialog_size: Vector2i) -> void:
	exclusive = true
	preferred_size = dialog_size
	_center_dialog()


func fit_to_viewport() -> void:
	if visible:
		_center_dialog()


func _center_dialog() -> void:
	popup_centered(Style.dialog_bounds(self, preferred_size))
	if share.visible and get_tree().root.gui_embed_subwindows:
		position.y = maxi(position.y, 32)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		dismiss()
		set_input_as_handled()


func dismiss() -> void:
	share_refresh.stop()
	share_status = Callable()
	hide()
	exclusive = false


func confirm() -> void:
	port_field.apply()
	var endpoint: Dictionary = Settings.parse_endpoint(address_field.text,int(port_field.value)) if joining else {"address":address_field.text,"port":int(port_field.value),"error":""}
	if not endpoint.error.is_empty():
		feedback.text = endpoint.error
		return
	if close_on_apply: dismiss()
	applied.emit(endpoint.address,endpoint.port,joining)


func _set_share_feedback(message: String) -> void:
	feedback.text = message
	feedback.visible = not message.is_empty()


func copy_endpoint(value: String, field: LineEdit = null) -> void:
	var endpoint := Settings.parse_endpoint(value, share_port)
	if not endpoint.error.is_empty():
		_set_share_feedback(endpoint.error if value.contains(":") else "Enter a valid IP address to share.")
		if field != null: field.grab_focus()
		return
	var formatted := Settings.format_endpoint(endpoint.address, endpoint.port)
	if field != null: field.text = formatted
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(formatted)
		_set_share_feedback("Copied " + formatted)
	else:
		if field != null and field.visible:
			field.grab_focus()
			field.select_all()
		_set_share_feedback("Address ready to copy · " + formatted)
