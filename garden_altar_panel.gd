extends VBoxContainer
## Shows host-supplied recipes and stock, and submits revision-bound offering drafts.

const RootUI = preload("res://root_ui.gd")
const Items = preload("res://item_catalog.gd")
const Slot = preload("res://altar_input_slot.gd")
const SURFACE := Color("#271e18")
const BORDER := Color("#65503d")
const INK := Color("#f5e9d4")
const MUTED := Color("#cfbba6")

signal requested(command: String, data: Dictionary)

var tabs: TabBar
var recipe_search: LineEdit
var recipe_list: VBoxContainer
var recipe_status: Label
var recipe_scroll: ScrollContainer
var recipe_signature: Array = []
var recipes_drawn := false
var identify_all_button: Button
var identify_button: Button
var storage_pick: OptionButton
var rarity_pick: OptionButton
var sort_button: Button
var grid: GridContainer
var stock_scroll: ScrollContainer
var stock_empty: Label
var slots_signature: Array = []
var stock_signature: Array = []
var inputs: Array[Control] = []
var result_holder: VBoxContainer
var result_signature: Dictionary = {}
var result_drawn := false
var preview_text: Label
var details: RichTextLabel
var combine_button: Button
var clear_button: Button
var add_button: Button
var selected_entry: Dictionary = {}
var message: Label
var body_scroll: ScrollContainer
var shelf: BoxContainer
var data: Dictionary = {}
var draft: Array = [{}, {}]
var revision := 0
var busy := false
var sort_by_rarity := false
var elapsed := 0.0
var pending_data: Dictionary = {}

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var heading := HBoxContainer.new()
	add_child(heading)
	var title := _label("Identification Altar", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	tabs = TabBar.new()
	tabs.add_tab("Seeds")
	tabs.add_tab("Plant parts")
	tabs.clip_tabs = false
	heading.add_child(tabs)
	tabs.tab_changed.connect(_change_mode)

	var identification := HBoxContainer.new()
	add_child(identification)
	identify_button = _button("Identify one", identification)
	identify_button.pressed.connect(func(): request("identify" if source() == "stash" else "identify_shared"))
	identify_all_button = _button("Identify all", identification)
	identify_all_button.pressed.connect(func(): request("identify_all" if source() == "stash" else "identify_all_shared"))

	body_scroll = _scroll(self)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	body_scroll.add_child(content)
	shelf = BoxContainer.new()
	shelf.add_theme_constant_override("separation", 9)
	content.add_child(shelf)
	_build_recipe_shelf()
	_build_stock()
	_build_offering(self)

	var actions := HBoxContainer.new()
	add_child(actions)
	combine_button = _button("Sacrifice 2 seeds", actions)
	combine_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combine_button.pressed.connect(func():
		if not combine_button.disabled:
			request("combine"))
	clear_button = _button("Clear slots", actions)
	clear_button.pressed.connect(func():
		if not busy:
			draft = [{}, {}]
			request("preview"))
	message = _label("", 13)
	message.add_theme_color_override("font_color", MUTED)
	add_child(message)
	var close := _button("Close · Esc", self)
	close.pressed.connect(func(): requested.emit("close", {}))
	_apply_palette()
	get_window().size_changed.connect(_fit)
	_fit()

func _build_recipe_shelf() -> void:
	var content := _card(shelf)
	content.add_child(_label("Recorded recipes", 18))
	recipe_search = LineEdit.new()
	recipe_search.placeholder_text = "Search by result or ingredient"
	recipe_search.clear_button_enabled = true
	recipe_search.max_length = 120
	recipe_search.accessibility_name = "Search recorded recipes by result or ingredient"
	content.add_child(recipe_search)
	recipe_search.text_changed.connect(func(_query):
		recipe_scroll.scroll_vertical = 0
		_draw_recipes())
	recipe_status = _label("", 13)
	recipe_status.add_theme_color_override("font_color", MUTED)
	content.add_child(recipe_status)
	recipe_scroll = _scroll(content)
	recipe_list = VBoxContainer.new()
	recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_list.add_theme_constant_override("separation", 5)
	recipe_scroll.add_child(recipe_list)

func _build_stock() -> void:
	var content := _card(shelf)
	content.add_child(_label("Ingredients", 18))
	var toolbar := HFlowContainer.new()
	content.add_child(toolbar)
	storage_pick = OptionButton.new()
	storage_pick.add_item("Personal stash")
	storage_pick.add_item("Shared Garden")
	toolbar.add_child(storage_pick)
	storage_pick.item_selected.connect(func(_index): render())
	rarity_pick = OptionButton.new()
	rarity_pick.add_item("All rarities")
	toolbar.add_child(rarity_pick)
	for rarity in Items.RARITIES:
		rarity_pick.add_item(rarity)
	rarity_pick.item_selected.connect(func(_index): render())
	sort_button = _button("Sort by name", toolbar)
	sort_button.pressed.connect(func():
		sort_by_rarity = not sort_by_rarity
		render())
	stock_empty = _label("No available ingredients", 14)
	stock_empty.hide()
	content.add_child(stock_empty)
	stock_scroll = _scroll(content)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	stock_scroll.add_child(grid)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.custom_minimum_size.y = 46
	details.add_theme_font_size_override("normal_font_size", 14)
	details.add_theme_font_size_override("bold_font_size", 14)
	content.add_child(details)
	details.hide()
	add_button = _button("Add selected ingredient", content)
	add_button.disabled = true
	add_button.pressed.connect(add_selected)

func _build_offering(parent: Control) -> void:
	var content := _card(parent)
	content.add_child(_label("Offering", 18))
	var offerings := HBoxContainer.new()
	offerings.alignment = BoxContainer.ALIGNMENT_CENTER
	offerings.add_theme_constant_override("separation", 10)
	content.add_child(offerings)
	for index in 2:
		var holder := _card(offerings)
		inputs.append(holder)
		var glyph := _label("+" if index == 0 else "→", 22)
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		offerings.add_child(glyph)
	result_holder = _card(offerings)
	preview_text = _label("", 14)
	content.add_child(preview_text)

func _card(parent: Control) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", RootUI.flat_style(SURFACE, BORDER, 1, 6, 8))
	parent.add_child(frame)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	frame.add_child(content)
	return content

func _button(text: String, parent: Control) -> Button:
	var button := Button.new()
	button.text = text
	parent.add_child(button)
	return button

func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	return scroll

func _fit() -> void:
	var viewport := get_viewport_rect().size
	var compact := get_window().size.x < 700 or viewport.x < 795
	shelf.vertical = compact
	grid.columns = 6 if not compact else 7
	body_scroll.custom_minimum_size = Vector2(700 if compact else 835, 200 if compact else 305).min(viewport * Vector2(0.78, 0.48))
	recipe_scroll.custom_minimum_size.y = 138 if compact else 178
	stock_scroll.custom_minimum_size.y = 112

func _apply_palette() -> void:
	var accent := Color("#d9bd83") if mode() == "seeds" else Color("#d0acdc")
	var selected := RootUI.flat_style(accent.darkened(0.72), accent.darkened(0.2), 1, 5, 7)
	var style := RootUI.make_theme()
	style.set_stylebox("tab_selected", "TabBar", selected)
	style.set_stylebox("tab_unselected", "TabBar", RootUI.flat_style(SURFACE, BORDER, 1, 5, 7))
	style.set_stylebox("tab_hovered", "TabBar", selected)
	style.set_color("font_selected_color", "TabBar", accent)
	style.set_stylebox("normal", "LineEdit", RootUI.flat_style(Color("#1b1511"), BORDER, 1, 5, 6))
	style.set_stylebox("focus", "LineEdit", selected)
	style.set_color("font_color", "LineEdit", INK)
	style.set_color("font_placeholder_color", "LineEdit", MUTED)
	style.set_stylebox("normal", "Button", RootUI.flat_style(Color("#30251d"), BORDER, 1, 5, 6))
	style.set_stylebox("hover", "Button", selected)
	style.set_stylebox("pressed", "Button", selected)
	style.set_stylebox("disabled", "Button", RootUI.flat_style(Color("#26201a"), Color("#483829"), 1, 5, 6))
	style.set_color("font_disabled_color", "Button", Color("#b49c87"))
	style.set_color("font_color", "Label", INK)
	theme = style
	combine_button.add_theme_stylebox_override("normal", RootUI.flat_style(accent, accent, 1, 5, 6))
	combine_button.add_theme_stylebox_override("hover", RootUI.flat_style(accent.lightened(0.14), accent, 1, 5, 6))
	combine_button.add_theme_stylebox_override("pressed", RootUI.flat_style(accent.darkened(0.1), accent, 1, 5, 6))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		combine_button.add_theme_color_override(state, Color("#241a18"))

func _change_mode(_index: int) -> void:
	if busy:
		return
	draft = [{}, {}]
	recipe_scroll.scroll_vertical = 0
	_apply_palette()
	_draw_recipes()
	request("preview")


func begin(value: Dictionary) -> void:
	revision=0;draft=[{},{}];busy=false;pending_data={};selected_entry={};elapsed=0.0
	recipe_search.clear()
	body_scroll.scroll_vertical=0
	recipe_scroll.scroll_vertical=0
	stock_scroll.scroll_vertical=0
	details.clear()
	details.hide()
	_apply_palette()
	set_data(value)
func set_data(value: Dictionary) -> void:
	if int(value.get("revision",0))<revision: return
	if get_viewport().gui_is_dragging(): pending_data=value.duplicate(true);return
	revision=int(value.get("revision",0));data=value.duplicate(true);draft=data.get("draft",[{},{}]).duplicate(true);busy=false
	render()
func request(operation: String) -> void:
	if busy: return
	revision+=1
	if operation!="preview": busy=true
	requested.emit("altar_action",{"operation":operation,"draft":draft.duplicate(true),"revision":revision})
	_update_actions()
func clear_children(node: Node) -> void:
	for child in node.get_children(): node.remove_child(child);child.queue_free()
func mode() -> String:
	return "seeds" if tabs.current_tab==0 else "parts"
func source() -> String:
	return "stash" if storage_pick.selected==0 else "shared"
func available(item: String,bucket: String,ignore_index: int=-1) -> int:
	var count:=stock_quantity(item,bucket)
	for index in 2:
		if index==ignore_index: continue
		if draft[index].get("item","")==item and draft[index].get("source","")==bucket: count-=1
	return count
func stock_quantity(item: String,bucket: String) -> int:
	var count:=0
	for stack in data.get(bucket,[]):
		if stack.item==item: count+=int(stack.get("free",stack.quantity))
	return count
func render() -> void:
	if grid == null or get_viewport().gui_is_dragging():
		return
	_draw_recipes()
	_draw_ingredients()
	_draw_offering()
	message.text = str(data.get("message", ""))
	_update_actions()

func _draw_recipes() -> void:
	var query := recipe_search.text.strip_edges().to_lower().split(" ", false)
	var rows: Array = []
	var recorded := 0
	for recipe: Dictionary in data.get("recipes", []):
		if recipe.mode != mode():
			continue
		recorded += 1
		var first: String = Items.get_item(recipe.inputs[0]).get("name", recipe.inputs[0])
		var second: String = Items.get_item(recipe.inputs[1]).get("name", recipe.inputs[1])
		var searchable := ("%s %s %s" % [recipe.name, first, second]).to_lower()
		if not Array(query).all(func(term: String): return searchable.contains(term)):
			continue
		rows.append({"recipe": recipe, "ingredients": "%s + %s" % [first, second], "payable": _recipe_payable(recipe)})
	rows.sort_custom(func(a, b): return str(a.recipe.name).naturalnocasecmp_to(str(b.recipe.name)) < 0)
	var caption := "%d / %d species discovered" % [int(data.get("species_known", 0)),
		int(data.get("species_total", Items.Seeds.DEFINITIONS.size()))]
	if rows.is_empty():
		caption = "No recorded recipes match your search." if recorded > 0 else "No recorded recipes yet."
	elif not query.is_empty():
		caption = "%d matching %s" % [rows.size(), "recipe" if rows.size() == 1 else "recipes"]
	recipe_status.text = caption
	if recipes_drawn and rows == recipe_signature:
		return
	recipes_drawn = true
	recipe_signature = rows
	var focused := get_viewport().gui_get_focus_owner()
	var previous: Variant = focused.get_meta("recipe", {}) if is_instance_valid(focused) and focused.get_parent() == recipe_list else {}
	clear_children(recipe_list)
	for row: Dictionary in rows:
		var recipe: Dictionary = row.recipe
		var text := "%s\n%s" % [recipe.name, row.ingredients]
		if not row.payable:
			text += "\nMissing ingredients"
		var button := _button(text, recipe_list)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 56 if row.payable else 76
		button.set_meta("recipe", recipe)
		button.disabled = busy or not row.payable
		if not row.payable:
			button.tooltip_text = "The ingredients are unavailable in this storage view."
		button.pressed.connect(_load_recipe.bind(recipe))
		if recipe == previous and not button.disabled:
			button.grab_focus()

func _recipe_payable(recipe: Dictionary) -> bool:
	var first: String = recipe.inputs[0]
	var second: String = recipe.inputs[1]
	return stock_quantity(first, source()) >= (2 if first == second else 1) and stock_quantity(second, source()) >= 1

func _load_recipe(recipe: Dictionary) -> void:
	if busy or recipe.mode != mode() or not _recipe_payable(recipe):
		return
	draft = [{"item": recipe.inputs[0], "source": source()}, {"item": recipe.inputs[1], "source": source()}]
	request("preview")

func _draw_ingredients() -> void:
	var bucket := source()
	var entries: Array = []
	var seen := {}
	for stack: Dictionary in data.get(bucket, []):
		var item := Items.get_item(stack.item)
		if item.category != ("seed" if mode() == "seeds" else "plant_part") or stack.item in ["unidentified_seed", "boss_mystery_seed"]:
			continue
		if mode() == "seeds" and not item.has("legacy_seed"):
			continue
		if rarity_pick.selected > 0 and item.rarity != Items.RARITIES[rarity_pick.selected - 1]:
			continue
		if seen.has(stack.item):
			continue
		seen[stack.item] = true
		var remaining := available(stack.item, bucket)
		while remaining > 0:
			var quantity := mini(remaining, int(item.stack_limit))
			entries.append({"item": stack.item, "quantity": quantity, "bucket": bucket, "key": bucket + "|" + stack.item})
			remaining -= quantity
	entries.sort_custom(func(a, b):
		var first := Items.get_item(a.item)
		var second := Items.get_item(b.item)
		if sort_by_rarity and first.rarity != second.rarity:
			return Items.RARITIES.find(first.rarity) > Items.RARITIES.find(second.rarity)
		return str(first.name).naturalnocasecmp_to(str(second.name)) < 0)
	var signature := [bucket, entries]
	if stock_signature == signature:
		return
	stock_signature = signature
	stock_empty.visible = entries.is_empty()
	stock_scroll.visible = not entries.is_empty()
	clear_children(grid)
	for entry: Dictionary in entries:
		var slot := Slot.new()
		grid.add_child(slot)
		slot.setup(self, entry, bucket, 48)
		slot.accessibility_name = "%s, %d available" % [Items.get_item(entry.item).name, entry.quantity]
	if not selected_entry.is_empty():
		var matches := entries.filter(func(entry): return entry.item == selected_entry.item and entry.bucket == selected_entry.bucket)
		selected_entry = matches[0] if not matches.is_empty() else {}
		if selected_entry.is_empty():
			details.clear()
			details.hide()

func _draw_offering() -> void:
	if slots_signature != draft:
		slots_signature = draft.duplicate(true)
		for index in 2:
			clear_children(inputs[index])
			var entry := {}
			var caption := "Empty slot"
			var origin := ""
			if not draft[index].is_empty():
				entry = {"item": draft[index].item, "quantity": 1, "origin": draft[index].source, "offering_index": index}
				caption = Items.get_item(entry.item).name
				origin = "Personal stash" if entry.origin == "stash" else "Shared Garden"
			var slot := Slot.new()
			slot.offering_index = index
			inputs[index].add_child(slot)
			slot.setup(self, entry, "offering_%d" % index, 54)
			slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			slot.accessibility_name = caption if origin.is_empty() else "%s, %s" % [caption, origin]
			_offer_label(inputs[index], caption)
			if not origin.is_empty():
				_offer_label(inputs[index], origin, 12)
	var preview: Dictionary = data.get("preview", {})
	if not result_drawn or result_signature != preview:
		result_drawn = true
		result_signature = preview
		clear_children(result_holder)
		var item_id := str(preview.get("item", ""))
		if preview.get("known", false) and not item_id.is_empty():
			var result := Slot.new()
			result_holder.add_child(result)
			result.setup(self, {"item": item_id, "quantity": 1}, "equipment", 54)
			result.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_offer_label(result_holder, Items.get_item(item_id).name)
		else:
			_offer_label(result_holder, "?", 30)
			_offer_label(result_holder, "Result")
		preview_text.text = str(preview.get("text", "Place ingredients to preview the result."))

func _offer_label(holder: Control, text: String, font_size: int = 14) -> void:
	var label := _label(text, font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(label)

func _update_actions() -> void:
	var unknown := int(data.get("unknown" if source() == "stash" else "shared_unknown", 0))
	storage_pick.disabled = busy
	tabs.set_tab_disabled(1 - tabs.current_tab, busy)
	identify_button.text = "Identify one · %d unknown" % unknown
	identify_button.disabled = busy or unknown <= 0
	identify_all_button.disabled = busy or unknown <= 0
	clear_button.disabled = busy or draft.all(func(entry): return entry.is_empty())
	sort_button.text = "Sort by rarity" if sort_by_rarity else "Sort by name"
	combine_button.text = "Sacrifice 2 seeds" if mode() == "seeds" else "Sacrifice 2 plant parts"
	combine_button.disabled = busy or draft != data.get("draft", []) or not data.get("preview", {}).get("can_combine", false)
	for index in recipe_list.get_child_count():
		recipe_list.get_child(index).disabled = busy or not recipe_signature[index].payable
	update_add()


func can_accept(bucket: String,payload) -> bool:
	if busy or not payload is Dictionary or payload.get("type","")!="garden_item_stack": return false
	var origin:=str(payload.get("source",""));var item:=Items.get_item(str(payload.get("item","")))
	if origin not in ["stash","shared"] or item.is_empty() or item.category!=("seed" if mode()=="seeds" else "plant_part") or payload.get("item","") in ["unidentified_seed","boss_mystery_seed"]: return false
	if bucket in ["stash","shared"]: return payload.has("offering_index")
	if not bucket.begins_with("offering_"): return false
	var index:=int(bucket.trim_prefix("offering_"))
	if index not in [0,1]: return false
	if payload.has("offering_index"): return true
	return available(str(payload.item),origin,index)>0
func move_stack(bucket: String,payload: Dictionary,_target_key: String="") -> void:
	if not can_accept(bucket,payload): return
	if bucket in ["stash","shared"]: clear_input(int(payload.offering_index));return
	var index:=int(bucket.trim_prefix("offering_"))
	if payload.has("offering_index"):
		var previous:=int(payload.offering_index);var held: Dictionary=draft[index];draft[index]=draft[previous];draft[previous]=held
	else: draft[index]={"item":str(payload.item),"source":str(payload.source)}
	request("preview")
func clear_input(index: int) -> void:
	if busy or index not in [0,1]: return
	draft[index]={};request("preview")
func select_entry(entry: Dictionary) -> void:
	var item:=Items.get_item(str(entry.get("item","")))
	if item.is_empty(): return
	details.text="[b]%s[/b] · %s\n%s"%[item.name,item.rarity,item.description]
	selected_entry=entry if entry.get("bucket","") in ["stash","shared"] else {}
	update_add()
	if entry.has("offering_index"): details.text+="\nDouble-click this offering to remove it."
	details.show()
func update_add() -> void:
	add_button.disabled=busy or selected_entry.is_empty() or not draft.any(func(entry):return entry.is_empty()) \
		or available(str(selected_entry.get("item","")),str(selected_entry.get("bucket","")))<=0
func add_selected() -> void:
	if add_button.disabled:return
	var index:=0 if draft[0].is_empty() else 1
	draft[index]={"item":str(selected_entry.item),"source":str(selected_entry.bucket)}
	request("preview")
func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if not pending_data.is_empty() and not get_viewport().gui_is_dragging():
		var pending:=pending_data;pending_data={};set_data(pending)
	elapsed+=delta
	if elapsed>=.8 and not busy and not get_viewport().gui_is_dragging(): elapsed=0;request("preview")
