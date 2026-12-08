extends Window

const Style = preload("res://root_ui.gd")
const Appearance = preload("res://character_appearance.gd")
const Classes = preload("res://class_catalog.gd")
const Profile = preload("res://character_profile.gd")
const Avatar = preload("res://traveller_avatar.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const PREFERRED_SIZE := Vector2i(900, 640)
const EDGE := Color("#594431")
const PANEL := Color("#1c1713")
const BRASS := Color("#deba88")

signal confirmed
signal submitted(character_name: String, class_id: int, appearance: Array)

var close_on_submit := true
var create_button: Button
var name_field: LineEdit
var class_label: Label
var class_buttons: Array[Button] = []
var description: Label
var options: Array[OptionButton] = []
var model_choice: OptionButton
var sliders: Array[HSlider] = []
var actor: Dictionary = {}

var _class_id := 0
var _heading: Label
var _row: BoxContainer
var _portrait: PanelContainer
var _stage: Control
var _portrait_name: Label
var _portrait_class: Label
var _portrait_light: GradientTexture2D
var _viewport: SubViewport
var _turn: HSlider
var _pages: TabContainer
var _section_picker: OptionButton
var _grids: Array[GridContainer] = []


func _ready() -> void:
	title = "Create Character"
	transient = true
	unresizable = true
	wrap_controls = false
	theme = build_theme()
	get_tree().root.size_changed.connect(fit_to_viewport)
	size_changed.connect(adapt_layout)
	close_requested.connect(dismiss)

	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", Style.flat_style(Color("#161310"), EDGE, 1, 9, 12))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	_heading = caption(outer, title, 28)
	var serif := SystemFont.new()
	serif.font_names = ["Georgia", "Noto Serif", "serif"]
	_heading.add_theme_font_override("font", serif)
	outer.add_child(HSeparator.new())

	_row = BoxContainer.new()
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("separation", 14)
	outer.add_child(_row)
	build_portrait()
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.size_flags_stretch_ratio = 1.4
	_row.add_child(fields)
	_section_picker = OptionButton.new()
	_section_picker.name = "CharacterSectionPicker"
	_section_picker.tooltip_text = "Character creation section"
	_section_picker.item_selected.connect(func(index): _pages.current_tab = index)
	fields.add_child(_section_picker)
	_pages = TabContainer.new()
	_pages.name = "CharacterCreationTabs"
	_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pages.tab_changed.connect(func(index): _section_picker.select(index))
	fields.add_child(_pages)
	build_details(add_page("Details"))
	build_appearance(add_page("Appearance"))
	build_proportions(add_page("Proportions"))
	_section_picker.select(0)
	outer.add_child(HSeparator.new())
	build_actions(outer)
	adapt_layout()
	update_preview()
	hide()


func build_theme() -> Theme:
	var palette := Style.make_theme()
	palette.set_stylebox("panel", "TabContainer", Style.flat_style(PANEL, EDGE, 1, 5, 7))
	for type in ["TabContainer", "TabBar"]:
		palette.set_stylebox("tab_selected", type, Style.flat_style(Color("#392921"), BRASS, 1, 5, 6))
		palette.set_stylebox("tab_unselected", type, Style.flat_style(Color("#211a15"), EDGE, 1, 5, 6))
		palette.set_stylebox("tab_hovered", type, Style.flat_style(Color("#392921"), EDGE, 1, 5, 6))
	for type in ["Button", "OptionButton", "LineEdit"]:
		palette.set_stylebox("normal", type, Style.flat_style(Color("#292017"), EDGE, 1, 5, 5))
	palette.set_stylebox("focus", "LineEdit", Style.flat_style(Color("#382820"), BRASS, 1, 5, 5))
	palette.set_stylebox("normal", "PrimaryButton", Style.flat_style(BRASS, BRASS, 1, 5, 5))
	palette.set_stylebox("hover", "PrimaryButton", Style.flat_style(Color("#f0c99a"), BRASS, 1, 5, 5))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		palette.set_color(state, "PrimaryButton", Color("#24170d"))
	return palette


func build_portrait() -> void:
	_portrait = PanelContainer.new()
	_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_portrait)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_portrait.add_child(column)
	_stage = Control.new()
	_stage.name = "CharacterPortrait"
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	column.add_child(_stage)
	var backdrop := TextureRect.new()
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_light = GradientTexture2D.new()
	_portrait_light.gradient = Gradient.new()
	_portrait_light.fill = GradientTexture2D.FILL_RADIAL
	_portrait_light.fill_from = Vector2(.5, .7)
	_portrait_light.fill_to = Vector2(.02, .14)
	backdrop.texture = _portrait_light
	_stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var view := SubViewportContainer.new()
	view.stretch = true
	_stage.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	view.add_child(_viewport)
	actor = Avatar.build(_viewport)
	actor.model.rotation.y = deg_to_rad(22.0)
	var camera := Camera3D.new()
	_viewport.add_child(camera)
	camera.position = Vector3(0, 1.5, 3.6)
	camera.look_at(Vector3(0, .9, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.15
	camera.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -30, 0)
	light.light_energy = 1.3
	_viewport.add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#bcc9b2")
	environment.environment.ambient_light_energy = .7
	_viewport.add_child(environment)

	caption(column, "Rotate preview", 13, Style.MUTED)
	_turn = HSlider.new()
	_turn.min_value = -180
	_turn.max_value = 180
	_turn.value = 22
	_turn.tooltip_text = "Rotate preview"
	_turn.value_changed.connect(func(value): actor.model.rotation.y = deg_to_rad(value))
	column.add_child(_turn)
	column.add_child(HSeparator.new())
	_portrait_name = caption(column, "", 23)
	_portrait_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_portrait_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_portrait_class = caption(column, "", 14)


func add_page(page_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = page_name
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_section_picker.add_item(page_name)
	_pages.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	return content


func build_details(page: VBoxContainer) -> void:
	caption(page, "Character name", 15)
	name_field = LineEdit.new()
	name_field.max_length = 24
	name_field.placeholder_text = "Name your traveler"
	name_field.custom_minimum_size.y = 35
	page.add_child(name_field)
	class_label = caption(page, "Starting class", 16)
	var choices := HFlowContainer.new()
	page.add_child(choices)
	class_buttons.resize(Classes.DEFINITIONS.size())
	for class_id in [0, 2, 1, 3, 4]:
		var class_name_text: String = Classes.DEFINITIONS[class_id].name
		var palette: Dictionary = GateArt.PALETTES[class_name_text.to_lower()]
		var choice := Button.new()
		choice.text = class_name_text
		choice.toggle_mode = true
		choice.custom_minimum_size.y = 34
		choice.add_theme_stylebox_override("normal", Style.flat_style(Color("#292017"), palette.line, 1, 5, 5))
		choice.add_theme_stylebox_override("pressed", Style.flat_style(palette.selected, palette.accent, 1, 5, 5))
		choice.add_theme_color_override("font_color", readable_accent(palette))
		choice.add_theme_color_override("font_pressed_color", palette.ink)
		choice.pressed.connect(func(): select_class(class_id))
		choices.add_child(choice)
		class_buttons[class_id] = choice
	description = caption(page, "", 14, Style.INK)
	name_field.text_changed.connect(func(_text): update_name())


func build_appearance(page: VBoxContainer) -> void:
	options.resize(Appearance.LABELS.size())
	caption(page, "Hair and hood", 18)
	var hair := field_grid(page)
	for index in [3, 5]:
		add_option(hair, index)
	caption(page, "Color and gear", 18)
	var gear := field_grid(page)
	for index in [0, 1, 4, 2, 6, 7, 8]:
		add_option(gear, index)


func add_option(grid: GridContainer, index: int) -> void:
	options[index] = dropdown(grid, Appearance.LABELS[index], Appearance.OPTIONS[index])
	options[index].tooltip_text = Appearance.TOOLTIPS[index]


func dropdown(parent: Control, label: String, choices: Array) -> OptionButton:
	var field := VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(field)
	caption(field, label, 14)
	var choice := OptionButton.new()
	choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	choice.custom_minimum_size.y = 33
	field.add_child(choice)
	for value in choices:
		choice.add_item(value)
	choice.item_selected.connect(func(_index): update_preview())
	return choice


func build_proportions(page: VBoxContainer) -> void:
	var grid := field_grid(page)
	model_choice = dropdown(grid, "Body", ["Male", "Female"])
	for slider_title: String in Appearance.SLIDERS:
		var field := VBoxContainer.new()
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(field)
		var label := caption(field, slider_title + " · 50", 14)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = 50
		slider.custom_minimum_size = Vector2(70, 22)
		field.add_child(slider)
		slider.value_changed.connect(func(value):
			label.text = "%s · %d" % [slider_title, int(value)]
			update_preview())
		sliders.append(slider)
	var reset := Style.button(page, "Reset proportions", func():
		for slider in sliders:
			slider.value = 50)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func field_grid(parent: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	_grids.append(grid)
	return grid


func caption(parent: Control, value: String, font_size: int, color := Style.INK) -> Label:
	var text := Style.label(parent, font_size, color)
	text.text = value
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return text


func build_actions(parent: Control) -> void:
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	parent.add_child(actions)
	var cancel := Style.button(actions, "Cancel", dismiss)
	cancel.custom_minimum_size = Vector2(94, 38)
	create_button = Style.button(actions, "Create Character", confirmed.emit)
	create_button.custom_minimum_size = Vector2(157, 38)
	create_button.theme_type_variation = &"PrimaryButton"
	confirmed.connect(func():
		if close_on_submit:
			dismiss()
		submitted.emit(name_field.text, _class_id, appearance()))


func select_class(class_id: int) -> void:
	_class_id = clampi(class_id, 0, Classes.DEFINITIONS.size() - 1)
	for index in class_buttons.size():
		class_buttons[index].set_pressed_no_signal(index == _class_id)
	var definition: Dictionary = Classes.DEFINITIONS[_class_id]
	var palette: Dictionary = GateArt.PALETTES[definition.name.to_lower()]
	_portrait.add_theme_stylebox_override("panel", Style.flat_style(Color("#201914"), palette.line, 1, 7, 7))
	_portrait_light.gradient.set_color(0, palette.selected)
	_portrait_light.gradient.set_color(1, Color("#181511"))
	_portrait_class.text = definition.name
	_portrait_class.add_theme_color_override("font_color", readable_accent(palette))
	description.text = definition.description + "\nYou can freely switch classes in the Garden at the Heart or Wilds Gate."


func readable_accent(palette: Dictionary) -> Color:
	var color: Color = palette.accent
	return color.lerp(Color("#f7e0b6"), .62) if color.get_luminance() < .42 else color


func update_name() -> void:
	var cleaned := Profile.clean_name(name_field.text)
	_portrait_name.text = "Your traveler" if cleaned.is_empty() else cleaned
	create_button.disabled = cleaned.is_empty()


func dismiss() -> void:
	hide()
	exclusive = false


func get_ok_button() -> Button:
	return create_button


func appearance() -> Array:
	var values: Array = Appearance.DEFAULT.duplicate()
	for index in options.size():
		values[Appearance.option_field(index)] = options[index].selected
	values[5] = model_choice.selected
	for index in sliders.size():
		values[index + 6] = int(sliders[index].value)
	return values


func update_preview() -> void:
	if not actor.is_empty() and model_choice != null and sliders.size() == Appearance.SLIDERS.size():
		Appearance.apply(actor, appearance())


func _process(delta: float) -> void:
	if visible and not actor.is_empty():
		actor.phase += delta * 3.0
		Avatar.animate(actor, false, 0.0, "", {}, delta)


func begin(profile: Dictionary = {}) -> void:
	var editing := not profile.is_empty()
	title = "Customize Character" if editing else "Create Character"
	_heading.text = title
	class_label.text = "Current class" if editing else "Starting class"
	create_button.text = "Save Character" if editing else "Create Character"
	_pages.current_tab = 0
	name_field.text = profile.get("name", "")
	select_class(int(profile.get("active_class", 0)))
	var look := Appearance.normalize(profile.get("appearance", []))
	for index in options.size():
		options[index].select(look[Appearance.option_field(index)])
	model_choice.select(look[5])
	for index in sliders.size():
		sliders[index].value = look[index + 6]
	_turn.value = 22
	update_preview()
	update_name()
	exclusive = true
	var target := Style.dialog_bounds(self, PREFERRED_SIZE)
	min_size = Vector2i(390, 285).min(target)
	popup_centered(target)
	name_field.grab_focus()


func adapt_layout() -> void:
	if not is_instance_valid(_portrait):
		return
	var compact := size.x < 650
	_section_picker.visible = compact
	_pages.tabs_visible = not compact
	_portrait.custom_minimum_size.x = 128 if compact else 225
	_stage.custom_minimum_size.y = 85 if size.y < 430 else 190
	_heading.visible = size.y >= 390
	for grid in _grids:
		grid.columns = 1 if compact else 2


func fit_to_viewport() -> void:
	if visible:
		var target := Style.dialog_bounds(self, PREFERRED_SIZE)
		min_size = Vector2i(390, 285).min(target)
		popup_centered(target)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		dismiss()
		set_input_as_handled()
