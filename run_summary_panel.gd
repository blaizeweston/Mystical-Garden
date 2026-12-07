extends PanelContainer
## Live presentation of detached build facts and grouped expedition upgrades.

const Settings = preload("res://app_settings.gd")
const UI = preload("res://root_ui.gd")
const BuildView = preload("res://ui/gameplay/player_build_projection.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Classes = preload("res://class_catalog.gd")
const PRIMARY_STATS := {"Damage":"Basic damage","Attack speed":"Attack speed","Reach":"Reach","Max HP":"Max health"}
signal refresh_requested
signal requested(command: String, data: Dictionary)

var heading: Label
var class_label: Label
var weapon_name: Label
var weapon_art: TextureRect
var hero: PanelContainer
var tabs: TabContainer
var primary_stats: GridContainer
var totals: GridContainer
var equipped_effects: VBoxContainer
var bonuses: Label
var grouped_cards: VBoxContainer
var empty_cards: Label
var waiting: Label
var close_button: Button
var shown: Dictionary = {}
var palette: Dictionary
var next_refresh := 0
var _shown_class := -1
var _shown_weapon := -1
var _shown_equipment: Array = []


func opened() -> void:
	refresh()
	if tabs.visible:
		tabs.get_tab_bar().grab_focus()
	else:
		close_button.grab_focus()


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	box.add_child(header)
	heading = _label(header,"Expedition Summary",27)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button = UI.button(header,"Close",func(): requested.emit("close",{}))
	_build_hero(box)

	waiting = _label(box,"Waiting for expedition details…",14,"GateMuted")
	waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	box.add_child(tabs)
	tabs.hide()
	_build_combat(_page("Combat"))
	_build_effects(_page("Active effects"))
	_build_upgrades(_page("Upgrades"))
	_apply_palette(0)
	get_viewport().size_changed.connect(fit)
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))
	fit()
	set_process(false)


func _build_hero(parent: VBoxContainer) -> void:
	hero = PanelContainer.new()
	hero.theme_type_variation = &"SummaryHero"
	parent.add_child(hero)
	var row := HBoxContainer.new()
	hero.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(left)
	class_label = _label(left,"",14,"SummaryAccent")
	weapon_name = _label(left,"",25)
	weapon_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_art = TextureRect.new()
	weapon_art.custom_minimum_size = Vector2(156,98)
	weapon_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(weapon_art)
	hero.hide()


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",8)
	scroll.add_child(content)
	return content


func _build_combat(page: VBoxContainer) -> void:
	primary_stats = _grid(page,10)
	primary_stats.add_theme_constant_override("v_separation",8)
	totals = _grid(page,14)


func _build_effects(page: VBoxContainer) -> void:
	equipped_effects = VBoxContainer.new()
	equipped_effects.add_theme_constant_override("separation",8)
	page.add_child(equipped_effects)
	bonuses = _label(page,"No active effects.",14)
	bonuses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_upgrades(page: VBoxContainer) -> void:
	empty_cards = _label(page,"No upgrades acquired yet.",14,"GateMuted")
	empty_cards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grouped_cards = VBoxContainer.new()
	grouped_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grouped_cards.add_theme_constant_override("separation",7)
	page.add_child(grouped_cards)


func _grid(parent: Control, horizontal_gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation",5)
	grid.add_theme_constant_override("h_separation",horizontal_gap)
	parent.add_child(grid)
	return grid


func _apply_palette(class_id: int) -> void:
	palette = GateArt.PALETTES[Classes.DEFINITIONS[class_id].id]
	var colors := GateArt.make_theme(palette)
	colors.set_type_variation(&"SummaryAccent",&"Label")
	colors.set_color("font_color","SummaryAccent",palette.accent)
	colors.set_type_variation(&"SummaryHero",&"PanelContainer")
	colors.set_stylebox("panel","SummaryHero",_surface(palette.surface,palette.line,10))
	colors.set_type_variation(&"SummaryStat",&"PanelContainer")
	colors.set_stylebox("panel","SummaryStat",_surface(palette.surface,palette.line,8))
	colors.set_type_variation(&"SummaryUpgrade",&"Button")
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var fill: Color = palette.surface if state=="normal" else palette.selected
		var edge: Color = palette.line if state=="normal" else palette.accent
		colors.set_stylebox(state,"SummaryUpgrade",_surface(fill,edge,2))
	for state in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_hover_pressed_color","icon_focus_color"]:
		colors.set_color(state,"SummaryUpgrade",palette.accent)
	theme = colors
	add_theme_stylebox_override("panel",GateArt.panel_style(palette))
	weapon_art.self_modulate = palette.metal


func _surface(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var surface := UI.flat_style(fill,border,1,6,padding)
	surface.shadow_size = 0
	return surface


func _label(parent: Control, text: String, font_size: int, variation := "") -> Label:
	var label := UI.WrappedTooltipLabel.new()
	label.text = text
	label.add_theme_font_size_override("font_size",font_size)
	if not variation.is_empty(): label.theme_type_variation = StringName(variation)
	parent.add_child(label)
	return label


func fit() -> void:
	var room := get_viewport_rect().size - Vector2(36,36)
	custom_minimum_size = Vector2(640,515).min(room.max(Vector2.ZERO))


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= next_refresh: refresh()


func refresh() -> void:
	next_refresh = Time.get_ticks_msec() + 200
	refresh_requested.emit()


func present(facts: Dictionary) -> void:
	facts = facts.duplicate(true)
	if not facts.get("active",false):
		if is_visible_in_tree(): requested.emit("close",{})
		return
	var shortcut := Settings.hint("run_summary")
	close_button.text = "Close" if shortcut == "Unbound" else "Close · " + shortcut
	var stats: Dictionary = facts.get("stats",{})
	var view := BuildView.summary(facts)
	waiting.visible = view.is_empty()
	tabs.visible = not view.is_empty()
	hero.visible = not stats.is_empty()
	if hero.visible:
		_present_weapon(int(facts.class_id),int(facts.weapon_kind),str(stats.get("name","")))
	if view.get("totals",[]) != shown.get("totals",[]): _present_combat(view.get("totals",[]))
	_present_effects(view.get("effects",[]),view.get("bonuses",""))
	var rows: Array = view.get("cards",[])
	if rows != shown.get("cards",[]):
		_clear(grouped_cards)
		for card: Dictionary in rows: add_grouped_card(card)
	empty_cards.visible = rows.is_empty()
	shown = view


func _present_weapon(class_id: int, weapon_id: int, name_text: String) -> void:
	var definition: Dictionary = Classes.DEFINITIONS[class_id]
	var weapon: Dictionary = definition.weapons[weapon_id]
	if _shown_class != class_id:
		_apply_palette(class_id)
		class_label.text = definition.name
	if _shown_class != class_id or _shown_weapon != weapon_id:
		weapon_art.texture = GateArt.weapon_texture(str(weapon.visual))
		_shown_class = class_id
		_shown_weapon = weapon_id
	weapon_name.text = str(weapon.name) if name_text.is_empty() else name_text


func _present_combat(rows: Array) -> void:
	_clear(primary_stats)
	_clear(totals)
	for key: String in PRIMARY_STATS:
		for row: Array in rows:
			if row[0] == key: _stat_tile(row)
	for row: Array in rows:
		if PRIMARY_STATS.has(row[0]): continue
		var name := _label(totals,str(row[0]),14,"GateMuted")
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var value := _label(totals,str(row[1]),14)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if row.size() > 2:
			_explain(name,row[2])
			_explain(value,row[2])


func _stat_tile(row: Array) -> void:
	var tile := PanelContainer.new()
	tile.theme_type_variation = &"SummaryStat"
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary_stats.add_child(tile)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",3)
	tile.add_child(box)
	var name := _label(box,str(PRIMARY_STATS[row[0]]),13,"GateMuted")
	var value := _label(box,str(row[1]),20,"SummaryAccent")
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if row.size() > 2:
		_explain(name,row[2])
		_explain(value,row[2])


func _explain(label: Label, detail: String) -> void:
	label.tooltip_text = detail
	label.mouse_filter = Control.MOUSE_FILTER_PASS


func _present_effects(equipment: Array, effect_text: String) -> void:
	if equipment != _shown_equipment:
		_clear(equipped_effects)
		for row: Array in equipment:
			var tile := PanelContainer.new()
			tile.theme_type_variation = &"SummaryStat"
			equipped_effects.add_child(tile)
			var text := VBoxContainer.new()
			tile.add_child(text)
			var name := _label(text,"%s · %s" % [row[0],row[1]],16,"SummaryAccent")
			name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var detail := _label(text,str(row[2]),13,"GateMuted")
			detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_shown_equipment = equipment
	equipped_effects.visible = not equipment.is_empty()
	bonuses.visible = equipment.is_empty() or not effect_text.is_empty()
	bonuses.text = "No active effects." if effect_text.is_empty() else effect_text


func add_grouped_card(card: Dictionary) -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation",2)
	grouped_cards.add_child(group)
	var title := UI.WrappedTooltipButton.new()
	title.text = card.title
	title.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.toggle_mode = true
	title.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.icon = get_theme_icon("arrow_collapsed","Tree")
	title.tooltip_text = card.tooltip
	title.clip_contents = true
	title.theme_type_variation = &"SummaryUpgrade"
	title.add_theme_font_size_override("font_size",12)
	group.add_child(title)
	var summary := _label(group,card.summary.replace("\n"," · "),13,"GateMuted")
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.add_theme_constant_override("line_spacing",0)
	_explain(summary,card.tooltip)
	var details := _label(group,card.tooltip,13)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_constant_override("line_spacing",0)
	details.hide()
	title.toggled.connect(func(expanded: bool):
		title.icon = get_theme_icon("arrow" if expanded else "arrow_collapsed","Tree")
		details.visible = expanded)


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
