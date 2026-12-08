extends Node

# A read-only crop inspector and cosmetic bud; all commands use the Garden route.
const Seeds=preload("res://seed_catalog.gd")
const Parts=preload("res://weapon_parts.gd")
const Catalog=preload("res://garden_crop_catalog.gd")
const Growth=preload("res://cultivation_growth.gd")
const Rules = preload("res://garden_cultivation.gd")
const Style = preload("res://root_ui.gd")
const INK := Color("#f1e9d5")
const MUTED := Color("#c6b1a1")
const AMBER := Color("#ebc28f")
const BORDER := Color("#765744")
signal refresh_requested
signal requested(command: String, data: Dictionary)
var _stage: Node3D
var _ui: CanvasLayer
var _facts: Dictionary={}
func configure(stage: Node3D, ui: CanvasLayer) -> void:
 _stage=stage;_ui=ui
func present(facts: Dictionary) -> void:
 _facts=facts.duplicate(true)
var panel: PanelContainer
var title: Label
var description: Label
var outcome: Label
var enhanced: Button
var preserve: Button
var leave: Button
var flower: Button
var water: Button
var quick_water: Button
var harvest: Button
var icon: TextureRect
var markers: Dictionary={}
var slot:=-1
var serial:=-1
var context:=""
var waiting_until:=0
var last_request:=""
var last_bed: Dictionary={}
var wet_slots: Dictionary={}
var layout: VBoxContainer
var body_scroll: ScrollContainer
var columns: BoxContainer
var choices: HFlowContainer
var bed_caption: Label
var stage_caption: Label
var water_state: Label
var decision_heading: Label
var effects_note: Label
var confirm: Button
var cards := {}
var selected_action := ""
var painted_species := -1
func _ready() -> void:
 panel = _ui.create_overlay_panel(Color("#2a2019"), Vector2(24, 20))
 panel.set_meta("garden_interaction_panel", true)
 panel.hide()
 panel.theme = _crop_theme()
 layout = VBoxContainer.new()
 layout.add_theme_constant_override("separation", 10)
 panel.add_child(layout)
 var header := HBoxContainer.new()
 layout.add_child(header)
 var names := VBoxContainer.new()
 names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(names)
 title = Style.label(names, 28, INK)
 _serif(title)
 bed_caption = Style.label(names, 13, MUTED)
 stage_caption = Style.label(header, 14, AMBER)

 body_scroll = ScrollContainer.new()
 body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 body_scroll.follow_focus = true
 layout.add_child(body_scroll)
 columns = BoxContainer.new()
 columns.add_theme_constant_override("separation", 13)
 columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 body_scroll.add_child(columns)
 _build_status_card()
 _build_decisions()
 var footer := HBoxContainer.new()
 footer.alignment = BoxContainer.ALIGNMENT_END
 footer.add_theme_constant_override("separation", 8)
 layout.add_child(footer)
 Style.button(footer, "Close · Esc", func() -> void: _ui.close_panels())
 confirm = Style.button(footer, "Confirm care", _confirm_selection)
 confirm.theme_type_variation = &"CropConfirm"
 confirm.disabled = true
 panel.visibility_changed.connect(func() -> void:
  if not panel.visible:
   selected_action = "")
 get_tree().root.size_changed.connect(_fit_card)
 _fit_card()

 quick_water = Button.new()
 quick_water.text = "Water plant"
 quick_water.tooltip_text = "Use one vessel of Garden water to accelerate growth."
 quick_water.focus_mode = Control.FOCUS_NONE
 _ui.mount_prompt_control(quick_water)
 quick_water.hide()
 quick_water.pressed.connect(water_nearby)

func _build_status_card() -> void:
 var card := PanelContainer.new()
 card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 card.size_flags_stretch_ratio = 0.85
 card.add_theme_stylebox_override("panel", Style.flat_style(Color("#2f231d"), BORDER, 1, 7, 8))
 columns.add_child(card)
 var contents := VBoxContainer.new()
 contents.add_theme_constant_override("separation", 7)
 card.add_child(contents)
 var portrait := PanelContainer.new()
 portrait.add_theme_stylebox_override("panel", Style.flat_style(Color("#221a17"), BORDER, 1, 5, 3))
 contents.add_child(portrait)
 icon = TextureRect.new()
 icon.custom_minimum_size.y = 86
 icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 portrait.add_child(icon)
 outcome = Style.label(contents, 14, AMBER)
 outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 water_state = Style.label(contents, 13, MUTED)
 water_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 water = Style.button(contents, "Water crop", submit.bind("water_crop"))
 water.tooltip_text = "Use one vessel of Garden water."

func _build_decisions() -> void:
 var area := VBoxContainer.new()
 area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 area.size_flags_stretch_ratio = 1.60
 area.add_theme_constant_override("separation", 8)
 columns.add_child(area)
 decision_heading = Style.label(area, 22, INK)
 _serif(decision_heading)
 description = Style.label(area, 14, MUTED)
 description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 choices = HFlowContainer.new()
 choices.add_theme_constant_override("h_separation", 7)
 choices.add_theme_constant_override("v_separation", 7)
 area.add_child(choices)
 var group := ButtonGroup.new()
 leave = _choice("leave_bud", group)
 preserve = _choice("preserve_bud", group)
 enhanced = _choice("enhance_bud", group)
 harvest = _choice("harvest_crop", group)
 flower = _choice("flower_crop", group)
 effects_note = Style.label(area, 13, MUTED)
 effects_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _choice(action: String, group: ButtonGroup) -> Button:
 var result := Button.new()
 result.toggle_mode = true
 result.button_group = group
 result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 result.custom_minimum_size = Vector2(204, 91)
 result.pressed.connect(_select_choice.bind(action))
 choices.add_child(result)
 var content := VBoxContainer.new()
 content.mouse_filter = Control.MOUSE_FILTER_IGNORE
 content.alignment = BoxContainer.ALIGNMENT_CENTER
 content.add_theme_constant_override("separation", 3)
 result.add_child(content)
 content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 content.offset_left = 10
 content.offset_right = -10
 var heading := Style.label(content, 16, INK)
 var timing := Style.label(content, 13, MUTED)
 var reward := Style.label(content, 13, AMBER)
 for line in [heading, timing, reward]:
  line.mouse_filter = Control.MOUSE_FILTER_IGNORE
  line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 cards[action] = {"button": result, "title": heading, "timing": timing, "reward": reward}
 return result

func _render_choice(action: String, show: bool, pending: bool, label: String, timing: String, reward: String) -> void:
 var card: Dictionary = cards[action]
 card.button.visible = show
 card.button.disabled = pending
 card.title.text = label
 card.timing.text = timing
 card.reward.text = reward
 card.button.tooltip_text = "%s\n%s\n%s" % [label, timing, reward]

func _select_choice(action: String) -> void:
 var card: Dictionary = cards[action]
 if not panel.visible or not card.button.visible or card.button.disabled:
  return
 selected_action = action
 _update_confirmation()

func _update_confirmation() -> void:
 var card: Dictionary = cards.get(selected_action, {})
 for action in cards:
  cards[action].button.set_pressed_no_signal(action == selected_action)
 confirm.disabled = card.is_empty() or Time.get_ticks_msec() < waiting_until
 confirm.text = str(card.title.text) if not card.is_empty() else ("Confirm harvest" if int(last_bed.get("stage", 0)) == 3 else "Confirm care")

func _confirm_selection() -> void:
 if not confirm.disabled and not selected_action.is_empty() and cards[selected_action].button.visible:
  submit(selected_action)

func _fit_card() -> void:
 var root := get_tree().root
 var viewport := root.get_visible_rect().size
 var compact := root.size.x < 650 or viewport.x < 810
 layout.custom_minimum_size.x = maxf(0.0, minf(755.0 if compact else 830.0, viewport.x - 76.0))
 body_scroll.custom_minimum_size.y = minf(370.0 if compact else 272.0, maxf(120.0, viewport.y - 160.0))
 columns.vertical = compact
 icon.custom_minimum_size.y = 40 if compact else 86

func _serif(label: Label) -> void:
 var font := SystemFont.new()
 font.font_names = ["Georgia", "Noto Serif", "serif"]
 label.add_theme_font_override("font", font)

func _crop_theme() -> Theme:
 var theme := Style.make_theme()
 var wood := Style.flat_style(Color("#30251f"), BORDER, 1, 5, 6)
 var active := Style.flat_style(Color("#543c30"), AMBER, 1, 5, 6)
 theme.set_stylebox("normal", "Button", wood)
 theme.set_stylebox("hover", "Button", active)
 theme.set_stylebox("pressed", "Button", active)
 theme.set_stylebox("hover_pressed", "Button", active)
 theme.set_stylebox("disabled", "Button", wood)
 theme.set_color("font_color", "Button", INK)
 theme.set_color("font_pressed_color", "Button", AMBER)
 theme.set_color("font_disabled_color", "Button", MUTED)
 theme.set_type_variation("CropConfirm", "Button")
 theme.set_stylebox("normal", "CropConfirm", Style.flat_style(Color("#c49162"), AMBER, 1, 5, 6))
 theme.set_stylebox("hover", "CropConfirm", Style.flat_style(AMBER, INK, 1, 5, 6))
 for state in ["font_color", "font_hover_color", "font_focus_color"]:
  theme.set_color(state, "CropConfirm", Color("#23150e"))
 return theme


static func request(bed: Dictionary,action: String) -> Dictionary:
 return {"point":"bed_%d"%(int(bed.slot)+1),"action":action,"cycle":bed.cycle,"revision":int(bed.revision),"stage":int(bed.stage),"request":Crypto.new().generate_random_bytes(12).hex_encode()}
func flower_shortcut() -> void:
 refresh_requested.emit()
 var nearby: int=_facts.get("nearby_plot",-1)
 for bed in _facts.get("data",{}).get("beds",[]):
  if int(bed.slot)==nearby and bed.get("compatible",false):
   requested.emit("garden_action",{"action":"garden:"+JSON.stringify(request(bed,"flower_crop"))});return
func submit(action: String) -> void:
 if last_bed.is_empty() or Time.get_ticks_msec()<waiting_until:return
 last_request=action;waiting_until=Time.get_ticks_msec()+1200
 _update_confirmation()
 requested.emit("garden_action",{"action":"garden:"+JSON.stringify(request(last_bed,action))})
func marker(index: int) -> Node3D:
 var root:=Node3D.new();root.name="CropBud%d"%index;_stage.add_child(root);root.position=_stage.bed_position(index)+Vector3(.28,.72,.08)
 var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES);var path: Array[Vector3]=[]
 for step in 17:
  var t:=step/16.0;path.append(Vector3(-.12*sin(t*PI),-.45+t*.40,0))
 _stage.root_tube(surface,path,.028,.012)
 var stem:=MeshInstance3D.new();root.add_child(stem);stem.mesh=surface.commit();var bark:=ShaderMaterial.new();bark.shader=preload("res://assets/shaders/root_bark.gdshader");stem.material_override=bark
 for petal in 5:
  var bud:=MeshInstance3D.new();root.add_child(bud);var shape:=SphereMesh.new();shape.radius=.095;shape.height=.27;shape.radial_segments=16;shape.rings=8;bud.mesh=shape
  var angle:=petal*TAU/5;bud.position=Vector3(cos(angle)*.038,0,sin(angle)*.038);bud.rotation=Vector3(sin(angle)*.25,angle,cos(angle)*.25)
  var material:=StandardMaterial3D.new();material.albedo_color=Color("#d1c493");material.emission_enabled=true;material.emission=Color("#98af76");material.emission_energy_multiplier=.3;material.roughness=.65;bud.material_override=material
 return root
func _process(_delta: float) -> void:
 refresh_requested.emit()
 var data: Dictionary=_facts.get("data",{})
 var next_context: String=_facts.get("context","")
 if next_context!=context:
  context=next_context;serial=-1;slot=-1;waiting_until=0;last_bed={}
  if panel.visible:_ui.close_panels()
 var valid: bool=data.get("version",0)==2 and data.get("catalog","")==Catalog.signature
 var beds: Array=data.get("beds",[]) if valid else []
 var has_player: Array=[]
 for bed in beds:
  var index:=int(bed.slot);has_player.append(index)
  update_water(bed)
  var visible: bool=not _facts.get("wild",false) and (bed.get("available",false) or bed.get("preserved",false)) and _facts.get("position",Vector3.INF).distance_to(_stage.bed_position(index))<14 and not _ui.cinematic_active()
  if visible and not markers.has(index):markers[index]=marker(index)
  if markers.has(index):
   var model: Node3D=markers[index];model.visible=visible
   if _facts.get("development",false):model.position=_stage.bed_position(index)+Vector3(.28,.72,.08)
   var pulse:=1.0+.045*sin(Time.get_ticks_msec()/650.0) if _facts.get("motion",true) else 1.0
   model.scale=Vector3.ONE*pulse*(1.0 if bed.get("preserved",false) else .78)
 for index in markers:
  if not has_player.has(index):markers[index].hide()
 for index in wet_slots.keys():
  if not has_player.has(index):_stage.display_plot_water(index,false);wet_slots.erase(index)
 if not _facts.get("present",false) or _facts.get("wild",false) or not valid:
  if panel.visible:_ui.close_panels()
  return
 var focus: Dictionary=data.get("focus",{})
 if int(focus.get("serial",0))!=serial:
  serial=int(focus.get("serial",0));slot=int(focus.get("slot",-1))
  if slot>=0 and not _ui.is_overlay_open():_ui.toggle_external(panel)
 if not panel.visible:return
 var matching: Array=beds.filter(func(b):return int(b.slot)==slot)
 if matching.is_empty() or Vector3(_facts.get("position",Vector3.INF)).distance_to(_stage.bed_position(slot))>1.85:
  _ui.close_panels();return
 _render_crop(matching[0], data.get("spring_water", false))

func _render_crop(bed: Dictionary, has_water: bool) -> void:
 if bed.get("cycle", "") != last_bed.get("cycle", "") or bed.get("revision", 0) != last_bed.get("revision", -1) or bed.stage != last_bed.get("stage", -1):
  waiting_until = 0
  selected_action = ""
 last_bed = bed.duplicate(true)
 var species := int(bed.species)
 var definition: Dictionary = Seeds.DEFINITIONS[species]
 var mature := int(bed.stage) == 3
 var offer := bool(bed.get("available", false))
 var preserved := bool(bed.get("preserved", false))
 var pending := Time.get_ticks_msec() < waiting_until
 var rare_part := Parts.part_name(Parts.rare_part(species))
 var chance := roundi(float(bed.chance) * 100)
 var base_chance := roundi(float(bed.get("base_chance", bed.chance)) * 100)
 var preserve_chance := roundi(float(bed.get("preserve_chance", bed.chance)) * 100)
 var remaining := float(bed.remaining)
 var extra := float(bed.get("extra_seconds", 0.0))
 var rate := float(bed.get("growth_rate", 1.0))
 var opportunity := str(bed.get("opportunity", ""))
 var automatic := int(bed.get("auto_care", 0))
 var vital := float(bed.get("vital", 1.0))
 var seeds := int(bed.get("seeds", Rules.HARVEST_SEEDS))
 var pulse := Catalog.definition("deep_bud")
 title.text = definition.name
 bed_caption.text = "Cultivation Bed %d" % (slot + 1)
 stage_caption.text = ["Seed", "Sprout", "Young plant", "Ready to harvest"][int(bed.stage)]
 if species != painted_species:
  icon.texture = load("res://assets/ui/seeds/%s.png" % definition.id)
  painted_species = species
 outcome.text = "Ready now" if mature else "Time to harvest  %s\nGarden  %s   ·   Wilds  %s" % [
  Growth.time_text(remaining), Growth.time_text(float(bed.garden_remaining)), Growth.time_text(float(bed.wild_remaining))]
 outcome.text += "\nRare part chance  %d%%" % chance
 water_state.text = "Watered until harvest." if bed.get("watered", false) else "Watered by Living Sprinkler." if bed.get("sprinkler", false) else ""
 water_state.visible = not water_state.text.is_empty()
 water.visible = bool(bed.get("water_available", false)) and not mature
 water.disabled = pending or not has_water
 water.text = "Water crop · 1 vessel" if has_water else "Fill your watering vessel at Garden water"
 water.tooltip_text = "Watering lasts until harvest · %.2f× growth." % float(bed.get("water_rate", Growth.WATER_RATE))

 decision_heading.text = "Choose a harvest" if mature else "An unusual bud" if offer else "Crop care"
 description.text = Catalog.definition(opportunity).get("description", "") if offer else ""
 if mature:
  description.text = "Harvests go to shared Garden storage."
 elif preserved:
  description.text = "%s accepted. The bud is still developing." % ("Deep Pulse" if opportunity == "deep_bud" else "Patient Bud")
 elif not offer:
  description.text = "This crop is growing at %.2f× speed." % rate
 var notes := PackedStringArray(["%d familiarity per harvest" % int(bed.get("familiarity", 1))])
 if vital > 1.0:
  notes.append("Vital Roots ×%.2f growth" % vital)
 if automatic > 0:
  notes.append("Automatic bud care · %s" % ("enhanced" if automatic == 2 else "standard"))
 effects_note.text = " · ".join(notes)

 _render_choice("leave_bud", offer, pending, "Let it grow", "Ready in %s" % Growth.time_text(remaining),
  "%d%% chance of %s" % [base_chance, rare_part])
 _render_choice("preserve_bud", offer, pending, "Preserve the bud",
  "Ready in %s (+%s)" % [Growth.time_text(remaining + extra), Growth.time_text(extra)],
  "%d%% chance of %s" % [preserve_chance, rare_part])
 var pulse_time := float(definition.grow_seconds) * float(pulse.delay_fraction) / rate
 _render_choice("enhance_bud", offer and bool(bed.get("enhanced", false)), pending, "Deep Pulse",
  "Ready in %s (+%s)" % [Growth.time_text(remaining + pulse_time), Growth.time_text(pulse_time)],
  "Up to +%d percentage points" % roundi(float(pulse.rare_bonus) * 100))
 _render_choice("harvest_crop", mature, pending, "Harvest parts",
  "%d × %s" % [Rules.HARVEST_PARTS, Parts.part_name(int(definition.part))],
  "%d%% chance of %s" % [chance, rare_part])
 _render_choice("flower_crop", mature and bool(bed.get("compatible", false)) and bool(bed.get("flower_enabled", false)), pending,
  "Harvest seeds", "%d × %s seed%s" % [seeds, definition.name, "" if seeds == 1 else "s"],
  "Uses the crop without rolling for a rare part" if preserved else "Seeds to shared Garden storage")
 choices.visible = offer or mature
 confirm.visible = choices.visible
 if not selected_action.is_empty() and not cards[selected_action].button.visible:
  selected_action = ""
 _update_confirmation()


func nearby_crop(data: Dictionary) -> Dictionary:
 if not _facts.get("present",false) or _facts.get("wild",false) or _ui.is_overlay_open() or _ui.cinematic_active():return {}
 var nearby: int=_facts.get("nearby_plot",-1)
 for bed in data.get("beds",[]):
  if int(bed.slot)==nearby and int(bed.stage)<3:return bed
 return {}
func waterable_crop() -> Dictionary:
 var data: Dictionary=_facts.get("data",{})
 if not data.get("spring_water",false):return {}
 var bed:=nearby_crop(data)
 return bed if bed.get("water_available",false) else {}

func water_nearby() -> void:
 refresh_requested.emit()
 var bed:=waterable_crop()
 if not bed.is_empty():
  requested.emit("garden_action",{"action":"garden:"+JSON.stringify(request(bed,"water_crop"))})

func refresh_quick_water() -> void:
 refresh_requested.emit()
 quick_water.visible=not waterable_crop().is_empty()

func update_water(bed: Dictionary) -> void:
 var index:=int(bed.slot)
 var wet: bool=not _facts.get("wild",false) and (bed.get("watered",false) or bed.get("sprinkler",false))
 _stage.display_plot_water(index,wet)
 if wet:wet_slots[index]=true
 else:wet_slots.erase(index)
func _exit_tree() -> void:
 for model in markers.values():
  if is_instance_valid(model):model.queue_free()
 if is_instance_valid(_stage):
  for index in wet_slots:_stage.display_plot_water(index,false)
