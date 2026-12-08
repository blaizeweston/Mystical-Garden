extends VBoxContainer

const AffinityBuild = preload("res://affinity_build.gd")
const Seeds = preload("res://seed_catalog.gd")
const Growth = preload("res://cultivation_growth.gd")
const Style = preload("res://root_ui.gd")
const StructureArt = preload("res://assets/structures/structure_art.gd")
const INK := Color("#f1e6e3")
const MUTED := Color("#c6b2c2")
const LILAC := Color("#dfbfe6")
const PLUM := Color("#302332")
const BORDER := Color("#6b526a")

signal requested(command: String, data: Dictionary)

var selection_enabled := true
var slot := -1
var selected := -1
var counts: Array = []
var communal: Array = []
var source := ""
var grid: GridContainer
var details: Label
var confirm: Button
var close: Button
var title: Label
var columns: BoxContainer
var shelf: VBoxContainer
var stock_scroll: ScrollContainer
var empty_stock: Label
var bed_label: Label
var bed_art: PanelContainer
var bed_preview: TextureRect
var seed_icon: TextureRect
var seed_name: Label
var rarity: Label
var shared_button: Button
var personal_button: Button
var seed_group := ButtonGroup.new()

func _ready() -> void:
	theme = _shelf_theme()
	add_theme_constant_override("separation", 10)
	var heading := HBoxContainer.new()
	add_child(heading)
	title = Style.label(heading, 29, INK)
	title.text = "Plant a seed"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_serif(title)
	bed_label = Style.label(heading, 14, LILAC)
	columns = BoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	add_child(columns)
	_build_shelf()
	_build_details()
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	add_child(footer)
	close = Style.button(footer, "Cancel · Esc", func() -> void: requested.emit("close", {}))
	confirm = Style.button(footer, "Plant", _submit)
	confirm.theme_type_variation = &"PlantSeedButton"
	confirm.disabled = true
	get_tree().root.size_changed.connect(_adapt_to_viewport)
	visibility_changed.connect(_adapt_to_viewport)
	_adapt_to_viewport()

func _build_shelf() -> void:
	shelf = VBoxContainer.new()
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf.size_flags_stretch_ratio = 1.45
	columns.add_child(shelf)
	var heading := Style.label(shelf, 20, INK)
	heading.text = "Seeds"
	_set_serif(heading)
	empty_stock = Style.label(shelf, 15, MUTED)
	empty_stock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_stock.text = "No seeds available. Bring home a seed from the Wilds or identify a mystery seed at the Altar."
	stock_scroll = ScrollContainer.new()
	stock_scroll.follow_focus = true
	stock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf.add_child(stock_scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	stock_scroll.add_child(grid)

func _build_details() -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Style.flat_style(PLUM, BORDER, 1, 7, 8))
	columns.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	bed_art = PanelContainer.new()
	bed_art.add_theme_stylebox_override("panel", Style.flat_style(Color("#231b28"), BORDER, 1, 5, 0))
	body.add_child(bed_art)
	bed_preview = TextureRect.new()
	bed_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bed_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bed_preview.custom_minimum_size.y = 81
	bed_art.add_child(bed_preview)

	var selection_heading := HBoxContainer.new()
	selection_heading.add_theme_constant_override("separation", 7)
	body.add_child(selection_heading)
	seed_icon = TextureRect.new()
	seed_icon.custom_minimum_size = Vector2(41, 41)
	seed_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seed_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	selection_heading.add_child(seed_icon)
	var name_block := VBoxContainer.new()
	name_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_heading.add_child(name_block)
	seed_name = Style.label(name_block, 22, INK)
	seed_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_serif(seed_name)
	rarity = Style.label(name_block, 13, MUTED)
	details = Style.label(body, 14, LILAC)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var from := Style.label(body, 13, MUTED)
	from.text = "Use a seed from"
	var source_buttons := HBoxContainer.new()
	source_buttons.add_theme_constant_override("separation", 6)
	body.add_child(source_buttons)
	var group := ButtonGroup.new()
	shared_button = Style.button(source_buttons, "", _select_source.bind("shared"))
	personal_button = Style.button(source_buttons, "", _select_source.bind("stash"))
	for button in [shared_button, personal_button]:
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 13)

func begin(bed: int, stock: Array, shared: Array = []) -> void:
	slot = bed
	counts = stock.duplicate()
	communal = shared.duplicate()
	if communal.size() != counts.size():
		communal = Seeds.counts()
	selected = -1
	source = ""
	bed_label.text = "Cultivation Bed %d · Empty" % (slot + 1)
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for species in mini(counts.size(), Seeds.DEFINITIONS.size()):
		if int(counts[species]) + int(communal[species]) > 0:
			_add_seed(species)
	stock_scroll.scroll_vertical = 0
	var has_seeds := grid.get_child_count() > 0
	stock_scroll.visible = has_seeds
	empty_stock.visible = not has_seeds
	_refresh_selection()
	_adapt_to_viewport()

func _add_seed(species: int) -> void:
	var record: Dictionary = Seeds.DEFINITIONS[species]
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = seed_group
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(100, 94)
	button.tooltip_text = "%s · %s\n%s" % [record.name, record.rarity, AffinityBuild.planting_description(species).get_slice("\nSupporting affinities", 0)]
	button.pressed.connect(_select_seed.bind(species))
	button.disabled = not selection_enabled
	grid.add_child(button)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 2)
	button.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var icon := TextureRect.new()
	icon.texture = _seed_texture(species)
	icon.custom_minimum_size.y = 48
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(icon)
	var caption := Style.label(content, 14, INK)
	caption.text = record.name
	var in_stock := Style.label(content, 11, MUTED)
	in_stock.text = "Shared %d · Personal %d" % [communal[species], counts[species]]
	for line in [caption, in_stock]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _select_seed(species: int) -> void:
	if not selection_enabled:
		return
	selected = species
	source = "shared" if int(communal[species]) > 0 else "stash"
	_refresh_selection()

func _select_source(value: String) -> void:
	if not selection_enabled or _available_from(value) <= 0:
		return
	source = value
	_refresh_sources()

func _available_from(value: String) -> int:
	if selected < 0:
		return 0
	return int(communal[selected]) if value == "shared" else int(counts[selected])

func _refresh_selection() -> void:
	seed_icon.visible = selected >= 0
	rarity.visible = selected >= 0
	if selected >= 0:
		var record: Dictionary = Seeds.DEFINITIONS[selected]
		var seconds := float(record.grow_seconds)
		seed_icon.texture = _seed_texture(selected)
		seed_name.text = record.name
		rarity.text = record.rarity
		details.text = "Base growth  %s\nWhile in the Wilds  %s" % [Growth.time_text(seconds), Growth.time_text(seconds / Growth.WILDS_RATE)]
		details.tooltip_text = AffinityBuild.planting_description(selected).get_slice("\nSupporting affinities", 0)
	else:
		seed_icon.texture = null
		seed_name.text = "Choose a seed" if grid.get_child_count() > 0 else "Empty bed"
		details.text = ""
		details.tooltip_text = ""
	details.visible = selected >= 0
	confirm.text = "Plant %s" % seed_name.text if selected >= 0 else "Plant"
	_refresh_sources()

func _refresh_sources() -> void:
	var shared := _available_from("shared")
	var personal := _available_from("stash")
	shared_button.text = "Shared Garden\n%d available" % shared
	personal_button.text = "Personal stash\n%d available" % personal
	shared_button.disabled = not selection_enabled or shared == 0
	personal_button.disabled = not selection_enabled or personal == 0
	shared_button.set_pressed_no_signal(source == "shared")
	personal_button.set_pressed_no_signal(source == "stash")
	confirm.disabled = not selection_enabled or source.is_empty() or _available_from(source) <= 0

func _submit() -> void:
	if not confirm.disabled:
		requested.emit("garden_action", {"action": "plant_at_%d_%d_%s" % [slot, selected, source]})

func set_selection_enabled(allowed: bool) -> void:
	if selection_enabled == allowed:
		return
	selection_enabled = allowed
	for button: Button in grid.get_children():
		button.disabled = not allowed
	_refresh_sources()

func _adapt_to_viewport() -> void:
	var root := get_tree().root
	var compact := root.size.x < 650 or root.get_visible_rect().size.x < 790
	custom_minimum_size.x = minf(700.0 if compact else 800.0, root.get_visible_rect().size.x - 70.0)
	columns.vertical = compact
	stock_scroll.custom_minimum_size.y = 207 if compact else 259
	bed_art.visible = not compact
	if not compact and is_visible_in_tree() and DisplayServer.get_name() != "headless" and bed_preview.texture == null:
		_make_bed_preview()

func _make_bed_preview() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(280, 136)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	bed_preview.add_child(viewport)
	var model := Node3D.new()
	viewport.add_child(model)
	StructureArt.mount(model, "bed")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(3.2, 2.8, 4.1)
	camera.size = 2.8
	viewport.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -30, 0)
	light.light_energy = 1.45
	viewport.add_child(light)
	var ambient := WorldEnvironment.new()
	ambient.environment = Environment.new()
	ambient.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color = Color("#ecd7bd")
	ambient.environment.ambient_light_energy = 0.65
	viewport.add_child(ambient)
	bed_preview.texture = viewport.get_texture()

func _seed_texture(species: int) -> Texture2D:
	return load("res://assets/ui/seeds/%s.png" % Seeds.DEFINITIONS[species].id)

func _set_serif(label: Label) -> void:
	var serif := SystemFont.new()
	serif.font_names = ["Georgia", "Noto Serif", "serif"]
	label.add_theme_font_override("font", serif)

func _shelf_theme() -> Theme:
	var palette := Style.make_theme()
	var active := Style.flat_style(Color("#513b54"), LILAC, 1, 6, 6)
	palette.set_stylebox("normal", "Button", Style.flat_style(PLUM, BORDER, 1, 6, 6))
	palette.set_stylebox("hover", "Button", active)
	palette.set_stylebox("pressed", "Button", active)
	palette.set_stylebox("hover_pressed", "Button", active)
	palette.set_stylebox("disabled", "Button", Style.flat_style(Color("#29212b"), BORDER, 1, 6, 6))
	palette.set_color("font_color", "Button", INK)
	palette.set_color("font_pressed_color", "Button", LILAC)
	palette.set_color("font_disabled_color", "Button", MUTED)
	palette.set_type_variation("PlantSeedButton", "Button")
	palette.set_stylebox("normal", "PlantSeedButton", Style.flat_style(Color("#c39ac5"), LILAC, 1, 6, 6))
	palette.set_stylebox("hover", "PlantSeedButton", Style.flat_style(LILAC, INK, 1, 6, 6))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		palette.set_color(state, "PlantSeedButton", Color("#281b2b"))
	return palette
