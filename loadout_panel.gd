extends VBoxContainer
const ResolvedBuild = preload("res://resolved_combat_build.gd")

const Classes = preload("res://class_catalog.gd")
const Weapons = preload("res://weapon_system.gd")
const Parts = preload("res://weapon_parts.gd")
const Items = preload("res://item_catalog.gd")
const Materials = preload("res://loadout_materials.gd")
const Skills = preload("res://skill_catalog.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Motion = preload("res://weapon_motion.gd")
const PLANT_SLOT_ICON_SIZE := 22
signal refresh_requested
signal requested(command: String, data: Dictionary)
var depart_button: Button
var class_buttons: Dictionary[int, Button] = {}
var weapon_buttons: Array[Button] = []
var slot_cards: Array[Button] = []
var slot_icons: Array[TextureRect] = []
var slot_names: Array[Label] = []
var slot_editors: Array[VBoxContainer] = []
var skin: PanelContainer
var plant_panel: PanelContainer
var board: Control
var gate_title: Label
var palette_name: Label
var class_description: Label
var weapon_name: Label
var weapon_caption: Label
var weapon_art: TextureRect
var palette_id: StringName
var displayed_class := 0
var displayed_weapon := 0
var loadout_scroll: ScrollContainer
var loadout_pages: TabContainer
var focus_options: VBoxContainer
var focus_buttons: Array[Button]=[]
var focus_previews: Array[Label] = []
var focus_class_id: int=0
var preview_focus_lane:=0
var focus_detail_text: Array[String]=["","",""]
var slots: Array[OptionButton]=[]
var empty_part_icon: Texture2D
var slot_summaries: Array[Label] = []
var slot_details: Array[Label] = []
var slot_detail_buttons: Array[Button] = []
var slot_equip_buttons: Array[Button] = []
var part_previews: Array[Dictionary] = [{}, {}, {}]
var displayed_parts: Array = []
var cargo_pick: OptionButton
var pack_button: Button
var clear_button: Button
var description: RichTextLabel
var cargo_label: Label
var notice: Label
var elapsed:=0.0
var state_key:=""
var pending_slots: Dictionary={}
var pending_until: int=0
func _ready() -> void:
	skin = PanelContainer.new()
	add_child(skin)
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 848
	content.add_theme_constant_override("separation", 8)
	skin.add_child(content)
	var heading_font := SystemFont.new()
	heading_font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	gate_title = label(content, "Wilds Gate")
	gate_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate_title.add_theme_font_override("font", heading_font)
	gate_title.add_theme_font_size_override("font_size", 32)
	palette_name = label(content, "")
	palette_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	palette_name.theme_type_variation = &"GateMuted"
	palette_name.add_theme_font_size_override("font_size", 13)
	_build_class_picker(content)

	var scroll := ScrollContainer.new()
	loadout_scroll = scroll
	scroll.name = "LoadoutScroll"
	scroll.custom_minimum_size.y = 438
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.add_child(scroll)
	var sections := VBoxContainer.new()
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sections.add_theme_constant_override("separation", 8)
	scroll.add_child(sections)
	_build_starting_focus(sections)
	var pages := TabContainer.new()
	loadout_pages = pages
	pages.name = "LoadoutPages"
	sections.add_child(pages)
	var plants := VBoxContainer.new()
	plants.name = "Plant slots"
	plants.add_theme_constant_override("separation", 8)
	pages.add_child(plants)
	_build_weapon_stage(plants, heading_font)
	_build_plant_details(plants)
	_build_cargo_page(pages)
	var stats_page := VBoxContainer.new()
	stats_page.name = "Build details"
	pages.add_child(stats_page)
	description = RichTextLabel.new()
	description.bbcode_enabled = true
	description.fit_content = true
	description.scroll_active = false
	stats_page.add_child(description)

	notice = label(content, "")
	notice.theme_type_variation = &"GateMuted"
	notice.add_theme_font_size_override("font_size", 13)
	notice.custom_minimum_size.y = 20
	var footer := HBoxContainer.new()
	content.add_child(footer)
	button(footer, "Class tree", func(): requested.emit("build_class_tree", {}))
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(space)
	depart_button = button(footer, "Craft Weapon & Enter Wilds", func(): requested.emit("depart", {}))
	depart_button.theme_type_variation = &"PrimaryButton"
	button(footer, "Close · Esc", func(): requested.emit("close", {}))
	_apply_palette(&"warden")
	_select_plant_slot(0)
	refresh()

func _build_class_picker(content: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	var caption := label(row, "Expedition class")
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.theme_type_variation = &"GateMuted"
	# Match the visual order of the gate while keeping the catalog's stable IDs.
	for id: String in ["warden", "ranger", "weaver", "reaper", "oracle"]:
		var class_id := Classes.DEFINITIONS.find_custom(func(entry: Dictionary): return entry.id == id)
		var choice := button(row, Classes.DEFINITIONS[class_id].name, func(): _request_class(class_id))
		choice.icon = GateArt.swatch(GateArt.PALETTES[id])
		choice.toggle_mode = true
		class_buttons[class_id] = choice
	class_description = label(row, "")
	class_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_description.custom_minimum_size.x = 182
	class_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	class_description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	class_description.theme_type_variation = &"GateMuted"
	class_description.add_theme_font_size_override("font_size", 13)

func _build_starting_focus(parent: Control) -> void:
	focus_options = VBoxContainer.new()
	parent.add_child(focus_options)
	focus_options.add_theme_constant_override("separation", 4)
	label(focus_options, "Choose a starting focus")
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	focus_options.add_child(choices)
	for lane in 3:
		var choice := VBoxContainer.new()
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.add_theme_constant_override("separation", 3)
		choices.add_child(choice)
		var focus_button := button(choice, "", func():
			var request := preload("res://connected_class_tree.gd").REQUEST_OFFSET + lane
			_garden_request("learn_%d_%d" % [focus_class_id, request]))
		focus_button.clip_text = true
		focus_button.custom_minimum_size.x = 187
		focus_buttons.append(focus_button)
		focus_button.focus_entered.connect(func(): preview_focus_lane = lane; refresh())
		focus_button.mouse_entered.connect(func(): preview_focus_lane = lane; refresh())
		var preview := label(choice, "")
		preview.add_theme_font_size_override("font_size", 13)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_previews.append(preview)
	focus_options.hide()

func _build_weapon_stage(plants: VBoxContainer, heading_font: Font) -> void:
	var stage := PanelContainer.new()
	stage.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	plants.add_child(stage)
	board = GateArt.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(board)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(columns)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size.x = 176
	left.add_theme_constant_override("separation", 15)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(left)
	_build_slot_card(left, 0)
	_build_slot_card(left, 1)

	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 4)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(middle)
	var caption := label(middle, "Weapon")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.theme_type_variation = &"GateMuted"
	weapon_art = TextureRect.new()
	weapon_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_art.custom_minimum_size.y = 132
	weapon_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(weapon_art)
	weapon_name = label(middle, "")
	weapon_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon_name.add_theme_font_override("font", heading_font)
	weapon_name.add_theme_font_size_override("font_size", 29)
	weapon_caption = label(middle, "")
	weapon_caption.theme_type_variation = &"GateMuted"
	weapon_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon_caption.add_theme_font_size_override("font_size", 13)
	var picks := HBoxContainer.new()
	picks.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_child(picks)
	for index in 3:
		var choice := button(picks, "", func(): _request_weapon(index))
		choice.toggle_mode = true
		weapon_buttons.append(choice)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 176
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(right)
	_build_slot_card(right, 2)
	board.bind(weapon_art, slot_cards)

func _build_slot_card(parent: Control, slot: int) -> void:
	var card := button(parent, "", func(): _select_plant_slot(slot))
	var role: String = Weapons.SLOT_NAMES[slot]
	card.name = role + "Slot"
	card.accessibility_name = role
	card.toggle_mode = true
	card.custom_minimum_size.y = 96
	slot_cards.append(card)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 2)
	card.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var icon := TextureRect.new()
	icon.texture = GateArt.glyph(slot)
	icon.custom_minimum_size = Vector2(22, 22)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(icon)
	slot_icons.append(icon)
	var title := label(stack, role)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var part := label(stack, "Empty")
	part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	part.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	part.autowrap_mode = TextServer.AUTOWRAP_OFF
	slot_names.append(part)
	var hint := label(stack, ["Active skill", "Attack effect", "Weapon modifier"][slot])
	hint.theme_type_variation = &"GateMuted"
	hint.add_theme_font_size_override("font_size", 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_plant_details(plants: VBoxContainer) -> void:
	plant_panel = PanelContainer.new()
	plants.add_child(plant_panel)
	empty_part_icon = ImageTexture.create_from_image(Image.create_empty(
		PLANT_SLOT_ICON_SIZE, PLANT_SLOT_ICON_SIZE, false, Image.FORMAT_RGBA8))
	for slot in 3:
		var detail := VBoxContainer.new()
		detail.name = Weapons.SLOT_NAMES[slot] + "Details"
		plant_panel.add_child(detail)
		slot_editors.append(detail)
		var options := HBoxContainer.new()
		detail.add_child(options)
		var caption := label(options, "%s plant part" % Weapons.SLOT_NAMES[slot])
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.theme_type_variation = &"GateMuted"
		var option := OptionButton.new()
		option.allow_reselect = true
		option.fit_to_longest_item = false
		option.clip_text = true
		option.accessibility_name = caption.text
		option.add_theme_constant_override("icon_max_width", PLANT_SLOT_ICON_SIZE)
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		options.add_child(option)
		slots.append(option)
		option.item_selected.connect(func(_index): show_part_preview(slot))
		slot_equip_buttons.append(button(options, "Equip", func(): select_part(slot, option.get_selected_id())))
		var summary := label(detail, "")
		summary.add_theme_font_size_override("font_size", 13)
		slot_summaries.append(summary)
		var details := label(detail, "")
		details.add_theme_font_size_override("font_size", 13)
		details.hide()
		slot_details.append(details)
		var info := button(options, "Details", func(): details.visible = not details.visible)
		info.toggle_mode = true
		slot_detail_buttons.append(info)

func _build_cargo_page(pages: TabContainer) -> void:
	var cargo := VBoxContainer.new()
	cargo.name = "Monster cargo"
	pages.add_child(cargo)
	label(cargo, "Pack monster parts to graft at Wilds altars.")
	cargo_pick = OptionButton.new()
	cargo_pick.fit_to_longest_item = false
	cargo.add_child(cargo_pick)
	var actions := HBoxContainer.new()
	cargo.add_child(actions)
	pack_button = button(actions, "Pack one", func():
		if cargo_pick.selected >= 0: _garden_request("pack_%d" % cargo_pick.get_selected_id()))
	clear_button = button(actions, "Unpack all", func(): _garden_request("clearpack"))
	cargo_label = label(cargo, "")

func button(parent: Control, caption: String, action: Callable) -> Button:
	return GateArt.Root.button(parent, caption, action)

func _apply_palette(id: StringName) -> void:
	if palette_id == id: return
	palette_id = id
	var colors: Dictionary = GateArt.PALETTES[id]
	theme = GateArt.make_theme(colors)
	skin.add_theme_stylebox_override("panel", GateArt.panel_style(colors))
	var detail_style := GateArt.panel_style(colors)
	detail_style.bg_color = colors.surface
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		detail_style.set_content_margin(side, 8)
	plant_panel.add_theme_stylebox_override("panel", detail_style)
	palette_name.text = colors.name
	weapon_art.modulate = colors.metal
	for slot in slot_icons.size(): slot_icons[slot].modulate = colors.metal if slot == 2 else colors.plant
	board.palette = colors
	board.queue_redraw()

func _select_plant_slot(slot: int) -> void:
	for index in slot_cards.size():
		slot_cards[index].set_pressed_no_signal(slot == index)
		slot_editors[index].visible = slot == index

func _request_class(class_id: int) -> void:
	class_buttons[class_id].set_pressed_no_signal(class_id == displayed_class)
	if class_id == displayed_class: return
	pending_slots.clear()
	_garden_request("class_%d" % class_id)

func _request_weapon(index: int) -> void:
	weapon_buttons[index].set_pressed_no_signal(index == displayed_weapon)
	if index != displayed_weapon: _garden_request("loadweapon_%d" % index)

func _present_selection(class_id: int, weapon_id: int, parts: Array) -> void:
	displayed_class = class_id
	displayed_weapon = weapon_id
	var definition: Dictionary = Classes.DEFINITIONS[class_id]
	_apply_palette(StringName(definition.id))
	class_description.text = definition.description
	for id in class_buttons: class_buttons[id].set_pressed_no_signal(id == class_id)
	for index in weapon_buttons.size():
		weapon_buttons[index].text = definition.weapons[index].name
		weapon_buttons[index].set_pressed_no_signal(index == weapon_id)
	var weapon: Dictionary = definition.weapons[weapon_id]
	weapon_name.text = weapon.name
	weapon_art.texture = GateArt.weapon_texture(weapon.visual)
	for slot in slot_names.size():
		var part: String = Parts.part_name(parts[slot])
		slot_names[slot].text = part
		slot_cards[slot].tooltip_text = part
		slot_cards[slot].accessibility_description = part


func label(parent: Control,value: String) -> Label:
	var result:=Label.new()
	result.text=value
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(result)
	return result
func _garden_request(action: String) -> void:
	requested.emit("garden_action",{"action":action})
func _process(delta: float):
	if not is_visible_in_tree(): return
	elapsed+=delta
	if elapsed>.25: elapsed=0;refresh()
func select_part(slot: int,part: int) -> void:
	pending_slots[slot]=part;pending_until=Time.get_ticks_msec()+2000
	_garden_request("loadpart_%d_%d"%[slot,part])
	state_key="";refresh()
func show_part_preview(slot: int) -> void:
	var part := slots[slot].get_selected_id()
	var preview: Dictionary = part_previews[slot].get(part, {})
	var equipped := part == int(displayed_parts[slot])
	var brief: String = preview.get("summary","")
	if not str(preview.get("availability","")).is_empty():
		brief=preview.availability+"\n"+brief
	slot_summaries[slot].text = brief if equipped else "Preview · " + brief
	slot_equip_buttons[slot].disabled = equipped or slots[slot].disabled or part < 0
	slot_equip_buttons[slot].text = "Unequip" if part == 0 and not equipped else "Equip"
	var detail: String = str(preview.get("detail","")).get_slice("\nSupporting affinities",0)
	slot_detail_buttons[slot].disabled = detail.is_empty()
	if detail.is_empty():
		slot_detail_buttons[slot].set_pressed_no_signal(false)
	slot_details[slot].text = detail
	slot_details[slot].visible = slot_detail_buttons[slot].button_pressed


func refresh() -> void:
	refresh_requested.emit()

func present(data: Dictionary) -> void:
	if data.is_empty(): return
	data = data.duplicate(true)
	var affinity_api = preload("res://affinity_build.gd")
	var c := int(data.class_id)
	var prepared := bool(data.prepared)
	var counts: Array = data.counts
	var personal: Array=data.get("personal_parts",[])
	var shared: Array=data.get("shared_parts",[])
	var may_withdraw: bool=data.get("may_withdraw",true)
	var parts: Array = data.equipment
	if Time.get_ticks_msec()>pending_until or not prepared: pending_slots.clear()
	for slot in pending_slots.keys():
		if int(parts[slot])==int(pending_slots[slot]): pending_slots.erase(slot)
		else: parts[slot]=int(pending_slots[slot])
	var cargo: Array=data.cargo
	var profile: Dictionary=data.profile
	var key:=str([c,data.weapon_kind,counts,parts,cargo,profile,data.card_totals,personal,shared,may_withdraw])
	if key!=state_key:
		state_key=key
		displayed_parts = parts
		var source_build := affinity_api.resolve(c,int(data.weapon_kind),parts,profile)
		var resolved_build := ResolvedBuild.Snapshot.from_build(source_build,data.card_totals if not prepared else {}).affinity_build()
		_present_selection(c, int(data.weapon_kind), parts)
		for slot in 3:
			var option: OptionButton=slots[slot]
			option.clear()
			option.add_icon_item(empty_part_icon,"Empty",0)
			part_previews[slot].clear()
			var slot_name: String = affinity_api.SLOTS[slot]
			part_previews[slot][0] = affinity_api.slot_preview(resolved_build,slot_name,0)
			for part in range(1,Parts.DEFINITIONS.size()):
				if not Parts.is_plant(part): continue
				var available: int=Materials.remaining(counts,parts,slot,part)
				if available<=0: continue
				var icon: String=Items.get_item(Items.part_id(part)).icon
				var part_title := "%s · %d available" % [Parts.part_name(part), available]
				var availability: String=""
				if prepared and personal.size()==counts.size() and shared.size()==counts.size():
					var own_available:=maxi(0,int(personal[part])-(int(counts[part])-available))
					var communal_available:=maxi(0,available-own_available)
					part_title="%s · P%d/G%d"%[Parts.part_name(part),own_available,communal_available]
					availability="Personal %d · Shared %d available"%[own_available,communal_available]
				option.add_icon_item(load(icon),part_title,part)
				option.get_popup().set_item_icon_max_width(option.item_count - 1, PLANT_SLOT_ICON_SIZE)
				var preview := affinity_api.slot_preview(resolved_build,slot_name,part)
				preview.availability=availability
				part_previews[slot][part] = preview
				option.get_popup().set_item_tooltip(option.item_count-1,availability+"\n"+str(preview.summary) if not availability.is_empty() else preview.summary)
			option.select(maxi(0,option.get_item_index(int(parts[slot]))))
		var selected_cargo: int=cargo_pick.get_selected_id()
		cargo_pick.clear()
		var cargo_text: Array[String]=[]
		var total:=0
		for part in range(1,Parts.DEFINITIONS.size()):
			if not Parts.is_monster(part): continue
			var available:=maxi(0,int(counts[part] if may_withdraw or personal.is_empty() else personal[part])-int(cargo[part]))
			if available>0: cargo_pick.add_item("%s · %d available"%[Parts.part_name(part),available],part)
			if int(cargo[part])>0: cargo_text.append("%s x%d"%[Parts.part_name(part),cargo[part]])
			total+=int(cargo[part])
		if cargo_pick.get_item_index(selected_cargo)>=0: cargo_pick.select(cargo_pick.get_item_index(selected_cargo))
		cargo_label.text="Packed %d / %d: %s"%[total,int(data.cargo_limit),", ".join(cargo_text)]
		cargo_label.tooltip_text="Weapon materials and cargo use personal resources first, then available shared resources." if may_withdraw else "Shared withdrawals are disabled. Weapon materials can still use shared storage; pack only personal trophies."
	var allowed: bool=bool(data.at_gate)
	depart_button.visible=bool(data.at_gate)
	depart_button.disabled=not allowed
	depart_button.text="Not Ready" if data.travel.get("ready",false) else "Ready to Enter Wilds" if int(data.party_size)>1 else "Craft Weapon & Enter Wilds"
	var class_allowed: bool=bool(data.class_allowed)
	gate_title.text = "Wilds Gate" if allowed else "Expedition loadout"
	for choice: Button in class_buttons.values(): choice.disabled = not class_allowed
	for choice in weapon_buttons: choice.disabled = not allowed
	for slot in slots.size():
		slots[slot].disabled = not allowed
		show_part_preview(slot)
	cargo_pick.disabled=not allowed
	pack_button.disabled=not allowed or cargo_pick.item_count==0 or cargo.reduce(func(a,b): return a+int(b),0)>=int(data.cargo_limit)
	clear_button.disabled=not allowed
	var stats: Dictionary=data.stats
	var starting_tree := affinity_api.starting_tree(c,profile) if prepared else null
	var prior_focus := get_viewport().gui_get_focus_owner() if is_visible_in_tree() else null
	var chose_focus := starting_tree==null and focus_options.visible and prior_focus!=null and focus_options.is_ancestor_of(prior_focus)
	focus_options.visible=starting_tree!=null
	loadout_pages.visible=starting_tree==null
	loadout_scroll.custom_minimum_size.y = 170 if starting_tree!=null else 438
	if chose_focus: weapon_buttons[displayed_weapon].grab_focus()
	if starting_tree!=null:
		focus_class_id=c
		depart_button.disabled=true
		depart_button.text="Choose a starting focus to enter"
		for lane in focus_buttons.size():
			var node: Dictionary=starting_tree.nodes[lane]
			focus_buttons[lane].text="%s · %s"%[starting_tree.LANES[lane],node.name]
			var candidate := profile.duplicate()
			candidate[starting_tree.profile_key] = starting_tree.state([node.id])
			var ability: Dictionary = Skills.resolve(c,0,candidate)
			var cooldown: int = Skills.Balance.cooldown(ability,stats)
			var summary := str(ability.description).get_slice("\n",0)
			if summary.length()>110 and ". " in summary:
				summary=summary.get_slice(". ",0)+"."
			focus_previews[lane].text = "%s · %s cooldown\n%s" % [ability.name,Skills.Balance.seconds(cooldown),summary]
			focus_buttons[lane].tooltip_text = Skills.describe(ability,stats)
			focus_detail_text[lane]=focus_buttons[lane].tooltip_text
			focus_buttons[lane].disabled=not class_allowed
	var connected = Classes.connected_tree(c)
	var current_progression: bool = connected.eligible(profile) and connected.valid(profile)
	var level: int = connected.level(profile)
	var points: int = level-connected.path(profile).size() if current_progression else 0
	var focused: bool = current_progression and not connected.focus(profile).is_empty()
	if not current_progression:
		depart_button.disabled = true
		depart_button.text = "Review class progression at the Heart"
	var resolved := ResolvedBuild.Snapshot.new(stats,data.card_totals if not prepared else {})
	var weapon_stats := resolved.native_stats() if prepared else resolved.basic_stats()
	var weapon_description := Weapons.describe(weapon_stats) if not weapon_stats.is_empty() else ""
	var action_charge := Motion.charge_profile(Classes.DEFINITIONS[c].weapons[displayed_weapon].visual)
	weapon_caption.text = "Hold to charge · Release to attack" if not action_charge.is_empty() else weapon_description.get_slice("\n", 1)
	var body: String="[b]%s · Lv %d[/b]\n%s\n%d class point(s) available\n\n%s"%[Classes.DEFINITIONS[c].name,level,Classes.DEFINITIONS[c].description,points,weapon_description]
	for skill_slot in range(0 if focused else 1,2):
		var skill: Dictionary=resolved.class_skill(skill_slot)
		if skill.is_empty(): skill=Skills.resolve(c,skill_slot,profile)
		var info: String=Skills.describe(skill,stats)
		info=info.substr(info.find("\n")+1)
		body+="\n\n[b]%s[/b]\n%s"%[skill.name,info]
	if starting_tree!=null:
		body+="\n\n[b]Focus preview · %s[/b]\n%s"%[starting_tree.nodes[preview_focus_lane].name,focus_detail_text[preview_focus_lane]]
	description.text=body
	notice.text=("Uses one part per filled slot on departure. Selected parts are reserved for you.\nPacked monster parts need a Wilds altar. Unbanked cargo is lost on defeat." if allowed else "Craft and pack at the Wilds Gate.")
	if allowed:
		notice.text = "Browse plant parts to preview each slot. Equip confirms your choice. Empty slots keep native combat."
	if starting_tree!=null:
		notice.text = "Choose your first class skill to continue to weapon selection."
	elif not connected.eligible(profile):
		notice.text = "Historical investments are preserved. Refund this class at the Heart to activate its connected tree. Class XP is preserved."
	elif not connected.valid(profile):
		notice.text = "This connected class path needs review before it can change or enter combat."
	var travel: Dictionary=data.travel
	if not travel.is_empty():
		notice.text+="\nDestination: "+str(travel.goal)
	elif starting_tree==null and not str(data.notice).is_empty(): notice.text+="\n"+str(data.notice)

