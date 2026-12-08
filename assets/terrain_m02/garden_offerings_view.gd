extends AcceptDialog

const Offerings = preload("res://assets/terrain_m02/garden_offerings.gd")
const RootUI = preload("res://root_ui.gd")
const HEART_SCENE = preload("res://assets/ui/title_garden_awakened.webp")
const INK := Color("#f0e4ce")
const MUTED := Color("#c5aa97")
const EMBER := Color("#ebbb8b")
const BORDER := Color("#795640")
const CATEGORIES := ["plant_part", "monster_part"]

signal contributed(knowledge: int)

var model: Offerings
var experimental_commit := Callable()
var knowledge_balance := Callable()
var selection := {}
var review := {}
var selected := ""
var list: ItemList
var quantity: SpinBox
var status: Label
var confirm_offer: Button
var categories: TabBar
var balances: Label
var stock_detail: Label
var selected_parts: RichTextLabel
var growth_gain: Label
var knowledge_gain: Label
var clear_offer: Button
var columns: BoxContainer
var heart_art: TextureRect
var stock: VBoxContainer
var tray: PanelContainer

func _ready() -> void:
	title = "Heart Offerings"
	ok_button_text = "Back to Garden"
	exclusive = true
	theme = _offering_theme()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	var storage := RootUI.label(body, 18, INK)
	storage.text = "Shared Garden storage" if experimental_commit.is_valid() else "Test storage"
	balances = RootUI.label(body, 14, EMBER)
	balances.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status = RootUI.label(body, 14, EMBER)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.hide()
	if not experimental_commit.is_valid():
		RootUI.button(body, "Replenish test parts", func() -> void:
			model.replenish()
			selection.clear()
			_set_status()
			_refresh())

	columns = BoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	body.add_child(columns)
	_build_stock()
	_build_tray()
	confirm_offer = add_button("Confirm offering", true, "offer_parts")
	confirm_offer.theme_type_variation = &"OfferingButton"
	confirm_offer.disabled = true
	confirm_offer.pressed.connect(_confirm)
	size_changed.connect(func() -> void: _reflow(size.x))
	get_tree().root.size_changed.connect(_fit_visible_dialog)

func _build_stock() -> void:
	stock = VBoxContainer.new()
	stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock.size_flags_stretch_ratio = 1.65
	columns.add_child(stock)
	categories = TabBar.new()
	categories.add_tab("Plant parts")
	categories.add_tab("Monster parts")
	categories.tab_changed.connect(func(_index: int) -> void:
		selected = ""
		_set_status()
		_refresh())
	stock.add_child(categories)
	list = ItemList.new()
	list.custom_minimum_size.y = 176
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(26, 26)
	list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	list.item_selected.connect(func(index: int) -> void:
		selected = list.get_item_metadata(index)
		_update_quantity())
	stock.add_child(list)

	var adjustment := HBoxContainer.new()
	adjustment.add_theme_constant_override("separation", 8)
	stock.add_child(adjustment)
	stock_detail = RootUI.label(adjustment, 14, INK)
	stock_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stock_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quantity = SpinBox.new()
	quantity.min_value = 0
	quantity.step = 1
	quantity.custom_minimum_size.x = 80
	quantity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quantity.tooltip_text = "Quantity of the selected part to offer"
	quantity.value_changed.connect(func(value: float) -> void:
		if selected.is_empty():
			return
		if value > 0:
			selection[selected] = int(value)
		else:
			selection.erase(selected)
		var rows := list.get_selected_items()
		if not rows.is_empty():
			_update_row(rows[0], selected)
		_set_status()
		_update_totals())
	adjustment.add_child(quantity)

func _build_tray() -> void:
	tray = PanelContainer.new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray.add_theme_stylebox_override("panel", RootUI.flat_style(Color("#2b1d16"), BORDER, 1, 7, 9))
	columns.add_child(tray)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 8)
	tray.add_child(contents)

	heart_art = TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = HEART_SCENE
	var source_size := HEART_SCENE.get_size()
	crop.region = Rect2(source_size * Vector2(0.33, 0.30), source_size * Vector2(0.36, 0.31))
	heart_art.texture = crop
	heart_art.custom_minimum_size.y = 88
	heart_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heart_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	heart_art.modulate = Color("#d0b49b")
	contents.add_child(heart_art)

	var heading := HBoxContainer.new()
	contents.add_child(heading)
	var caption := RootUI.label(heading, 21, INK)
	caption.text = "Offering"
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_offer = RootUI.button(heading, "Clear", func() -> void:
		selection.clear()
		_set_status()
		_refresh())
	selected_parts = RichTextLabel.new()
	selected_parts.custom_minimum_size.y = 82
	selected_parts.add_theme_font_size_override("normal_font_size", 14)
	contents.add_child(selected_parts)
	contents.add_child(HSeparator.new())
	growth_gain = RootUI.label(contents, 15, EMBER)
	knowledge_gain = RootUI.label(contents, 15, EMBER)

func present(source: Offerings, read_knowledge: Callable = Callable()) -> void:
	model = source
	knowledge_balance = read_knowledge
	selection.clear()
	selected = ""
	_set_status()
	var preferred := _preferred_size()
	_reflow(preferred.x)
	_refresh()
	popup_centered(preferred)

func _preferred_size() -> Vector2i:
	var compact_screen := get_tree().root.size.x < 650
	return RootUI.dialog_bounds(self, Vector2i(825, 686 if compact_screen else 510))

func _fit_visible_dialog() -> void:
	if visible:
		var preferred := _preferred_size()
		_reflow(preferred.x)
		popup_centered(preferred)

func _reflow(width: int) -> void:
	var compact := mini(width, get_tree().root.size.x) < 650
	columns.vertical = compact
	stock.custom_minimum_size.x = 0 if compact else 325
	tray.custom_minimum_size.x = 0 if compact else 232
	heart_art.visible = not compact

func _refresh() -> void:
	list.clear()
	var category: String = CATEGORIES[categories.current_tab]
	var first_free := -1
	for id: String in model.items:
		var item: Dictionary = model.items[id]
		if item.category != category or int(model.inventory.get(id, 0)) <= 0:
			continue
		var index := list.item_count
		var icon: Texture2D = load(item.icon) if not str(item.icon).is_empty() and ResourceLoader.exists(item.icon) else null
		list.add_item("", icon)
		list.set_item_metadata(index, id)
		_update_row(index, id)
		var available := model.available(id)
		list.set_item_disabled(index, available == 0)
		if available > 0 and first_free < 0:
			first_free = index
		if id == selected and available > 0:
			list.select(index)
	if list.get_selected_items().is_empty():
		selected = ""
		if first_free >= 0:
			list.select(first_free)
			selected = list.get_item_metadata(first_free)
	_update_quantity()
	_update_totals()

func _update_row(index: int, id: String) -> void:
	var item: Dictionary = model.items[id]
	var held := int(model.reserved.get(id, 0))
	var count := int(selection.get(id, 0))
	var reserved_note := " · %d reserved" % held if held > 0 else ""
	var selected_note := " · %d selected" % count if count > 0 else ""
	list.set_item_text(index, "%s · %d available%s%s" % [
		item.name, model.available(id), reserved_note, selected_note])
	list.set_item_tooltip(index, "%s · %s%s\n%s" % [item.name, item.rarity, reserved_note, _unit_reward(id)])

func _unit_reward(id: String) -> String:
	var item: Dictionary = model.items[id]
	return "+%d Energy · +%d Knowledge each" % [model.unit_energy(id), Offerings.KNOWLEDGE_BY_RARITY[item.rarity]]

func _update_quantity() -> void:
	quantity.set_value_no_signal(0)
	quantity.max_value = model.available(selected)
	quantity.set_value_no_signal(selection.get(selected, 0))
	quantity.editable = not selected.is_empty() and quantity.max_value > 0
	quantity.visible = quantity.editable
	if not selected.is_empty():
		stock_detail.text = "%s\n%s" % [model.items[selected].name, _unit_reward(selected)]
	elif list.item_count == 0:
		stock_detail.text = "No parts of this type in storage."
	else:
		stock_detail.text = "All held parts of this type are reserved."

func _update_totals() -> void:
	review = model.quote(selection)
	var summary := PackedStringArray()
	var count := 0
	for id: String in selection:
		var amount := int(selection[id])
		count += amount
		summary.append("×%d   %s" % [amount, model.items[id].name])
	selected_parts.text = "No parts selected." if summary.is_empty() else "\n".join(summary)
	clear_offer.disabled = selection.is_empty()
	confirm_offer.disabled = review.is_empty()
	confirm_offer.text = "Confirm offering" if review.is_empty() else ("Offer %d %s" % [count, "part" if count == 1 else "parts"])
	growth_gain.text = "+%d Growth Energy" % review.get("energy", 0)
	knowledge_gain.text = "+%d Knowledge" % review.get("knowledge", 0)
	balances.text = "%d Growth Energy" % model.energy
	if knowledge_balance.is_valid():
		balances.text += "    ·    %d Knowledge" % int(knowledge_balance.call())

func _set_status(message: String = "") -> void:
	status.text = message
	status.visible = not message.is_empty()

func _confirm() -> void:
	if review.is_empty():
		return
	var gain: int = review.energy
	var knowledge: int = review.knowledge
	var accepted := bool(experimental_commit.call(review)) if experimental_commit.is_valid() else model.offer(review)
	selection.clear()
	if accepted:
		contributed.emit(knowledge)
		_set_status("Gained %d Growth Energy and %d Knowledge." % [gain, knowledge])
	else:
		_set_status("Offering changed. Select parts again.")
	_refresh()

func _offering_theme() -> Theme:
	var palette := RootUI.make_theme()
	var wood := RootUI.flat_style(Color("#2a1e17"), BORDER, 1, 5, 5)
	var active := RootUI.flat_style(Color("#503524"), EMBER, 1, 5, 5)
	palette.set_stylebox("panel", "AcceptDialog", RootUI.flat_style(Color("#1b1411"), BORDER, 1, 7, 9))
	palette.set_stylebox("panel", "ItemList", wood)
	palette.set_stylebox("selected", "ItemList", active)
	palette.set_stylebox("selected_focus", "ItemList", active)
	palette.set_stylebox("tab_selected", "TabBar", active)
	palette.set_stylebox("tab_unselected", "TabBar", wood)
	palette.set_stylebox("tab_hovered", "TabBar", active)
	palette.set_stylebox("normal", "Button", wood)
	palette.set_stylebox("hover", "Button", active)
	palette.set_stylebox("pressed", "Button", active)
	palette.set_stylebox("normal", "LineEdit", wood)
	palette.set_stylebox("focus", "LineEdit", active)
	palette.set_color("font_color", "Label", INK)
	palette.set_color("font_color", "ItemList", MUTED)
	palette.set_color("font_selected_color", "ItemList", INK)
	palette.set_color("default_color", "RichTextLabel", INK)
	palette.set_type_variation("OfferingButton", "Button")
	palette.set_stylebox("normal", "OfferingButton", RootUI.flat_style(Color("#bd8b61"), EMBER, 1, 5, 6))
	palette.set_stylebox("hover", "OfferingButton", RootUI.flat_style(EMBER, INK, 1, 5, 6))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		palette.set_color(state, "OfferingButton", Color("#22150e"))
	return palette
