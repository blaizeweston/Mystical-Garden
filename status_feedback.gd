extends Node3D
# Cosmetic host events only; icons follow rendered actors, not unsmoothed packets.
const Catalog=preload("res://combat_status.gd")
const Affinities=preload("res://affinity_glyphs.gd")
const Astral=preload("res://astral_visuals.gd")
const Shelter=preload("res://shelter_visuals.gd")
# Radius, tube thickness and height keep simultaneous preparations readable.
const AURAS := {
 "rooted": Vector3(.57, .027, .09),
 "guard": Vector3(.62, .038, .45),
 "evasive_spirit": Vector3(.43, .015, .24),
 "spectral_tempo": Vector3(.54, .018, .14),
 "flowing_invocation": Vector3(.47, .018, .75),
 "wraiths_followthrough": Vector3(.44, .022, 1.04),
 "feverish_tempo": Vector3(.49, .023, .32),
 "shatter_rhythm": Vector3(.56, .027, .48),
 "refreshing_strikes": Vector3(.50, .024, .34),
 "barbed_momentum": Vector3(.49, .025, .82),
 "blooming_strength": Vector3(.57, .029, .23),
 "renewed_vigor": Vector3(.44, .020, .73),
 "harvest": Vector3(.55, .022, .18),
 "ionized_rhythm": Vector3(.51, .020, .25),
 "spellcharge": Vector3(.45, .024, .96),
 "dark_echo": Vector3(.42, .027, .63),
}
const BOSS_RECOVERY_STATES := ["uprooting","core_exposed","drowned_settle","nursery_lull","matriarch_braced","memory_exposed","bloom_recovery"]
var settings: Dictionary={}
var local_graphics: Dictionary={"reduced_motion": false, "fragments": 1.0}
var stage: Node3D
var active: Dictionary={}
# A stack-count refresh retires and reissues the same actor status in one packet.
var retired_age: Dictionary={}
var ended: Dictionary={}
var observer:=Vector3.ZERO
var sight:=6.8
func consume(event: Dictionary) -> void:
 if event.kind=="status_end":
  var id:=int(event.shape);ended[id]=true
  if active.has(id):
   var previous:Dictionary=active[id]
   if previous.has("mark") or previous.has("shelter"):retired_age[previous.identity]=previous.art_age
   previous.node.hide()
   previous.node.queue_free()
   active.erase(id)
  while ended.size()>2048:ended.erase(ended.keys()[0])
  return
 if event.kind!="status" or active.has(event.id) or ended.has(event.id):return
 var enemy: bool=event.form=="enemy"
 if enemy and int(event.combo)==-1 and event.shape in BOSS_RECOVERY_STATES:return
 var root:=Node3D.new();add_child(root)
 var label:=Label3D.new();root.add_child(label);label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.font_size=32;label.pixel_size=.007;label.outline_size=10;label.no_depth_test=true;label.text=Catalog.label(event.shape)
 var tint:=Color(event.color);label.modulate=tint
 if enemy:
  var icon:=MeshInstance3D.new();root.add_child(icon);var mesh:=ImmediateMesh.new();icon.mesh=mesh
  var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.cull_mode=BaseMaterial3D.CULL_DISABLED;material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;material.no_depth_test=true;material.albedo_color=tint;icon.material_override=material;icon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
  var count:=3 if event.shape=="botanical_channel" else 4 if event.shape=="marked" else 6 if event.shape in ["brittle","core_strike_mark"] else 24
  for i in count:
   var a:=i*TAU/count;var b:=(i+1)*TAU/count
   for vertex in [Vector3(cos(a),sin(a),0)*.17,Vector3(cos(b),sin(b),0)*.17,Vector3(cos(a),sin(a),0)*.12,Vector3(cos(b),sin(b),0)*.17,Vector3(cos(b),sin(b),0)*.12,Vector3(cos(a),sin(a),0)*.12]:mesh.surface_add_vertex(vertex)
  for vertex in [Vector3(-.045,0,0),Vector3(0,.07,0),Vector3(.045,0,0),Vector3(-.045,0,0),Vector3(.045,0,0),Vector3(0,-.07,0)]:mesh.surface_add_vertex(vertex)
  mesh.surface_end();label.position=Vector3(.65,0,0)
  if event.shape=="brittle":label.text="Brittle %d/3"%int(event.reach)
  elif event.shape=="burning":label.text="Burning · %d"%int(event.reach)
  elif event.shape=="drenched":label.text="Drenched · %d/%d"%[int(event.reach),Catalog.Water.SATURATION_THRESHOLD]
 if event.shape in ["echo","grave"]:label.text=Catalog.LABELS[event.shape]+" %d/3"%int(event.reach)
 active[event.id]={"node":root,"label":label,"event":event,"age":float(event.get("age",0)),"enemy":enemy}
 if AURAS.has(event.shape):
  active[event.id].aura = create_aura(root, event.shape, tint, float(event.height), enemy)
 if event.shape=="spirit_stride":
  active[event.id].astral=Astral.create(root,"spirit_stride",Vector3.ZERO,Vector3(0,0,-.72),.25,int(event.combo),settings)
 if event.shape in Shelter.STATUS:
  var identity:="%s/%s/%s"%[event.combo,event.get("target_token",0),event.shape]
  var strength:=1.
  if event.shape=="drenched":strength=clampf(float(event.reach)/Catalog.Water.SATURATION_THRESHOLD,0.,1.)
  if event.shape=="bark_armor":strength=float(event.reach)/(float(event.reach)+12.)
  active[event.id].identity=identity
  active[event.id].art_age=retired_age.get(identity,float(event.get("age",0.)))
  active[event.id].shelter=Shelter.create(root,event.shape,Vector3.ZERO,.55,Vector3.ZERO,int(event.combo),settings,strength)
 if enemy and event.shape in Affinities.STATUS:
  var identity:="%s/%s/%s"%[event.combo,event.get("target_token",0),event.shape]
  active[event.id].identity=identity
  active[event.id].art_age=retired_age.get(identity,float(event.get("age",0.)))
  active[event.id].mark=Affinities.create(root,event.shape,Vector3.ZERO,Vector2.ONE*.55,0.,int(event.get("target_token",0)),settings,int(event.reach))
func create_aura(parent: Node3D, kind: String, tint: Color, height: float, enemy: bool) -> Node3D:
 var dimensions: Vector3 = AURAS[kind]
 var radius := maxf(dimensions.x, height - 1.8) if enemy else dimensions.x
 var ring := MeshInstance3D.new()
 ring.mesh = aura_mesh(kind, radius, dimensions.y)
 ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var finish := StandardMaterial3D.new()
 finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 finish.albedo_color = Color(tint, .56)
 finish.cull_mode = BaseMaterial3D.CULL_DISABLED
 ring.material_override = finish
 parent.add_child(ring)

 var motes := CPUParticles3D.new()
 motes.emitting = false
 motes.amount = 8
 motes.lifetime = .67
 motes.local_coords = true
 motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
 motes.emission_ring_radius = radius
 motes.emission_ring_inner_radius = radius - dimensions.y
 motes.emission_ring_height = .03
 motes.emission_ring_axis = Vector3.UP
 motes.direction = Vector3.UP
 motes.spread = 25.0
 motes.gravity = Vector3.ZERO
 motes.initial_velocity_min = .18
 motes.initial_velocity_max = .5
 motes.color = Color(tint, .86)
 var mote := PrismMesh.new()
 mote.size = Vector3(.045, .12, .032)
 var wash := finish.duplicate() as StandardMaterial3D
 wash.albedo_color = Color.WHITE
 wash.vertex_color_use_as_albedo = true
 mote.material = wash
 motes.mesh = mote
 motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ring.add_child(motes)
 return ring


# Tendrils rise from the ground. Ward leaves flare out at their centers.
# Shorter paired traces keep preparations clear behind movement and attacks.
func aura_mesh(kind: String, radius: float, width: float, card_count := 1) -> ImmediateMesh:
 var mesh := ImmediateMesh.new()
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 var sections := 4 if kind == "guard" else 3 if kind == "rooted" else 2
 if card_count > 1:sections = 1
 var turn := TAU / float(sections * card_count)
 var fraction := .78 if kind == "rooted" else .68 if kind == "guard" else .63
 for section in sections:
  var last_left := Vector3.ZERO
  var last_right := Vector3.ZERO
  for point in 13:
   var t := point / 12.0
   var arch := sin(PI * t)
   var angle := turn * (section + t * fraction)
   var radial := Vector3(cos(angle), 0, sin(angle))
   var middle := radial * radius
   var edge := maxf(.06, arch)
   if kind == "rooted":
    middle += radial * (sin(t * PI * 3.0) * .10 - t * .18)
    middle.y = pow(t, 2.0) * .26
    edge = 1.0 - t * .90
   elif kind == "guard":
    middle += radial * .07 * arch
    middle.y = arch * .16
   var left := middle - radial * width * edge
   var right := middle + radial * width * edge
   if point > 0:
    for vertex: Vector3 in [last_left, last_right, right, last_left, right, left]:
     mesh.surface_add_vertex(vertex)
   last_left = left
   last_right = right
 mesh.surface_end()
 return mesh


func follow_aura(item: Dictionary, at: Vector3, in_view: bool, card_slot := 0, card_count := 1) -> void:
 var ring: MeshInstance3D = item.aura
 ring.visible = in_view
 var motes := ring.get_child(0) as CPUParticles3D
 var steady: bool = local_graphics.reduced_motion
 if not in_view or steady:
  motes.hide()
  motes.emitting = false
 else:
  motes.show()
  var count := maxi(1, roundi(8 * float(local_graphics.fragments) / float(card_count)))
  if motes.amount != count:motes.amount = count
  motes.emitting = true
 var phase := 0.0 if steady else sin(float(item.age) * 5.0)
 var dimensions: Vector3 = AURAS[item.event.shape]
 ring.global_position = at + Vector3.UP * dimensions.z
 ring.scale = Vector3.ONE * (1.0 + .06 * phase) / item.node.scale.x
 if Catalog.CARD_STATUS_COLORS.has(item.event.shape):
  if card_count != int(item.get("card_count", 1)):
   ring.mesh = aura_mesh(item.event.shape, dimensions.x, dimensions.y, card_count)
  item.card_count = card_count
  if card_count > 1:
   ring.rotation.y = TAU * card_slot / float(card_count) + .05 * phase
  else:
   ring.rotation.y = 0.0 if steady else float(item.age) * .8
 var finish := ring.material_override as StandardMaterial3D
 finish.albedo_color.a = .56 + .10 * phase


func step(delta: float) -> void:
 retired_age.clear()
 var slots: Dictionary={}
 var card_counts := {}
 var card_slots := {}
 for item: Dictionary in active.values():
  if Catalog.CARD_STATUS_COLORS.has(item.event.shape) and float(item.age) + delta < float(item.event.duration):
   var peer: int = item.event.combo
   card_counts[peer] = int(card_counts.get(peer, 0)) + 1
 for id in active.keys():
  var item: Dictionary=active[id];item.age+=delta;var event: Dictionary=item.event
  if item.has("mark") or item.has("shelter"):item.art_age+=delta
  var target: Node3D
  if not item.enemy:target=stage.avatars.get(int(event.combo))
  elif int(event.combo)==-1:target=stage.foe
  elif int(event.combo)>=0 and int(event.combo)<stage.support_models.size():target=stage.support_models[int(event.combo)]
  if item.age>=float(event.duration):item.node.queue_free();active.erase(id);continue
  # Reliable status events and actor snapshots may arrive in either order.
  if not is_instance_valid(target):
   item.node.hide()
   if item.has("aura"):follow_aura(item, Vector3.ZERO, false)
   continue
  var identity: String=event.form+":"+str(event.combo);var slot:=int(slots.get(identity,0));slots[identity]=slot+1
  var at: Vector3=target.position-stage.WILD_OFFSET;at.y=0
  var in_view: bool=target.visible and at.distance_to(observer)<=sight
  if in_view and not item.has("first_seen"):item.first_seen=item.age
  var visible_age: float=item.age-float(item.get("first_seen",item.age))
  item.node.visible=in_view and (item.enemy or item.has("shelter") or item.has("astral") or item.has("aura") or visible_age<1.35)
  item.node.position=target.position+Vector3(0.0,float(event.height)+slot*(.48 if item.enemy else .30),0)
  var persistent:bool=event.shape in ["brittle","burning","drenched","botanical_channel"]
  item.label.visible=visible_age<1.35 or persistent
  var text_color:=Color(event.color);text_color.a=1.0 if persistent else 1-smoothstep(.95,1.35,visible_age);item.label.modulate=text_color
  item.node.scale=Vector3.ONE*(1+.07*sin(item.age*5))
  if item.has("aura"):
   if Catalog.CARD_STATUS_COLORS.has(event.shape):
    var peer: int = event.combo
    var card_slot := int(card_slots.get(peer, 0))
    follow_aura(item, target.global_position, in_view, card_slot, int(card_counts[peer]))
    card_slots[peer] = card_slot + 1
   else:
    follow_aura(item, target.global_position, in_view)
  if item.has("astral") and item.node.visible:
   var travel:Vector3=stage.avatar_models.get(int(event.combo),{}).get("gait_vector",Vector3.ZERO)
   item.astral.visible=travel.length_squared()>.000004
   if item.astral.visible:
    item.astral.global_position=target.global_position
    item.astral.rotation.y=atan2(travel.x,travel.z)
    Astral.seek(item.astral,fmod(item.age,1.2),1.2)
  if item.has("shelter") and item.node.visible:
   item.shelter.global_position=target.global_position
   Shelter.seek(item.shelter,item.art_age,event.duration)
  if item.has("mark") and item.node.visible:
   # The status label occupies an overhead lane; keep the art against the body.
   item.mark.global_position=target.global_position+Vector3.UP*clampf((float(event.height)-1.8)*.65,.14,.75)
   Affinities.seek(item.mark,item.art_age,float(event.duration)-float(item.age))
func clear() -> void:
 for item in active.values():item.node.queue_free()
 active.clear();ended.clear();retired_age.clear()
