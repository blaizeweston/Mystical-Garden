extends Node

# Presentation only. The host commits the expansion; each viewer acknowledges their own scene.
const RootArt=preload("res://assets/terrain_m02/garden_heart_roots.gd")
const Stage=preload("res://stage.gd")
const Layout=preload("res://garden_layout.gd")
const Water=preload("res://garden_water.gd")
const UIStyle = preload("res://root_ui.gd")
const Settings = preload("res://app_settings.gd")
const DURATION:=8.8
const FORM_START_SECONDS:=5.5
const FORM_DURATION_SECONDS:=1.6
const ACK_RETRY_SECONDS:=1.0
signal refresh_requested
signal interfaces_requested
signal requested(command: String, data: Dictionary)
var _stage: Node3D
var _points: Dictionary={}
var _facts: Dictionary={}
var _interface_layers: Array[CanvasLayer]=[]
var force_playback:=false
var _event: Dictionary={}
## Detached inspection; no caller receives writable playback state.
var event: Dictionary:
 get: return _event.duplicate(true)
var elapsed: float:
 get: return _elapsed
var _elapsed:=0.0
var target:=Vector3.ZERO
var tip:=Vector3.ZERO
var layer: CanvasLayer
var curtain: Control
var caption: Label
var letterbox: Control
var opening_shade: TextureRect
var skip: Button
var root_mesh: MeshInstance3D
var glow: MeshInstance3D
var restored: Dictionary={}
var _waiting_sequence:=-1
var _retry:=0.0
var _growth_path: Curve3D
var hud_layers: Dictionary={}
var world_labels: Dictionary={}
var _source_context:=""
var _expansion_route: Curve3D
const EXPANSION_DURATION:=5.0
## Only presentation nodes cross this boundary; never Game or mutable actors.
func configure(stage: Node3D, points: Dictionary) -> void:
 _stage=stage;_points=points.duplicate()
func present(facts: Dictionary) -> void:
 _facts=facts.duplicate(true)
 if _facts.get("pending") is Array:
  _facts.pending=_facts.pending.filter(func(value):return value is Dictionary and value.get("kind","")!="return")
func capture_interfaces(layers: Array) -> void:
 _interface_layers.assign(layers)
func is_active() -> bool:
 return not _event.is_empty()
func context() -> String:
 return str(_facts.get("context",""))
func _ready() -> void:
 layer=CanvasLayer.new();layer.layer=40;add_child(layer)
 curtain=Control.new();curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);curtain.mouse_filter=Control.MOUSE_FILTER_STOP;layer.add_child(curtain);curtain.hide()
 letterbox=Control.new();curtain.add_child(letterbox);letterbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 letterbox.mouse_filter=Control.MOUSE_FILTER_IGNORE
 for bottom in [false,true]:
  var bar:=ColorRect.new();letterbox.add_child(bar);bar.color=Color(0.025,.035,.025,.88);bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
  bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE);bar.offset_top=-72 if bottom else 0;bar.offset_bottom=0 if bottom else 46
 opening_shade=TextureRect.new();curtain.add_child(opening_shade);opening_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 opening_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 opening_shade.offset_top=-116
 opening_shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 var shade:=GradientTexture2D.new()
 shade.gradient=Gradient.new()
 shade.gradient.colors=PackedColorArray([Color("#130d0800"),Color("#130d08e8")])
 shade.fill_from=Vector2.ZERO;shade.fill_to=Vector2.DOWN
 opening_shade.texture=shade;opening_shade.hide()
 caption=Label.new();curtain.add_child(caption);caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);caption.offset_top=-65;caption.offset_bottom=-15;caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.add_theme_font_size_override("font_size",23);caption.modulate=Color("#e4dab5")
 skip=Button.new();curtain.add_child(skip);skip.name="SkipScene"
 skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 skip.offset_left=-164;skip.offset_right=-18;skip.offset_top=14;skip.offset_bottom=51
 skip.add_theme_stylebox_override("normal",UIStyle.flat_style(Color("#211711"),Color("#957147"),1,4,6))
 skip.add_theme_stylebox_override("hover",UIStyle.flat_style(Color("#3d291b"),Color("#bb9260"),1,4,6))
 skip.add_theme_stylebox_override("pressed",UIStyle.flat_style(Color("#4a3221"),Color("#d5b184"),1,4,6))
 skip.add_theme_stylebox_override("focus",UIStyle.flat_style(Color.TRANSPARENT,Color("#e7bb81"),2,4,6))
 for font_variant in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
  skip.add_theme_color_override(font_variant,Color("#f2debd"))
 skip.add_theme_font_size_override("font_size",15)
 skip.pressed.connect(func():finish(true))
 root_mesh=MeshInstance3D.new();root_mesh.name="GrowingGardenRoot";_stage.add_child(root_mesh);root_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var bark:=ShaderMaterial.new()
 bark.shader=preload("res://assets/terrain_m02/heart_bark.gdshader")
 bark.set_shader_parameter("growing_root",true)
 root_mesh.material_override=bark;root_mesh.hide()
 glow=MeshInstance3D.new();_stage.add_child(glow);var glow_mesh:=SphereMesh.new();glow_mesh.radius=.11;glow_mesh.height=.22;glow.mesh=glow_mesh
 var light:=StandardMaterial3D.new();light.albedo_color=Color("#d7e7ae");light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;light.no_depth_test=true;light.emission_enabled=true;light.emission=Color("#a4cd8e");light.emission_energy_multiplier=2.5;glow.material_override=light;glow.hide()
func destination(value: Dictionary) -> Vector3:
 match value.get("kind",""):
  "zone":return Layout.zone(str(value.get("zone",""))).get("reveal",{}).get("position",Stage.HEART)
  "bed":return finite_destination(_stage.bed_position(int(value.get("slot",0))))
  "spring":return finite_destination(Water.anchor(_stage))
  "station":return finite_destination(_stage.station_position(str(value.get("station",""))))
  "clearing":return Vector3(-_stage.garden_extent*.72,0,2.0)
 return Stage.HEART
func prepare_growth_root() -> void:
 _growth_path=null
 root_mesh.mesh=null
 if _expansion_route!=null or _event.kind=="awakening" or target.distance_to(Stage.HEART)<.5:return
 var garden=_stage.experimental_garden
 var terrain= garden.state if garden!=null else {"layout":{"water":[]}}
 var phase: int=_event.get("to_phase",_stage.heart_phase)
 var route:=preload("res://garden_infrastructure_view.gd")._route(Vector2(target.x,target.z),0)
 var plan: Dictionary=RootArt.attached(RootArt.plan(route,phase,terrain,[],true),phase)
 _growth_path=Curve3D.new()
 for point: Vector3 in plan.main:_growth_path.add_point(point)
 root_mesh.mesh=RootArt.mesh(plan)
 RootArt.bark_stage(root_mesh.material_override,phase)
 root_mesh.material_override.set_shader_parameter("root_progress",0.)
func remember(model: Node3D) -> void:
 if not restored.has(model):restored[model]={"visible":model.visible,"scale":model.scale}
func restore_visuals() -> void:
 for model in restored:
  if is_instance_valid(model):model.visible=restored[model].visible;model.scale=restored[model].scale
 restored.clear()
func conceal(pending: Array,forming: float=0.0) -> void:
 restore_visuals()
 var hidden_zones: Array=[]
 for value in pending:
  if value.get("kind")=="expansion" or (value.has("technology") and value.sequence!=_event.get("sequence",-1)):continue
  var end:=destination(value);var amount:=forming if not _event.is_empty() and value.sequence==_event.sequence else 0.0
  for model in _stage.garden_edge.get_children()+_stage.garden_beds.get_children():
   var route: bool=model.has_meta("garden_route_target") and model.get_meta("garden_route_target").distance_to(end)<.25
   var bed: bool=value.get("kind")=="bed" and model.has_meta("garden_plot_position") and model.get_meta("garden_plot_position").distance_to(end)<.25
   if route or bed:
    remember(model);model.visible=amount>0.001
    if bed:model.scale=Vector3.ONE*maxf(.001,smoothstep(0,1,amount))
  if value.get("kind")=="station" and _stage.heart_stations.has(value.get("station")):
   var station: Node3D=_stage.heart_stations[value.station];remember(station);station.visible=amount>.001;station.scale=Vector3.ONE*maxf(.001,amount)
  if value.get("kind") in ["spring","zone"]:
   if amount<.6:hidden_zones.append(value.zone)
   for point in Layout.Catalog.POINTS:
    if point.parent!=value.zone:continue
    var model: Node3D=_points[point.id];remember(model);model.visible=model.visible and amount>.6
 _stage.set_meta("garden_growth_hidden_zones",hidden_zones)
func begin(value: Dictionary) -> void:
 if value.get("kind","")=="return":return
 if value.get("kind")=="awakening" and (_stage.experimental_garden==null or _stage.experimental_garden.infrastructure.starter_plans.size()!=6):return
 refresh_requested.emit()
 if value.get("kind")=="expansion":
  var garden=_stage.experimental_garden
  if garden==null:return
  var route: PackedVector3Array=garden.expansion_route(int(value.expansion))
  if route.size()<2:return # Geometry and private viewer details can arrive separately.
  _expansion_route=Curve3D.new()
  for point in route:_expansion_route.add_point(point)
 _event=value.duplicate(true);_elapsed=0;target=destination(_event);tip=Stage.HEART;_source_context=context()
 prepare_growth_root()
 var first: bool = value.get("kind")=="awakening"
 letterbox.visible=not first;opening_shade.hide()
 caption.show();caption.modulate.a=1.
 var key := Settings.hint("session_menu")
 if key=="Escape":key="Esc"
 skip.text="Skip scene" if key=="Unbound" else "%s  ·  Skip scene" % key
 curtain.show();root_mesh.hide();glow.hide()
 requested.emit("research_audio",value.duplicate(true))
 if _expansion_route!=null:
  target=_expansion_route.get_point_position(_expansion_route.point_count-1)
 else:
  var growth_range:=preload("res://heart_growth_visuals.gd").counts(_event,_facts.get("pending",[]),_stage.heart_unlocked)
  preload("res://heart_growth_visuals.gd").animate(_stage,growth_range,0)
 interfaces_requested.emit()
 for child in _interface_layers:
  if is_instance_valid(child):hud_layers[child]=child.visible;child.hide()
 for label in _stage.find_children("*","Label3D",true,false):
  world_labels[label]=label.visible;label.hide()
 if _expansion_route!=null or value.get("kind")=="awakening":animate(0)
 preload("res://diagnostic_journal.gd").event("garden","growth_scene_started",{"technology":_event.get("technology",""),"sequence":_event.sequence,"kind":_event.kind})
func animate(time: float) -> void:
 _elapsed=time
 if _event.get("kind")=="awakening":
  root_mesh.hide();glow.hide()
  _stage.experimental_garden.opening_frame(time)
  var awakening_home:=Stage.garden_camera_target(_facts.get("player_position",Stage.SPAWN),_stage.garden_extent)
  var close:=smoothstep(0.,1.3,time)
  var wide:=smoothstep(2.,5.6,time)
  var settle:=smoothstep(7.5,DURATION,time)
  var look:=awakening_home.lerp(Vector3(0,1.,0),close).lerp(Vector3(0,0,3.6),wide)
  _stage.set_meta("garden_growth_camera",{"target":look.lerp(awakening_home,settle),"size":lerpf(lerpf(lerpf(16.5,8.5,close),20.,wide),16.5,settle)})
  var title_opacity := 1.0-smoothstep(1.25,2.1,time)
  caption.text="First Awakening"
  caption.modulate.a=title_opacity;caption.visible=title_opacity>0.
  opening_shade.modulate.a=title_opacity;opening_shade.visible=title_opacity>0.
  return
 if _expansion_route!=null:
  var travel_fraction:=clampf(time/(_stage.experimental_garden.RECLAIM_SECONDS*RootArt.MAIN_REVEAL),0,1)
  tip=_expansion_route.sample_baked(_expansion_route.get_baked_length()*travel_fraction)
  var return_fraction:=smoothstep(3.4,EXPANSION_DURATION,time)
  var player_position: Vector3=_facts.get("player_position",Stage.SPAWN)
  _stage.set_meta("garden_growth_camera",{"target":tip.lerp(player_position,return_fraction),"size":lerpf(10,16.5,return_fraction)})
  caption.text=str(_event.name)+" · "+("Roots reach outward" if travel_fraction<1 else "New ground takes shape")
  glow.position=tip+Vector3.UP*.16
  glow.visible=return_fraction<.5 and tip_above_soil(_stage.experimental_garden.heart.stage) and _stage.experimental_garden.heart.trunk_opacity>.001
  return
 var travel:=clampf((time-1.5)/4.0,0,1);var form:=clampf((time-FORM_START_SECONDS)/FORM_DURATION_SECONDS,0,1);var returning:=smoothstep(7.2,DURATION,time)
 tip=Stage.HEART
 if _growth_path!=null:tip=_growth_path.sample_baked(travel*_growth_path.get_baked_length())
 var home: Vector3=Stage.garden_camera_target(_facts.get("player_position",Stage.SPAWN),_stage.garden_extent)
 var growth_model=preload("res://heart_growth_visuals.gd")
 var growth_range: Vector2i=growth_model.counts(_event,_facts.get("pending",[]),_stage.heart_unlocked)
 growth_model.animate(_stage,growth_range,clampf(time/1.5,0,1))
 var heart_focus: Vector3=Stage.HEART+Vector3.UP*growth_model.height(lerpf(growth_range.x,growth_range.y,clampf(time/1.5,0,1)))*.38
 var tracked: Vector3=heart_focus.lerp(tip,smoothstep(1.0,1.6,time))
 _stage.set_meta("garden_growth_camera",{"target":tracked.lerp(home,returning),"size":lerpf(10.0,16.5,returning)})
 _stage.set_meta("garden_growth_phase",int(_event.get("from_phase",0)) if time<1.0 else int(_event.get("to_phase",0)))
 if is_instance_valid(_stage.heart_tree):
  var beat:=sin(clampf(time/1.5,0,1)*PI)*.12
  _stage.heart_tree.scale=Vector3.ONE*_stage.heart_size*(1.0+beat)
 caption.text=str(_event.get("name","The Garden grows"))+" · "+("The Heart stirs" if time<1.5 else "Roots reach outward" if time<FORM_START_SECONDS else "New ground takes shape")
 root_mesh.visible=travel>0.001 and _growth_path!=null
 root_mesh.material_override.set_shader_parameter("root_progress",travel*RootArt.MAIN_REVEAL)
 var garden=_stage.experimental_garden
 var opacity: float=garden.heart.trunk_opacity if garden!=null else 1.
 root_mesh.material_override.set_shader_parameter("heart_opacity",opacity)
 glow.visible=root_mesh.visible and opacity>.001 and form<1 and tip_above_soil(_event.get("to_phase",_stage.heart_phase))
 glow.position=tip+Vector3.UP*.09;glow.scale=Vector3.ONE*(1.0+sin(time*7)*.12)
 conceal(_facts.get("pending",[]),form)
 for label in _stage.find_children("*","Label3D",true,false):
  if not world_labels.has(label):world_labels[label]=label.visible
  label.hide()
func tip_above_soil(phase: int) -> bool:
 return tip.y>-.08 and Vector2(tip.x,tip.z).length()>RootArt.soil_radius(phase)
func restore_interface() -> void:
 for hud in hud_layers:
  if is_instance_valid(hud):hud.visible=hud_layers[hud]
 for label in world_labels:
  if is_instance_valid(label):label.visible=world_labels[label]
 hud_layers.clear();world_labels.clear()
func finish(acknowledge: bool) -> void:
 if _event.is_empty():return
 refresh_requested.emit()
 if _event.get("kind")=="awakening":
  _stage.experimental_garden.finish_opening()
 elif _expansion_route==null:
  var growth_model=preload("res://heart_growth_visuals.gd")
  var settled: int=growth_model.counts(_event,_facts.get("pending",[]),_stage.heart_unlocked).y
  growth_model.hold(_stage,settled)
 _expansion_route=null
 _growth_path=null;root_mesh.mesh=null
 var sequence:=int(_event.sequence);_event={};restore_visuals();restore_interface();curtain.hide();root_mesh.hide();glow.hide()
 for key in ["garden_growth_camera","garden_growth_phase","garden_growth_hidden_zones"]:_stage.remove_meta(key)
 if acknowledge:
  _waiting_sequence=sequence;_retry=ACK_RETRY_SECONDS;requested.emit("garden_action",{"action":"growth_ack:"+str(sequence)})
 preload("res://diagnostic_journal.gd").event("garden","growth_scene_finished",{"sequence":sequence,"acknowledged":acknowledge})
func _input(input: InputEvent) -> void:
 if not _event.is_empty() and input.is_action_pressed("session_menu"):
  finish(true);get_viewport().set_input_as_handled()
func _process(delta: float) -> void:
 if DisplayServer.get_name()=="headless" and not force_playback:return
 refresh_requested.emit()
 if bool(_facts.get("blocked",false)):
  if not _event.is_empty():finish(false)
  return
 if not bool(_facts.get("player_present",false)):
  if not _event.is_empty():finish(false)
  return
 var pending: Array=_facts.get("pending",[])
 var safe: bool=_facts.get("safe",false)
 if not _event.is_empty():
  if not safe or _source_context!=context():finish(false);return
  animate(_elapsed+delta)
  if _elapsed>=(EXPANSION_DURATION if _expansion_route!=null else DURATION):finish(true)
  return
 if not safe or pending.is_empty():
  restore_visuals();_stage.remove_meta("garden_growth_phase");_stage.remove_meta("garden_growth_hidden_zones");preload("res://heart_growth_visuals.gd").clear(_stage);return
 if _waiting_sequence==int(pending[0].sequence):
  _retry-=delta
  if _retry<=0:_retry=ACK_RETRY_SECONDS;requested.emit("garden_action",{"action":"growth_ack:"+str(_waiting_sequence)})
  return
 _waiting_sequence=-1
 if pending[0].has("technology") or bool(_facts.get("skip_playback",false)):
  requested.emit("research_audio",pending[0].duplicate(true))
  _waiting_sequence=int(pending[0].sequence);_retry=ACK_RETRY_SECONDS;requested.emit("garden_action",{"action":"growth_ack:"+str(_waiting_sequence)});return
 if pending[0].get("kind") in ["expansion","awakening"]:
  if bool(_facts.get("can_start",false)):begin(pending[0])
  return
 preload("res://heart_growth_visuals.gd").hold(_stage,preload("res://heart_growth_visuals.gd").counts(pending[0],pending,_stage.heart_unlocked).x)
 _stage.set_meta("garden_growth_phase",int(pending[0].get("from_phase",0)));conceal(pending)
 if bool(_facts.get("can_start",false)):begin(pending[0])
func _exit_tree() -> void:
 if _event.get("kind")=="awakening" and is_instance_valid(_stage) and is_instance_valid(_stage.experimental_garden):_stage.experimental_garden.finish_opening()
 restore_visuals();restore_interface()
 _event.clear()
 if is_instance_valid(_stage):
  for key in ["garden_growth_camera","garden_growth_phase","garden_growth_hidden_zones","garden_growth_heart"]:_stage.remove_meta(key)
 if is_instance_valid(root_mesh):root_mesh.queue_free()
 if is_instance_valid(glow):glow.queue_free()

func finite_destination(position: Vector3) -> Vector3:
 return position if position.is_finite() else Stage.HEART
