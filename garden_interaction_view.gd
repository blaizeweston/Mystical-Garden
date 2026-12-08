extends Node

# Read-only rendering and intent submission. Never mutates Garden progression.
const Guidance=preload("res://ui/gameplay/world_guidance.gd")
signal refresh_requested(kind: String, selection: Dictionary)
signal interfaces_requested
signal requested(command: String, data: Dictionary)
var _stage: Node3D
var _ui: CanvasLayer
var _facts: Dictionary={}
func configure(stage: Node3D, ui: CanvasLayer) -> void:
 _stage=stage;_ui=ui
func present_feature(kind: String, facts: Dictionary) -> void:
 match kind:
  "interaction":_facts=facts.duplicate(true)
  "crop":get_node("Crops").present(facts)
  "station":station_controls.present(facts)
  "ambience":get_node("Ambience").present(facts)
  "cinematic":get_node("GrowthScenes").present(facts)
func refresh_feature(kind: String, selection: Dictionary={}) -> void:
 refresh_requested.emit(kind,selection)
func capture_interfaces(layers: Array) -> void:
 get_node("GrowthScenes").capture_interfaces(layers)
func flower_shortcut() -> void:
 get_node("Crops").flower_shortcut()

func water_shortcut() -> void:
 get_node("Crops").water_nearby()

func water_shortcut_visible() -> bool:
 return InputMap.has_action("water_plant") and not InputMap.action_get_events("water_plant").is_empty() \
  and not get_node("Crops").waterable_crop().is_empty()

var station_panel: PanelContainer
var station_controls: Control
var focus_serial := -1
var projection_context := ""
func _ready() -> void:
 station_panel=_ui.create_overlay_panel(Color("#14262b"),Vector2(22,20))
 station_panel.set_meta("garden_interaction_panel",true);station_panel.hide()
 station_controls=preload("res://garden_care_panel.gd").new()
 station_controls.configure(_ui)
 station_controls.refresh_requested.connect(func(station: String):refresh_feature("station",{"station":station}))
 station_controls.requested.connect(requested.emit)
 station_panel.add_child(station_controls)
 var scenes=preload("res://garden_growth_view.gd").new()
 scenes.name="GrowthScenes";scenes.configure(_stage)
 scenes.refresh_requested.connect(func():refresh_feature("cinematic"))
 scenes.interfaces_requested.connect(interfaces_requested.emit)
 scenes.requested.connect(requested.emit)
 add_child(scenes)
 _ui.bind_cinematic(scenes)
 var crops=preload("res://garden_crop_view.gd").new();crops.configure(_stage,_ui);crops.name="Crops"
 crops.refresh_requested.connect(func():refresh_feature("crop"));crops.requested.connect(requested.emit);add_child(crops)
 var ambience=preload("res://garden_ambience.gd").new();ambience.configure(_stage);ambience.name="Ambience"
 ambience.refresh_requested.connect(func():refresh_feature("ambience"));add_child(ambience)
func _process(_delta: float) -> void:
 if not is_instance_valid(_stage):return
 refresh_feature("interaction")
 if _facts.is_empty():return
 var context: String=_facts.get("context","")
 var focus: Dictionary=_facts.get("focus",{})
 if context!=projection_context:
  focus_serial=int(focus.get("serial",0)) if not projection_context.is_empty() else -1
  projection_context=context
  if station_panel.visible:_ui.close_panels()
 if _facts.get("wild",false) or not _facts.get("present",false):
  if station_panel.visible:_ui.close_panels()
  return
 var near_stations: Array=_facts.get("near_stations",[])
 if int(focus.get("serial",0))!=focus_serial:
  focus_serial=int(focus.get("serial",0))
  var target: String=str(focus.get("point",""))
  if near_stations.has(target):
   station_controls.open(target)
   if not station_panel.visible:_ui.toggle_external(station_panel)
 if station_panel.visible:
  if not near_stations.has(station_controls.station):_ui.close_panels()
  else:station_controls.refresh()
func nearby_interaction() -> Dictionary:
 get_node("Crops").refresh_quick_water()
 refresh_feature("interaction")
 if _facts.get("wild",false) or _ui.is_overlay_open():
  return {}
 var station: String=_facts.get("nearest_station","")
 if not station.is_empty():
  return Guidance.cue(station_controls.label(station),"Use",_stage.station_position(station),1.85,1.1)
 var bank: Vector3=_facts.get("water_bank",Vector3.INF)
 if not bank.is_finite():return {}
 return Guidance.cue("Garden water","Fill watering vessel",bank,1.2,.72)
