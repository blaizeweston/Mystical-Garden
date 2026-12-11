extends VBoxContainer
# Station controls submit intents through the existing Garden command route.
const Offerings=preload("res://assets/terrain_m02/garden_offerings.gd")
const Items=preload("res://item_catalog.gd")
const Seeds=preload("res://seed_catalog.gd")
const Parts=preload("res://weapon_parts.gd")
const Style = preload("res://root_ui.gd")
const CABINET_INK := Color("#f2e7df")
const CABINET_MUTED := Color("#cbb6c3")
const CABINET_LILAC := Color("#debce2")
const CABINET_BORDER := Color("#655062")
const CABINET_CARD_HEIGHT := 102.0
const CABINET_CARD_GAP := 7.0
const OFFERING_ACCENT := Color("#e6b391")
const OFFERING_ROW_HEIGHT := 42

enum CabinetSort { RARITY, NAME }
signal refresh_requested(station: String)
signal requested(command: String, data: Dictionary)
var _ui: CanvasLayer
var _facts: Dictionary={}
func configure(ui: CanvasLayer) -> void:_ui=ui
func present(facts: Dictionary) -> void:_facts=facts.duplicate(true)
var archive_view := preload("res://living_archive_view.gd").new()
var archive_refresh_at := 0
var station: String=""
var title: Label
var info: Label
var status: Label
var ledger: VBoxContainer
var trophy_scroll: ScrollContainer
var trophy_list: VBoxContainer
var trophy_empty: Label
var offering_knowledge: Label
var trophy_offer: PanelContainer
var trophy_name: Label
var trophy_study: Label
var offering_reward: Label
var offering_only_source: Label
var offering_balance: Label
var offering_heart: Label
var trophies := {}
var selected_trophy := -1
var trophies_drawn := false
var source_pick: OptionButton
var apply: Button
var signature: String=""
var cabinet: BoxContainer
var cabinet_grid: GridContainer
var cabinet_scroll: ScrollContainer
var cabinet_sort: OptionButton
var cabinet_empty: Label
var exchange: PanelContainer
var part_art: TextureRect
var seed_art: TextureRect
var part_caption: Label
var seed_caption: Label
var reclaim_sources: OptionButton
var sole_source: Label
var balance: Label
var reclaim_button: Button
var reclaimable := {}
var selected_seed := -1
var reclaim_submitted := false
var reclaim_initial_status := ""
static func label(id: String) -> String:
 return {"seed_archive":"Reclamation Altar","monster_studies":"Offering Altar","living_archive":"Living Archive"}.get(id,"")
func _ready() -> void:
 custom_minimum_size.x=500
 add_theme_constant_override("separation",12)
 title=Label.new();title.add_theme_font_size_override("font_size",23);add_child(title)
 info=Label.new();info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(info)
 add_child(archive_view);archive_view.hide()
 _build_offering_ledger()
 _build_cabinet()
 status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(status)
 var close:=Button.new();close.text="Close · Esc";add_child(close)
 close.pressed.connect(func():_ui.close_panels())
func open(id: String) -> void:
 station=id;signature=""
 title.text=label(id)
 var archive:=id=="living_archive"
 archive_view.visible=archive
 info.visible=id=="seed_archive"
 archive_refresh_at=0
 if archive:archive_view.open()
 var reclamation := id == "seed_archive"
 cabinet.visible = reclamation
 if reclamation:
  reclaim_submitted = false
  reclaim_initial_status = ""
  info.text = "Trade matching plant parts for a discovered seed."
  _refresh_cabinet([], [], {})
 ledger.visible = id == "monster_studies"
 if ledger.visible:
  offering_knowledge.hide()
  selected_trophy = -1
  trophies_drawn = false
  _refresh_trophies({}, [])
 _fit_station()
 refresh()
func refresh() -> void:
 if station=="living_archive":
  if Time.get_ticks_msec()<archive_refresh_at:return
  archive_refresh_at=Time.get_ticks_msec()+1000
 refresh_requested.emit(station)
 if not _facts.get("present",false):return
 var message := str(_facts.get("status", ""))
 status.text = message if station != "seed_archive" or (reclaim_submitted and message != reclaim_initial_status) else ""
 status.visible = station != "seed_archive" or not status.text.is_empty()
 if station=="living_archive":
  archive_view.present(_facts.get("records",{}))
  return
 var available: Dictionary = _facts.get("available", {})
 if station == "monster_studies":
  offering_knowledge.visible = _facts.has("knowledge")
  offering_knowledge.text = "Available Knowledge  %d" % int(_facts.get("knowledge", 0))
  _refresh_trophies(available, _facts.get("studied", []))
  return
 if not _facts.has("discoveries"):return
 var known: Array=_facts.discoveries
 var costs: Array = _facts.get("reclamation_costs", [])
 var next:=str([known,available,costs])
 if next==signature:return
 signature=next
 _refresh_cabinet(known, costs, available)

func _build_offering_ledger() -> void:
 ledger = VBoxContainer.new()
 ledger.add_theme_constant_override("separation", 8)
 var theme := Style.make_theme()
 var base := Style.flat_style(Color("#2b201a"), Color("#62473a"), 1, 6, 6)
 var selected := Style.flat_style(Color("#473028"), OFFERING_ACCENT, 1, 6, 6)
 for state in ["normal", "disabled"]:
  theme.set_stylebox(state, "Button", base)
 for state in ["hover", "pressed", "hover_pressed"]:
  theme.set_stylebox(state, "Button", selected)
 theme.set_stylebox("panel", "PopupMenu", base)
 theme.set_stylebox("hover", "PopupMenu", selected)
 ledger.theme = theme
 add_child(ledger)
 ledger.hide()

 var header := HBoxContainer.new()
 ledger.add_child(header)
 var heading := Style.label(header, 19, CABINET_INK)
 heading.text = "Unstudied trophies"
 heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 offering_knowledge = Style.label(header, 15, OFFERING_ACCENT)
 offering_knowledge.hide()
 trophy_empty = Style.label(ledger, 15, CABINET_INK)
 trophy_empty.text = "Bring a trophy this Garden hasn’t studied yet."
 trophy_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 trophy_scroll = ScrollContainer.new()
 trophy_scroll.follow_focus = true
 trophy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 ledger.add_child(trophy_scroll)
 trophy_list = VBoxContainer.new()
 trophy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 trophy_list.add_theme_constant_override("separation", 4)
 trophy_scroll.add_child(trophy_list)

 trophy_offer = PanelContainer.new()
 trophy_offer.add_theme_stylebox_override("panel", Style.flat_style(Color("#382720"), Color("#996c54"), 1, 7, 8))
 ledger.add_child(trophy_offer)
 var details := VBoxContainer.new()
 details.add_theme_constant_override("separation", 6)
 trophy_offer.add_child(details)
 var quote := HBoxContainer.new()
 details.add_child(quote)
 var titles := VBoxContainer.new()
 titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 quote.add_child(titles)
 trophy_name = Style.label(titles, 19, CABINET_INK)
 trophy_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 trophy_study = Style.label(titles, 13, CABINET_INK)
 offering_reward = Style.label(quote, 21, OFFERING_ACCENT)
 offering_reward.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 var source_label := Style.label(details, 13, CABINET_INK)
 source_label.text = "Take one from"
 source_pick = OptionButton.new()
 source_pick.fit_to_longest_item = false
 source_pick.accessibility_name = "Trophy storage source"
 source_pick.item_selected.connect(func(_index: int): _show_offering_balance())
 details.add_child(source_pick)
 offering_only_source = Style.label(details, 15, CABINET_INK)
 offering_balance = Style.label(details, 14, CABINET_INK)
 offering_heart = Style.label(details, 13, Color("#cdb5a2"))
 offering_heart.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 apply = Style.button(details, "Study trophy", submit)
 var confirmation := Style.flat_style(OFFERING_ACCENT, OFFERING_ACCENT, 1, 6, 6)
 apply.add_theme_stylebox_override("normal", confirmation)
 apply.add_theme_stylebox_override("hover", Style.flat_style(OFFERING_ACCENT.lightened(0.12), OFFERING_ACCENT, 1, 6, 6))
 apply.add_theme_stylebox_override("pressed", Style.flat_style(OFFERING_ACCENT.darkened(0.1), OFFERING_ACCENT, 1, 6, 6))
 for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
  apply.add_theme_color_override(state, Color("#261912"))

func _refresh_trophies(available: Dictionary, studied: Array) -> void:
 var personal: Array = available.get("stash", [])
 var shared: Array = available.get("shared", [])
 var next := {}
 for part in range(1, maxi(personal.size(), shared.size())):
  if not Parts.is_monster(part) or studied.has(part):
   continue
  var own := _free_parts(personal, part)
  var garden := _free_parts(shared, part)
  if own + garden > 0:
   next[part] = {"stash": own, "shared": garden, "reward": Offerings.study_knowledge(Parts.DEFINITIONS[part].rarity)}
 if trophies_drawn and next == trophies:
  return
 trophies_drawn = true
 trophies = next
 var ordered := trophies.keys()
 ordered.sort_custom(func(a: int, b: int): return Parts.part_name(a).naturalnocasecmp_to(Parts.part_name(b)) < 0)
 var focus := get_viewport().gui_get_focus_owner()
 var restore_focus := is_instance_valid(focus) and trophy_list.is_ancestor_of(focus)
 for child in trophy_list.get_children():
  trophy_list.remove_child(child)
  child.queue_free()
 var previous := selected_trophy
 if not trophies.has(selected_trophy):
  selected_trophy = int(ordered[0]) if not ordered.is_empty() else -1
  trophy_scroll.scroll_vertical = 0
 var group := ButtonGroup.new()
 for part: int in ordered:
  var button := _trophy_row(part, group, trophies[part])
  if part == selected_trophy:
   button.set_pressed_no_signal(true)
   if restore_focus:
    button.grab_focus.call_deferred()
 trophy_empty.visible = trophies.is_empty()
 trophy_scroll.visible = not trophy_empty.visible
 _fit_station()
 _show_offering(previous == selected_trophy)

func _trophy_row(part: int, group: ButtonGroup, quote: Dictionary) -> Button:
 var button := Button.new()
 button.toggle_mode = true
 button.button_group = group
 button.custom_minimum_size.y = OFFERING_ROW_HEIGHT
 button.set_meta("trophy_part", part)
 button.accessibility_name = "%s, %d personal, %d shared, %d Knowledge" % [
  Parts.part_name(part), quote.stash, quote.shared, quote.reward]
 trophy_list.add_child(button)
 var row := HBoxContainer.new()
 row.mouse_filter = Control.MOUSE_FILTER_IGNORE
 row.add_theme_constant_override("separation", 8)
 button.add_child(row)
 row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 row.offset_left = 10
 row.offset_right = -10
 var art := _material_art(row, 31)
 art.custom_minimum_size.x = 32
 art.texture = _item_art(Items.part_id(part))
 var name_label := Style.label(row, 15, CABINET_INK)
 name_label.text = Parts.part_name(part)
 name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var held := Style.label(row, 13, Color("#cdb5a2"))
 held.text = "%d personal · %d shared" % [quote.stash, quote.shared]
 held.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 held.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var gain := Style.label(row, 14, OFFERING_ACCENT)
 gain.text = "+%d Knowledge" % quote.reward
 gain.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
 button.tooltip_text = button.accessibility_name
 button.pressed.connect(func():
  var keep_source := selected_trophy == part
  selected_trophy = part
  _show_offering(keep_source))
 return button

func _show_offering(keep_source: bool) -> void:
 var previous: Variant = source_pick.get_selected_metadata() if keep_source and source_pick.selected >= 0 else null
 source_pick.clear()
 var quote: Dictionary = trophies.get(selected_trophy, {})
 trophy_offer.visible = not quote.is_empty()
 apply.disabled = quote.is_empty()
 if quote.is_empty():
  return
 trophy_name.text = Parts.part_name(selected_trophy)
 trophy_study.text = "Once per Garden"
 offering_reward.text = "+%d Knowledge" % quote.reward
 for source in ["shared", "stash"]:
  if quote[source] <= 0:
   continue
  source_pick.add_item("%s · %d available" % ["Personal stash" if source == "stash" else "Shared Garden", quote[source]])
  source_pick.set_item_metadata(source_pick.item_count - 1, source)
  if source == previous:
   source_pick.select(source_pick.item_count - 1)
 if source_pick.selected < 0:
  source_pick.select(0)
 source_pick.visible = source_pick.item_count > 1
 offering_only_source.visible = not source_pick.visible
 offering_only_source.text = source_pick.get_item_text(0)
 var rarity: String = Items.get_item(Items.part_id(selected_trophy)).rarity
 offering_heart.text = "At the Heart, a shared trophy gives %d Knowledge and %d Growth Energy." % [
  Offerings.KNOWLEDGE_BY_RARITY[rarity], Offerings.GROWTH_BY_RARITY[rarity]]
 _show_offering_balance()

func _show_offering_balance() -> void:
 if source_pick.selected < 0 or not trophies.has(selected_trophy):
  return
 var source: String = source_pick.get_selected_metadata()
 var stock: int = trophies[selected_trophy][source]
 offering_balance.text = "%d → %d available after offering" % [stock, stock - 1]

func submit() -> void:
 if station != "monster_studies" or apply.disabled or source_pick.selected < 0:
  return
 var source: String = source_pick.get_selected_metadata()
 requested.emit("garden_action", {"action": "care_offer_%d_%s" % [selected_trophy, source]})
 refresh()


func _build_cabinet() -> void:
 cabinet = BoxContainer.new()
 cabinet.add_theme_constant_override("separation", 12)
 cabinet.theme = _cabinet_theme()
 add_child(cabinet)
 cabinet.hide()
 var inventory := VBoxContainer.new()
 inventory.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 cabinet.add_child(inventory)
 var header := HFlowContainer.new()
 header.add_theme_constant_override("h_separation", 8)
 inventory.add_child(header)
 var heading := Style.label(header, 20, CABINET_INK)
 heading.text = "Reclaimable seeds"
 heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 cabinet_sort = OptionButton.new()
 cabinet_sort.add_item("Rarity · Rarest first", CabinetSort.RARITY)
 cabinet_sort.add_item("Name · A–Z", CabinetSort.NAME)
 cabinet_sort.tooltip_text = "Sort reclaimable seeds"
 cabinet_sort.item_selected.connect(func(_index: int) -> void:
  cabinet_scroll.scroll_vertical = 0
  _draw_cabinet())
 header.add_child(cabinet_sort)
 cabinet_empty = Style.label(inventory, 15, CABINET_MUTED)
 cabinet_empty.text = "No seeds can be reclaimed with the available parts."
 cabinet_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 cabinet_scroll = ScrollContainer.new()
 cabinet_scroll.follow_focus = true
 cabinet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 inventory.add_child(cabinet_scroll)
 cabinet_grid = GridContainer.new()
 cabinet_grid.columns = 2
 cabinet_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 cabinet_grid.add_theme_constant_override("h_separation", 7)
 cabinet_grid.add_theme_constant_override("v_separation", int(CABINET_CARD_GAP))
 cabinet_scroll.add_child(cabinet_grid)

 exchange = PanelContainer.new()
 exchange.add_theme_stylebox_override("panel", Style.flat_style(Color("#2d222e"), CABINET_BORDER, 1, 7, 8))
 exchange.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 cabinet.add_child(exchange)
 var details := VBoxContainer.new()
 details.add_theme_constant_override("separation", 7)
 exchange.add_child(details)
 var art := HBoxContainer.new()
 art.add_theme_constant_override("separation", 8)
 details.add_child(art)
 var input := VBoxContainer.new()
 input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 art.add_child(input)
 part_art = _material_art(input, 58)
 part_caption = _material_caption(input)
 var arrow := Style.label(art, 25, CABINET_LILAC)
 arrow.text = "→"
 arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 var output := VBoxContainer.new()
 output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 art.add_child(output)
 seed_art = _material_art(output, 58)
 seed_caption = _material_caption(output)
 var use_parts := Style.label(details, 13, CABINET_MUTED)
 use_parts.text = "Use parts from"
 reclaim_sources = OptionButton.new()
 reclaim_sources.fit_to_longest_item = false
 reclaim_sources.item_selected.connect(func(_index: int) -> void: _update_exchange())
 details.add_child(reclaim_sources)
 sole_source = Style.label(details, 14, CABINET_INK)
 sole_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 details.add_child(HSeparator.new())
 balance = Style.label(details, 14, CABINET_LILAC)
 balance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 reclaim_button = Style.button(details, "Reclaim seed", _submit_reclamation)
 reclaim_button.theme_type_variation = &"ReclamationConfirm"
 reclaim_button.disabled = true
 exchange.hide()
 get_tree().root.size_changed.connect(_fit_station)

func _material_art(parent: Control, pixels: int) -> TextureRect:
 var art := TextureRect.new()
 art.custom_minimum_size.y = pixels
 art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(art)
 return art

func _material_caption(parent: Control) -> Label:
 var caption := Style.label(parent, 13, CABINET_INK)
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return caption

func _fit_station() -> void:
 var root := get_tree().root
 var width := root.get_visible_rect().size.x
 var compact := root.size.x < 650 or width < 790
 if station == "monster_studies":
  custom_minimum_size.x = maxf(0, minf(680.0 if compact else 770.0, width - 58.0))
  var rows := trophy_list.get_child_count()
  trophy_scroll.custom_minimum_size.y = minf(133.0 if compact else 225.0, maxi(0, rows * 46 - 4))
  return
 if station != "seed_archive":
  custom_minimum_size.x = 500
  return
 custom_minimum_size.x = maxf(0, minf(700.0 if compact else 810.0, width - 58.0))
 cabinet.vertical = compact
 cabinet_grid.columns = 3 if compact else 2
 var rows := ceili(cabinet_grid.get_child_count() / float(cabinet_grid.columns))
 cabinet_scroll.custom_minimum_size.y = minf(213.0 if compact else 290.0,
  maxf(0.0, rows * (CABINET_CARD_HEIGHT + CABINET_CARD_GAP) - CABINET_CARD_GAP))
 part_art.custom_minimum_size.y = 38 if compact else 58
 seed_art.custom_minimum_size.y = part_art.custom_minimum_size.y

func _refresh_cabinet(known: Array, costs: Array, available: Dictionary) -> void:
 reclaimable.clear()
 var personal: Array = available.get("stash", [])
 var shared: Array = available.get("shared", [])
 var count := mini(Seeds.NAMES.size(), mini(known.size(), costs.size()))
 for species in count:
  if not known[species]:
   continue
  var part := int(Seeds.DEFINITIONS[species].part)
  var cost := int(costs[species])
  var personal_free := _free_parts(personal, part)
  var shared_free := _free_parts(shared, part)
  if cost < 1 or personal_free + shared_free < cost:
   continue
  reclaimable[species] = {"part": part, "cost": cost, "shared": shared_free, "personal": personal_free}
 _draw_cabinet()

func _draw_cabinet() -> void:
 var focus := get_viewport().gui_get_focus_owner()
 var restore_focus := is_instance_valid(focus) and cabinet_grid.is_ancestor_of(focus)
 for child in cabinet_grid.get_children():
  cabinet_grid.remove_child(child)
  child.queue_free()
 var ordered := reclaimable.keys()
 ordered.sort_custom(_seed_comes_before)
 var group := ButtonGroup.new()
 var card_buttons := {}
 for species: int in ordered:
  card_buttons[species] = _add_reclaimable_seed(species, group, reclaimable[species])
 var previous := selected_seed
 if not reclaimable.has(selected_seed):
  selected_seed = int(ordered[0]) if not ordered.is_empty() else -1
  cabinet_scroll.scroll_vertical = 0
 if selected_seed >= 0:
  card_buttons[selected_seed].set_pressed_no_signal(true)
  if restore_focus:
   card_buttons[selected_seed].grab_focus.call_deferred()
 cabinet_empty.visible = reclaimable.is_empty()
 cabinet_sort.visible = not cabinet_empty.visible
 cabinet_scroll.visible = not cabinet_empty.visible
 _fit_station()
 _show_exchange(previous == selected_seed)

func _seed_comes_before(left: int, right: int) -> bool:
 if cabinet_sort.get_selected_id() == CabinetSort.RARITY:
  var left_rank := Items.RARITIES.find(Seeds.DEFINITIONS[left].rarity)
  var right_rank := Items.RARITIES.find(Seeds.DEFINITIONS[right].rarity)
  if left_rank != right_rank:
   return left_rank > right_rank
 var comparison := str(Seeds.NAMES[left]).naturalnocasecmp_to(str(Seeds.NAMES[right]))
 return left < right if comparison == 0 else comparison < 0

func _free_parts(parts: Array, index: int) -> int:
 return maxi(0, int(parts[index])) if index >= 0 and index < parts.size() else 0

func _add_reclaimable_seed(species: int, group: ButtonGroup, quote: Dictionary) -> Button:
 var tile := Button.new()
 tile.toggle_mode = true
 tile.button_group = group
 tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 tile.custom_minimum_size = Vector2(101, CABINET_CARD_HEIGHT)
 tile.set_meta("seed_species", species)
 tile.tooltip_text = "%s · %d parts\nShared %d · Personal %d" % [
  Seeds.NAMES[species], quote.cost, quote.shared, quote.personal]
 tile.pressed.connect(func() -> void:
  var keep_split := selected_seed == species
  selected_seed = species
  _show_exchange(keep_split))
 cabinet_grid.add_child(tile)
 var body := VBoxContainer.new()
 body.mouse_filter = Control.MOUSE_FILTER_IGNORE
 body.alignment = BoxContainer.ALIGNMENT_CENTER
 body.add_theme_constant_override("separation", 2)
 tile.add_child(body)
 body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _material_art(body, 41).texture = _item_art(Items.seed_id(species))
 var seed_name := _material_caption(body)
 seed_name.text = Seeds.NAMES[species]
 seed_name.autowrap_mode = TextServer.AUTOWRAP_OFF
 seed_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 var rarity := _material_caption(body)
 rarity.text = Seeds.DEFINITIONS[species].rarity
 rarity.add_theme_font_size_override("font_size", 12)
 rarity.add_theme_color_override("font_color", Items.color(Items.seed_id(species)))
 var stock := _material_caption(body)
 stock.text = "%d parts · %d available" % [quote.cost, int(quote.shared) + int(quote.personal)]
 stock.add_theme_font_size_override("font_size", 12)
 stock.add_theme_color_override("font_color", CABINET_MUTED)
 return tile

func _item_art(id: String) -> Texture2D:
 var path := str(Items.get_item(id).get("icon", ""))
 return load(path) if not path.is_empty() and ResourceLoader.exists(path) else null

func _show_exchange(keep_split: bool) -> void:
 var previous: int = int(reclaim_sources.get_selected_metadata()) if keep_split and reclaim_sources.selected >= 0 else -1
 reclaim_sources.clear()
 var quote: Dictionary = reclaimable.get(selected_seed, {})
 exchange.visible = not quote.is_empty()
 reclaim_button.disabled = quote.is_empty()
 if quote.is_empty():
  return
 var species_name: String = Seeds.NAMES[selected_seed]
 part_art.texture = _item_art(Items.part_id(quote.part))
 seed_art.texture = _item_art(Items.seed_id(selected_seed))
 part_caption.text = "%d × %s parts" % [quote.cost, species_name]
 seed_caption.text = "1 × %s seed" % species_name
 var first := maxi(0, int(quote.cost) - int(quote.shared))
 var last := mini(int(quote.cost), int(quote.personal))
 for personal_used in range(first, last + 1):
  var shared_used := int(quote.cost) - personal_used
  var split_label := "%d shared + %d personal" % [shared_used, personal_used]
  if personal_used == 0:
   split_label = "Shared Garden · %d parts" % shared_used
  elif shared_used == 0:
   split_label = "Personal stash · %d parts" % personal_used
  reclaim_sources.add_item(split_label)
  reclaim_sources.set_item_metadata(reclaim_sources.item_count - 1, personal_used)
 reclaim_sources.select(previous - first if previous >= first and previous <= last else 0)
 reclaim_sources.visible = reclaim_sources.item_count > 1
 sole_source.visible = not reclaim_sources.visible
 sole_source.text = reclaim_sources.get_item_text(0)
 _update_exchange()

func _update_exchange() -> void:
 var quote: Dictionary = reclaimable.get(selected_seed, {})
 if quote.is_empty() or reclaim_sources.selected < 0:
  return
 var personal := int(reclaim_sources.get_selected_metadata())
 var shared := int(quote.cost) - personal
 balance.text = "Shared parts after   %d → %d\nPersonal parts after   %d → %d\nSend seed to   %s" % [
  quote.shared, int(quote.shared) - shared, quote.personal, int(quote.personal) - personal,
  "Personal stash" if shared == 0 else "Shared Garden"]

func _submit_reclamation() -> void:
 if station != "seed_archive" or reclaim_button.disabled or reclaim_sources.selected < 0:
  return
 var personal := int(reclaim_sources.get_selected_metadata())
 if not reclaim_submitted:
  reclaim_initial_status = str(_facts.get("status", ""))
  reclaim_submitted = true
 requested.emit("garden_action", {"action": "care_reclaim_%d_%d" % [selected_seed, personal]})
 refresh()

func _cabinet_theme() -> Theme:
 var palette := Style.make_theme()
 var wood := Style.flat_style(Color("#2d222e"), CABINET_BORDER, 1, 5, 6)
 var active := Style.flat_style(Color("#493448"), CABINET_LILAC, 1, 5, 6)
 palette.set_stylebox("normal", "Button", wood)
 palette.set_stylebox("hover", "Button", active)
 palette.set_stylebox("pressed", "Button", active)
 palette.set_stylebox("hover_pressed", "Button", active)
 palette.set_stylebox("panel", "PopupMenu", wood)
 palette.set_stylebox("hover", "PopupMenu", active)
 palette.set_color("font_color", "Button", CABINET_INK)
 palette.set_color("font_pressed_color", "Button", CABINET_LILAC)
 palette.set_type_variation("ReclamationConfirm", "Button")
 palette.set_stylebox("normal", "ReclamationConfirm", Style.flat_style(Color("#bd97be"), CABINET_LILAC, 1, 5, 6))
 palette.set_stylebox("hover", "ReclamationConfirm", Style.flat_style(CABINET_LILAC, CABINET_INK, 1, 5, 6))
 for state in ["font_color", "font_hover_color", "font_focus_color"]:
  palette.set_color(state, "ReclamationConfirm", Color("#26182a"))
 return palette
