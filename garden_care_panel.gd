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
var items: OptionButton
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
 items=OptionButton.new();add_child(items)
 items.item_selected.connect(func(_index):update_button())
 source_pick=OptionButton.new();source_pick.fit_to_longest_item=false;add_child(source_pick)
 apply=Button.new();add_child(apply)
 apply.pressed.connect(submit)
 _build_cabinet()
 status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(status)
 var close:=Button.new();close.text="Close · Esc";add_child(close)
 close.pressed.connect(func():_ui.close_panels())
func open(id: String) -> void:
 station=id;signature=""
 title.text=label(id)
 var archive:=id=="living_archive"
 archive_view.visible=archive;info.visible=not archive
 archive_refresh_at=0
 if archive:archive_view.open()
 var reclamation := id == "seed_archive"
 cabinet.visible = reclamation
 if reclamation:
  reclaim_submitted = false
  reclaim_initial_status = ""
  info.text = "Trade matching plant parts for a discovered seed."
  _refresh_cabinet([], [], {})
 items.visible = id == "monster_studies"
 source_pick.visible = items.visible
 apply.visible = items.visible
 apply.text = "Offer trophy"
 _fit_cabinet()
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
 if not _facts.has("discoveries"):return
 var known: Array=_facts.discoveries
 var counts: Array=_facts.counts
 var studied: Array=_facts.get("studied",[])
 var available: Dictionary = _facts.get("available", {})
 var costs: Array = _facts.get("reclamation_costs", [])
 var next:=str([station,counts,known,studied,available,costs])
 if next==signature:return
 signature=next
 if station == "seed_archive":
  _refresh_cabinet(known, costs, available)
  return
 var selected:=items.get_selected_id() if items.selected>=0 else -1
 items.clear()
 info.text="Offer one stored monster trophy. A first offering grants 4 Knowledge. Repeat offerings grant 1. At the Heart, shared trophies instead pay Knowledge and Growth Energy by rarity."
 for part in range(1,counts.size()):
  if counts[part]>0 and Parts.is_monster(part):
   var rarity: String=Items.get_item(Items.part_id(part)).rarity
   items.add_item("%s ×%d · Study %d K · Heart %d K + %d Energy"%[Parts.part_name(part),counts[part],
    1 if studied.has(part) else 4,Offerings.KNOWLEDGE_BY_RARITY[rarity],Offerings.GROWTH_BY_RARITY[rarity]],part)
 items.select(-1)
 items.disabled=items.item_count==0
 if items.item_count==0:
  info.text+="\nNo applicable stored materials."
 for index in items.item_count:
  if items.is_item_disabled(index):continue
  if items.selected<0 or items.get_item_id(index)==selected:items.select(index)
 update_button()
func update_button() -> void:
 var previous: Variant=source_pick.get_selected_metadata() if source_pick.selected>=0 else null
 source_pick.clear()
 if items.selected>=0 and not items.is_item_disabled(items.selected):
  var part := items.get_selected_id()
  var costs: Dictionary=_facts.get("available",{})
  var personal: int=costs.get("stash",Parts.empty_counts())[part]
  var shared: int=costs.get("shared",Parts.empty_counts())[part]
  var cost := 1
  for personal_used in range(cost+1):
   var shared_used:=cost-personal_used
   if personal_used>personal or shared_used>shared:continue
   var text: String="Shared: %d/%d available"%[shared_used,shared] if personal_used==0 else "Personal: %d/%d available"%[personal_used,personal] if shared_used==0 else "%d personal + %d shared"%[personal_used,shared_used]
   source_pick.add_item(text)
   source_pick.set_item_metadata(source_pick.item_count-1,personal_used)
  for index in source_pick.item_count:
   if source_pick.get_item_metadata(index)==previous:source_pick.select(index)
  if source_pick.item_count>0 and source_pick.selected<0:source_pick.select(0)
 source_pick.disabled=source_pick.item_count==0
 apply.disabled=source_pick.item_count==0
func submit() -> void:
 if station != "monster_studies" or apply.disabled:return
 var personal_used:=int(source_pick.get_selected_metadata())
 var source := "stash" if personal_used > 0 else "shared"
 requested.emit("garden_action", {"action": "care_offer_%d_%s" % [items.get_selected_id(), source]})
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
 get_tree().root.size_changed.connect(_fit_cabinet)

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

func _fit_cabinet() -> void:
 if station != "seed_archive":
  custom_minimum_size.x = 500
  return
 var root := get_tree().root
 var width := root.get_visible_rect().size.x
 var compact := root.size.x < 650 or width < 790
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
 _fit_cabinet()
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
