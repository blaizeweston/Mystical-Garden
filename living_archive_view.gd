extends VBoxContainer
## Read-only station content. Both scopes use the existing host-supplied records.

const Records = preload("res://living_archive.gd")
const Format = preload("res://ui/gameplay/expedition_summary.gd")
const Campaign = preload("res://campaign.gd")
const Style = preload("res://root_ui.gd")
const CATEGORIES := ["Botanical", "Expeditions", "Combat", "Garden Development"]
const ACCENTS := [Color("#d5a6d8"), Color("#e8b88b"), Color("#e5a196"), Color("#e4c680")]
const WASHES := [Color("#342536"), Color("#3a2a20"), Color("#382623"), Color("#3a3020")]
const INK := Color("#f6ebd3")
const MUTED := Color("#c5b39e")
const RIM := Color("#594331")
const SURFACE := Color("#221a14")

var scope := TabBar.new()
var categories := TabBar.new()
var scroll := ScrollContainer.new()
var body := BoxContainer.new()
var featured := PanelContainer.new()
var grid := GridContainer.new()
var facts := {}

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	for label_text in ["The Garden", "My Character"]:
		scope.add_tab(label_text)
	for label_text in CATEGORIES:
		categories.add_tab(label_text)
	for bar in [scope, categories]:
		add_child(bar)
		bar.focus_mode = Control.FOCUS_ALL
		bar.add_theme_font_size_override("font_size", 16)
		bar.add_theme_stylebox_override("tab_unselected", Style.flat_style(SURFACE, RIM, 1, 5, 7))
		bar.add_theme_stylebox_override("tab_hovered", Style.flat_style(Color("#392a1e"), RIM, 1, 5, 7))
		bar.add_theme_color_override("font_unselected_color", INK)
		bar.tab_changed.connect(_tab_changed)
	scope.add_theme_stylebox_override("tab_selected", Style.flat_style(Color("#4c3929"), Color("#997348"), 1, 5, 7))
	scope.add_theme_color_override("font_selected_color", Color("#ffe2b6"))
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.gui_input.connect(_scroll_input)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	featured.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	featured.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	featured.size_flags_stretch_ratio = 1.0
	body.add_child(featured)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_stretch_ratio = 1.65
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	add_child(_label("Activity totals start with the Living Archive update.", MUTED, 13))
	get_window().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var viewport_size := get_viewport_rect().size
	var window_width := get_window().size.x
	var compact := window_width < 700 or viewport_size.x < 740
	body.vertical = compact
	grid.columns = 2 if not compact and window_width >= 1000 else 1
	scroll.custom_minimum_size = Vector2(700 if compact else 825, 335).min(viewport_size * Vector2(0.78, 0.47))

func _tab_changed(_index: int) -> void:
	scroll.scroll_vertical = 0
	_draw_cards()

func _scroll_input(event: InputEvent) -> void:
	if not scroll.has_focus():
		return
	var direction := int(event.is_action_pressed("ui_down", true)) - int(event.is_action_pressed("ui_up", true))
	if direction == 0:
		return
	var previous := scroll.scroll_vertical
	scroll.scroll_vertical += direction * 36
	if scroll.scroll_vertical != previous:
		scroll.accept_event()

func open() -> void:
	facts = {}
	scope.current_tab = 0
	categories.current_tab = 0
	scroll.scroll_vertical = 0
	_fit()
	_draw_cards()
	scope.grab_focus.call_deferred()

func present(data: Dictionary) -> void:
	if facts == data:
		return
	facts = data
	_draw_cards()

func _label(text: String, color: Color, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _value_text(value: Variant) -> String:
	if value is Array:
		return "%s / %s" % [Format.number(value[0]), Format.number(value[1])]
	if value is float or value is int:
		return Format.number(value)
	return str(value)

func _duration(ms: int) -> String:
	var seconds := floori(ms / 1000.0)
	return "%dh %02dm %02ds" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]

func _group_rows(content: VBoxContainer, title: String, rows: Dictionary, accent: Color) -> void:
	content.add_child(_label(title, accent, 19))
	for caption: String in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		content.add_child(line)
		var label := _label(caption, MUTED)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		var value := _label(_value_text(rows[caption]), INK, 15)
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)

func _draw_cards() -> void:
	var category := categories.current_tab
	var accent: Color = ACCENTS[category]
	var wash: Color = WASHES[category]
	categories.add_theme_stylebox_override("tab_selected", Style.flat_style(wash, accent, 1, 5, 7))
	categories.add_theme_color_override("font_selected_color", accent)
	for holder in [featured, grid]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	featured.add_theme_stylebox_override("panel", Style.flat_style(wash, accent.darkened(0.42), 1, 8, 13))
	var groups: Dictionary = _record_groups()
	grid.visible = groups.size() > 1
	var lead := VBoxContainer.new()
	lead.add_theme_constant_override("separation", 8)
	featured.add_child(lead)
	if groups.is_empty():
		lead.add_child(_label("Reading Archive records…", MUTED))
		return
	var first: String = groups.keys()[0]
	var related: Dictionary = groups[first]
	var headline: String = related.keys()[0]
	var amount := _label(_value_text(related[headline]), accent, 36)
	lead.add_child(amount)
	lead.add_child(_label(headline, INK, 17))
	if related.size() > 1:
		lead.add_child(HSeparator.new())
		related.erase(headline)
		_group_rows(lead, first, related, accent)
	for title: String in groups:
		if title == first:
			continue
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_theme_stylebox_override("panel", Style.flat_style(SURFACE, RIM, 1, 8, 11))
		grid.add_child(card)
		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation", 7)
		card.add_child(content)
		_group_rows(content, title, groups[title], accent)

func _record_groups() -> Dictionary:
	if facts.is_empty():
		return {}
	var shared := scope.current_tab == 0
	var row: Dictionary = facts.garden if shared else facts.personal
	var current: Dictionary = facts.current
	match categories.current_tab:
		0: return _botanical(shared, row, current)
		1: return _expeditions(shared, row, current)
		2: return _combat(shared, row)
		_: return _development(shared, row, current)

func _botanical(shared: bool, row: Dictionary, current: Dictionary) -> Dictionary:
	var groups := {}
	if shared:
		var discoveries := {
			"Species discovered": current.species,
			"Current seed recipes": current.recipes.seed,
			"Material synthesis recipes": current.recipes.synthesis,
			"Refinement recipes": current.recipes.refinement,
		}
		if current.retired:
			discoveries["Retired seed recipes recorded"] = current.retired
		groups["Discoveries"] = discoveries
	groups["Cultivation"] = {
		"Mature plants harvested": row.get("plants", 0),
		"Seed harvests": row.get("seed_harvests", 0),
		"Seeds propagated": row.get("seeds", 0),
		"Successful seed combinations": row.get("crosses", 0),
	}
	groups["Parts and specimens"] = {
		"Ordinary parts harvested": row.get("parts", 0),
		"Refined parts harvested": row.get("refined", 0),
		"Party specimens harvested" if shared else "Wild specimens personally harvested": row.get("wild", 0),
	}
	return groups

func _expeditions(shared: bool, row: Dictionary, current: Dictionary) -> Dictionary:
	var deepest: int = row.get("deepest", 0)
	var reached: Variant = "At least " + Format.number(current.best_clear) if shared and current.best_clear > deepest else deepest
	var depth := {
		"Deepest encounter reached": reached,
		"Deepest encounter cleared": maxi(current.best_clear, row.get("cleared", 0)) if shared else row.get("cleared", 0),
		"Resource units secured by Returning Roots": row.get("roots", 0),
	}
	var participation := {
		"Recorded expeditions" if shared else "Recorded participations": row.get("runs", 0),
		"Expeditions with extraction" if shared else "Successful extractions": row.get("extracts", 0),
		"Abandoned participations": row.get("abandons", 0),
		"Total expedition time" if shared else "Total participation time": _duration(row.get("time_ms", 0)),
		"Longest expedition" if shared else "Longest participation": _duration(row.get("longest_ms", 0)),
	}
	var groups := {"Depth and return": depth, "Participation": participation}
	if shared:
		depth["Best extraction including historical runs"] = current.best_extraction
		participation["Party wipes"] = row.get("wipes", 0)
		participation["Combined character participation"] = _duration(row.get("participant_ms", 0))
		var guardians := {}
		for site in Campaign.BIOME_COUNT:
			guardians[Campaign.NAMES[site]] = "%d / %d%s" % [current.guardians[site], Campaign.MEMORY_REQUIREMENTS[site],
				" · Decoded" if current.decoded[site] else ""]
		groups["Guardian memories"] = guardians
	return groups

func _combat(shared: bool, row: Dictionary) -> Dictionary:
	var groups := {"Offense": {}, "Survival": {}}
	for key: String in Records.COMBAT:
		var label: String = "Damage prevented on party members" if key == "prevented" and shared else Format.LABELS[key]
		var group: Dictionary = groups.Offense if key in ["damage", "kills", "elites", "bosses"] else groups.Survival
		group[label] = row.get(key, 0)
	var effects := {}
	for effect: String in Records.AFFINITIES:
		if row.get(effect, 0) > 0:
			effects[effect + " damage"] = row[effect]
	if not effects.is_empty():
		groups["Affinities"] = effects
	return groups

func _development(shared: bool, row: Dictionary, current: Dictionary) -> Dictionary:
	var groups := {}
	if shared:
		groups["The Heart"] = {
			"Active research completed": current.research,
			"Lifetime Knowledge earned": current.knowledge,
			"Spendable Knowledge": current.available,
			"Heart development stage": current.stage,
		}
		groups["Grounds"] = {
			"Purchased frontiers": current.frontiers,
			"Reclaimed territory (cells)": current.land,
			"Owned planting beds": current.beds,
			"Owned cultivation structures": current.cultivation,
			"Placed structures": current.placed,
			"Stored structures": current.stored,
		}
	groups["Contributions"] = {
		"Growth Energy earned from contributions": row.get("energy", 0),
		"Structures constructed with payment": row.get("built", 0),
	}
	return groups
