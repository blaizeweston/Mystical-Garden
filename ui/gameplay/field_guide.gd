extends TabContainer
## Quick reference content draws from the active input map, independent of game state.
const Settings = preload("res://app_settings.gd")
const Style = preload("res://root_ui.gd")
const PAPER := Color("#f3e5d1")
const AMBER := Color("#deb580")
const LINE := Color("#765945")
var _bindings: Dictionary[HFlowContainer, Array] = {}
var _keycap := Style.flat_style(Color("#2a2021"), LINE, 1, 4, 4)


func _ready() -> void:
	add_theme_stylebox_override("panel", Style.flat_style(Color("#241b1c"), LINE, 1, 7, 14))
	add_theme_stylebox_override("tab_unselected", Style.flat_style(Color("#302427"), LINE, 1, 5, 8))
	add_theme_stylebox_override("tab_hovered", Style.flat_style(Color("#443033"), AMBER, 1, 5, 8))
	add_theme_stylebox_override("tab_selected", Style.flat_style(AMBER, AMBER, 1, 5, 8))
	add_theme_color_override("font_selected_color", Color("#261817"))
	add_theme_color_override("font_unselected_color", PAPER)
	add_theme_color_override("font_hovered_color", PAPER)
	_build_controls(_page("Controls"))
	_build_garden(_page("Garden"))
	_build_wilds(_page("Wilds"))
	refresh_bindings()


func _build_controls(body: VBoxContainer) -> void:
	_binding_row(body, "Move", ["up", "left", "down", "right"], 420)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	body.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	_binding_row(left, "Attack", ["attack"], 168)
	_binding_row(left, "Dodge", ["dodge"])
	_binding_row(right, "Interact", ["interact"])
	_binding_row(right, "Class skills", ["class_skill", "class_skill_two"])
	_binding_row(right, "Core skill", ["core_skill"])
	_divider(body)
	_add_label(body, "Additional Skills", AMBER, 18)
	_binding_row(body, "Upgrade Card skill 1", ["card_active_one"])
	_binding_row(body, "Upgrade Card skill 2", ["card_active_two"])
	_divider(body)
	_add_label(body, "Charge attacks", AMBER, 18)
	_add_label(body, "Hold attack to charge, then release. Press and hold again during recovery to charge as soon as the weapon is ready. Tap for quick attacks.")


func _build_garden(body: VBoxContainer) -> void:
	_binding_row(body, "Interact with the Heart, Altar, Wilds Gate or a bed", ["interact"])
	_add_label(body, "Interact at a bank to fill your vessel.")
	_divider(body)
	_binding_row(body, "Water a nearby growing plant", ["water_plant"])
	_binding_row(body, "Harvest seeds", ["flower"])
	_binding_row(body, "Inventory", ["pack_menu"])
	_binding_row(body, "Progression", ["progression"])


func _build_wilds(body: VBoxContainer) -> void:
	_binding_row(body, "Collect loot, use grafting altars or continue at a gate", ["interact"])
	_binding_row(body, "Protect loot in the safe pouch", ["pouch"])
	_add_label(body, "One stack survives defeat. Choose a stack in Inventory when carrying different items.")
	_divider(body)
	_binding_row(body, "Extract at every sixth cleared gate", ["extract"])
	_add_label(body, "In co-op, the expedition returns once all active travelers agree.")
	_divider(body)
	_binding_row(body, "Floor map", ["floor_map"])
	_binding_row(body, "Expedition summary", ["run_summary"])


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.follow_focus = true
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	return body


func _binding_row(body: VBoxContainer, caption: String, actions: Array, key_width := 138) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	var label := _add_label(row, caption)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var keys := HFlowContainer.new()
	keys.name = str(actions[0]).to_pascal_case() + "Keys"
	keys.custom_minimum_size.x = key_width
	keys.alignment = FlowContainer.ALIGNMENT_END
	keys.add_theme_constant_override("h_separation", 4)
	keys.add_theme_constant_override("v_separation", 3)
	row.add_child(keys)
	_bindings[keys] = actions


func _add_label(parent: Container, caption: String, color: Color = PAPER, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _divider(parent: Container) -> void:
	var line := HSeparator.new()
	var stroke := StyleBoxLine.new()
	stroke.color = LINE
	stroke.thickness = 1
	line.add_theme_stylebox_override("separator", stroke)
	line.add_theme_constant_override("separation", 8)
	parent.add_child(line)


func refresh_bindings() -> void:
	for keys in _bindings:
		for child in keys.get_children():
			keys.remove_child(child)
			child.queue_free()
		for action: String in _bindings[keys]:
			for caption in Settings.binding_hints(action):
				var key := _add_label(keys, caption, AMBER, 13)
				key.autowrap_mode = TextServer.AUTOWRAP_OFF
				key.add_theme_stylebox_override("normal", _keycap)
