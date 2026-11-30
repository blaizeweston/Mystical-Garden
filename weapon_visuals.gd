extends RefCounted
# Shared grip-space weapon kit with independently animated bow strings and vine segments.
const Classes=preload("res://class_catalog.gd")
const Reviewed=preload("res://reviewed_weapon_attacks.gd")
const FieldRig=preload("res://field_traveller.gd")
const WeaponPoses=preload("res://weapon_pose_catalog.gd")
const Polearms=preload("res://plant_polearms.gd")
const ROOTBLADE=preload("res://assets/weapons/rootblade.glb")
const VINE_BOW=preload("res://assets/weapons/vine_bow_redesign.glb")
const VINE_ARROW=preload("res://assets/weapons/vine_arrow_redesign.glb")
const BARK_BOLT=preload("res://assets/weapons/bark_bolt_redesign.glb")
const BOW_LOWER:=Vector3(-.0002347168,-.29884368,-.10656916)
const BOW_UPPER:=Vector3(.0002495772,.69877541,-.10970947)
const Models=preload("res://plant_weapon_models.gd")
static func build(parent: Node3D,class_id: int,weapon_id: int,left_talon:=false) -> Node3D:
 var root:=Node3D.new()
 parent.add_child(root)
 var form: String=Classes.DEFINITIONS[class_id].weapons[weapon_id].visual
 var handle:=Vector3.ZERO
 if Models.MODELS.has(form):
  Models.attach(root,form,left_talon)
  handle=Models.MODELS[form].grip
 match form:
  "blade":
   var blade:=ROOTBLADE.instantiate()
   blade.name="RootbladeModel"
   root.add_child(blade)
  "spear","hammer","scythe":
   var definition: Dictionary=Polearms.WEAPONS[form]
   var model: Node3D=definition.scene.instantiate()
   model.name=definition.name
   root.add_child(model)
   marker(root,"WeaponTip",definition.tip)
   root.set_meta("support_grip",Vector3(0,definition.support,0))
  "staff","wand":
   marker(root,"WeaponTip",Models.SPELL_TIPS[form])
  "threadbloom":
   marker(root,"WeaponTip",Models.SPELL_TIPS[form])
  "bow","crossbow":
   var bow:=form=="bow"
   if bow:
    var model:=VINE_BOW.instantiate()
    model.name="VineBowModel"
    root.add_child(model)
    var meshes:=model.find_children("*","MeshInstance3D",true,false)
    if model is MeshInstance3D:meshes.push_front(model)
    root.set_meta("flex_mesh",meshes[0])
    handle=Vector3(0,.2,0)
   else:
    root.set_meta("support_grip",handle+Models.ARBALEST_SUPPORT)
    marker(root,"WeaponTip",Models.ARBALEST_TRACK)
   var nock:=Vector3(0,.2,-.20) if bow else Models.ARBALEST_NOCK
   for side in [-1.0,1.0]:
    var string:=rod(root,limb_tip(form,side),nock,.006,Color("#d9d0ae"))
    string.name="StringLower" if side<0 else "StringUpper"
   var arrow:=Node3D.new()
   arrow.name="NockedArrow"
   root.add_child(arrow)
   var ammo:Node3D=(VINE_ARROW if bow else BARK_BOLT).instantiate();arrow.add_child(ammo);ammo.position=nock
 # Tips in the imported meshes' grip coordinates.
 if form=="blade": marker(root,"WeaponTip",Vector3(0,.822,0))
 if form=="knives":preload("res://graft_talon_visuals.gd").attach(root,left_talon)
 if form=="whip":
  var glow:=MeshInstance3D.new();glow.name="GraveSeedGlow"
  var sphere:=SphereMesh.new();sphere.radius=.055;sphere.height=.11;sphere.radial_segments=12;sphere.rings=6
  var material:=StandardMaterial3D.new();material.albedo_color=Color("#b69be6");material.emission_enabled=true;material.emission=Color("#ae87ff");material.emission_energy_multiplier=.45
  glow.mesh=sphere;glow.material_override=material;root.add_child(glow);glow.position=Vector3(0,0,.055)
 if form=="ring":preload("res://briar_disc_visuals.gd").attach(root)
 if form=="fan":build_lyre_strings(root)
 if form=="censer":prepare_omen_lantern(root)
 if form in preload("res://weapon_motion_trail.gd").FORMS:
  preload("res://weapon_motion_trail.gd").attach_to(root)
 root.set_meta("handle",handle)
 root.scale=Vector3.ONE*model_scale(form)
 return root
static func marker(root: Node3D, label: String, at: Vector3) -> void:
 var marker_node:=Node3D.new()
 marker_node.name=label
 root.add_child(marker_node)
 marker_node.position=at

static func limb_tip(form: String, side: float) -> Vector3:
 if form=="bow":
  return BOW_LOWER if side<0 else BOW_UPPER
 return Models.ARBALEST_LOWER if side<0 else Models.ARBALEST_UPPER
static func rod(root: Node3D,a: Vector3,b: Vector3,radius: float,color: Color) -> MeshInstance3D:
 var shape:=CylinderMesh.new()
 shape.height=a.distance_to(b)
 shape.top_radius=radius*.8
 shape.bottom_radius=radius
 shape.radial_segments=8
 var node:=MeshInstance3D.new()
 var surface:=StandardMaterial3D.new()
 surface.albedo_color=color
 surface.roughness=.88
 node.mesh=shape
 node.material_override=surface
 root.add_child(node)
 node.position=(a+b)*.5
 node.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 return node


static func segment(node: Node3D,a: Vector3,b: Vector3,rest_length: float=0.0,thickness: float=1.0) -> void:
 if rest_length<=0.0:
  rest_length=((node as MeshInstance3D).mesh as CylinderMesh).height
 var direction:=b-a
 node.position=(a+b)*.5
 node.basis=Basis(Quaternion(Vector3.UP,direction.normalized())).scaled_local(Vector3(thickness,direction.length()/maxf(.001,rest_length),thickness))
static func animate(actor: Dictionary,form: String,phase: float,active: bool,yaw: float,reach: float,action: Dictionary={}) -> void:
 if form=="knives":
  preload("res://graft_talon_visuals.gd").present(actor,phase,active,reach,action)
  return
 if form=="bulwark":
  preload("res://living_bulwark_visuals.gd").mount(actor)
  return
 if form=="whip":
  present_grave(actor,phase,active,float(action.get("preview_clock",Time.get_ticks_msec()/1000.0)))
  return
 var field: Dictionary=actor.field_rig
 var carry: Dictionary=field.carry
 if field.at_ease and carry.has("primary_mount") and field.carry_form==form:
  actor.visual_weapon.global_transform=wrist_frame(field,form=="bow")*Transform3D(carry.primary_mount)
  if actor.has("secondary_weapon") and carry.has("secondary_mount"):
   actor.secondary_weapon.global_transform=wrist_frame(field,true)*Transform3D(carry.secondary_mount)
  if form in ["bow","crossbow"]:actor.visual_weapon.get_node("NockedArrow").hide()
  if form=="fan":pose_lyre_strings(actor.visual_weapon,0.0,false)
  if form=="censer":pose_omen_lantern(actor.visual_weapon,0.0,false)
  return
 draw_equipped(actor,form,phase,active,yaw,reach,action)
 if form=="fan":pose_lyre_strings(actor.visual_weapon,phase,active and not action.get("ability",false))
 if form=="censer":pose_omen_lantern(actor.visual_weapon,phase,active and not action.get("ability",false))
 if carry.has("grip_rotations") and not carry.has("primary_mount") and field.carry_form==form:
  # Store the reviewed grip in wrist space, including each knife's own grip.
  carry.primary_mount=wrist_frame(field,form=="bow").affine_inverse()*actor.visual_weapon.global_transform
  if actor.has("secondary_weapon"):
   carry.secondary_mount=wrist_frame(field,true).affine_inverse()*actor.secondary_weapon.global_transform

## The hovering equipment is presentation only; damage starts at the actor's ground position.
static func grave_mount(actor:Dictionary,phase:float,active:bool,clock:float)->Transform3D:
 var rig:Skeleton3D=actor.field_rig.skeleton
 var shoulder:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("upperarm_r")).origin)
 var forward:Vector3=actor.model.global_basis.z
 forward.y=0;forward=forward.normalized()
 var outward:=forward.cross(Vector3.UP).normalized()
 var ready:=shoulder+outward*.19+forward*.22+Vector3.UP*(.38+.028*sin(clock*TAU*.6))
 var cast_center:=shoulder-outward*.13+forward*.50+Vector3.UP*.15
 var contact:=float(preload("res://weapon_motion.gd").profile("whip").release)
 var amount:=smoothstep(0.0,contact,phase)*(1.0-smoothstep(contact,1.0,phase)) if active else 0.0
 return Transform3D(Basis(Vector3.UP,atan2(forward.x,forward.z)+sin(clock*TAU*.4)*.12*(1.0-amount)),ready.lerp(cast_center,amount))

static func present_grave(actor:Dictionary,phase:float,active:bool,clock:float)->void:
 var weapon:Node3D=actor.visual_weapon
 weapon.global_transform=grave_mount(actor,phase,active,clock)
 var glow:MeshInstance3D=weapon.get_node("GraveSeedGlow")
 var contact:=float(preload("res://weapon_motion.gd").profile("whip").release)
 var envelope:=smoothstep(0.,contact,phase)*(1.0-smoothstep(contact,1.0,phase)) if active else 0.0
 if glow.material_override is StandardMaterial3D:glow.material_override.emission_energy_multiplier=.45+envelope*.8
 weapon.show()

static func build_lyre_strings(weapon:Node3D)->void:
 var model:=weapon.get_node("ChorusLyreModel")
 var strings:Array=[]
 for index in range(1,8):
  var top:Node3D=model.find_child("StringTop%d"%index,true,false)
  var bottom:Node3D=model.find_child("StringBottom%d"%index,true,false)
  assert(is_instance_valid(top) and is_instance_valid(bottom))
  var a:=lyre_marker(weapon,top);var b:=lyre_marker(weapon,bottom)
  var mid:Vector3=a.lerp(b,.5)
  var upper:=rod(weapon,a,mid,.0035,Color("#e8dba8"))
  var lower:=rod(weapon,mid,b,.0035,Color("#e8dba8"))
  upper.name="LyreStringTop%d"%index;lower.name="LyreStringBottom%d"%index
  if not strings.is_empty():
   upper.material_override=strings[0].upper.material_override
   lower.material_override=upper.material_override
  strings.append({"a":a,"b":b,"upper":upper,"lower":lower})
 weapon.set_meta("lyre_strings",strings)

static func lyre_marker(weapon:Node3D,marker_node:Node3D)->Vector3:
 var relative:=marker_node.transform
 var ancestor:=marker_node.get_parent_node_3d()
 while ancestor!=weapon:
  relative=ancestor.transform*relative
  ancestor=ancestor.get_parent_node_3d()
 return relative.origin

static func pose_lyre_strings(weapon:Node3D,phase:float,active:bool)->void:
 var strings:Array=weapon.get_meta("lyre_strings")
 for i in strings.size():
  var row:Dictionary=strings[i]
  var onset:=.23+.035*i
  var elapsed:=maxf(phase-onset,0.0)
  var offset:=.020*sin(elapsed*TAU*8.0)*exp(-elapsed*6.0) if active and phase>=onset else 0.0
  var mid:=Vector3(row.a).lerp(row.b,.5)+Vector3.FORWARD*offset
  segment(row.upper,row.a,mid)
  segment(row.lower,mid,row.b)

static func wrist_frame(field: Dictionary, left: bool) -> Transform3D:
 var skeleton: Skeleton3D=field.skeleton
 var socket: Dictionary=field.left if left else field.right
 return (skeleton.global_transform*skeleton.get_bone_global_pose(socket.bone)).orthonormalized()

static func draw_equipped(actor: Dictionary,form: String,phase: float,active: bool,yaw: float,reach: float,action: Dictionary) -> void:
 var profile: Dictionary=preload("res://weapon_motion.gd").profile(form)
 var contact:=float(profile.release)
 var primary: Node3D=actor.visual_weapon
 if actor.field_rig.reviewed.get("form","")==form:
  draw_reviewed(actor,form,phase,active,reach,action)
  return
 if form in ["bell","censer","fan"]:
  primary.set_meta("handle",Models.MODELS[form].grip)
 if form=="whip":primary.set_meta("handle",Models.MODELS.whip.grip)
 if form=="crossbow":
  primary.set_meta("handle",Models.MODELS.crossbow.grip)
  primary.set_meta("support_grip",Models.MODELS.crossbow.grip+Models.ARBALEST_SUPPORT)
 var right:=FieldRig.hand(actor,false)
 var left:=FieldRig.hand(actor,true)
 var anchor:=left if form=="bow" else right
 var focus_cast: bool = form=="orb" and actor.field_rig.focus.has("offset")
 if focus_cast:anchor=preload("res://seed_focus_animation.gd").held_center(actor.field_rig)
 elif form=="orb":anchor=(right+left)*.5
 var pose:=FieldRig.weapon_orientation(actor,form,phase,active,yaw,action)
 if form=="staff" and actor.field_rig.get("staff_active",false):
  var sample: Dictionary=actor.field_rig.staff_sample
  primary.set_meta("handle",Vector3.UP*float(sample.right_grip))
  primary.set_meta("support_grip",Vector3.UP*float(sample.left_grip))
 elif form=="hammer" and actor.field_rig.get("maul_active",false):
  var sample: Dictionary=actor.field_rig.maul_sample
  primary.set_meta("handle",Vector3.UP*float(sample.right_grip))
  primary.set_meta("support_grip",Vector3.UP*float(sample.left_grip))
 elif form=="spear" and actor.field_rig.get("spear_active",false):
  var sample: Dictionary=actor.field_rig.spear_sample
  primary.set_meta("handle",Vector3.UP*float(sample.rear_grip))
  primary.set_meta("support_grip",Vector3.UP*float(sample.front_grip))
 elif Polearms.WEAPONS.has(form):
  primary.set_meta("handle",Vector3.ZERO)
  primary.set_meta("support_grip",Vector3.UP*Polearms.support_distance(form,phase,active,action))
 var held_size := float(actor.field_rig.focus.held_scale) if focus_cast else 1.0
 var carry_scale := Reviewed.BOW_SCALE if form=="bow" else model_scale(form)
 var basis:=pose.scaled(Vector3.ONE*carry_scale*maxf(.001,held_size))
 primary.global_transform=Transform3D(basis,anchor-basis*Vector3(primary.get_meta("handle",Vector3.ZERO)))
 primary.visible=held_size>.001 if focus_cast else not (form=="ring" and active and phase>contact and phase<.82)
 if actor.has("secondary_weapon"):
  var other: Node3D=actor.secondary_weapon
  other.global_transform=Transform3D(WeaponPoses.orientation(form,phase,active,yaw,action,true).scaled(Vector3.ONE*.9),left)
 if form in ["bow","crossbow"]:
  var draw:=smoothstep(0,contact,phase) if active and phase<contact else (1-smoothstep(contact,contact+.08,phase)) if active else 0.0
  var offset:=Vector3.BACK*(-.25 if form=="bow" else -.15)*draw
  var nock:=Vector3(0,.2,-.20) if form=="bow" else Models.ARBALEST_NOCK
  for side in [-1.0,1.0]:
   var string: MeshInstance3D=primary.get_node("StringLower" if side<0 else "StringUpper")
   segment(string,limb_tip(form,side),nock+offset)
  var arrow: Node3D=primary.get_node("NockedArrow")
  arrow.scale=Vector3.ONE
  if form=="bow":
   var flex_mesh: MeshInstance3D=primary.get_meta("flex_mesh")
   flex_mesh.set_blend_shape_value(0,0.0)
  arrow.visible=active and phase<contact
  arrow.position=offset
 if form=="whip":
  var nodes: Array=primary.get_meta("vine_segments")
  var extension:=smoothstep(0,contact,phase) if phase<contact else 1-smoothstep(contact,1,phase)
  if not active:extension=0
  var length:=maxf(.4,reach-.4)/Polearms.SCALE
  var prior:=lash_point(0,extension,length)
  for i in nodes.size():
   var along: float=(i+1)/float(nodes.size())
   var next:=lash_point(along,extension,length)
   segment(nodes[i],prior,next,1.0,lerpf(1.32,.27,along))
   prior=next


static func lash_point(along: float, extension: float, length: float) -> Vector3:
 var coil:=1.0-extension
 var turn:=along*TAU*1.45
 return Vector3(sin(turn)*.155*coil,.12-along*.32*coil,along*length*extension+(1-cos(turn))*.105*coil)


## Reconstruct the reviewed grips from this frame's traveller wrists.
static func draw_reviewed(actor: Dictionary, form: String, phase: float, active: bool, reach: float,action:Dictionary={}) -> void:
 var field: Dictionary=actor.field_rig
 var state: Dictionary=field.reviewed
 var weapon: Node3D=actor.visual_weapon
 var mount:=Reviewed.mount(field,form=="bow")
 var handle := Vector3.UP*.2 if form in ["bow","crossbow"] else Vector3.ZERO
 weapon.global_transform=Transform3D(mount.basis,mount.origin-mount.basis*handle)
 if form in ["bell","censer","fan"]:
  weapon.set_meta("handle",Reviewed.sampled_point(state,Reviewed.ORACLE_GRIP))
  return
 if form=="scythe":
  weapon.set_meta("handle",Reviewed.sampled_point(state,Reviewed.SCYTHE_MAIN))
  weapon.set_meta("support_grip",Reviewed.sampled_point(state,Reviewed.SCYTHE_SUPPORT))
  return
 if form=="whip":
  weapon.set_meta("handle",Reviewed.point(Reviewed.grips.whip.grip_r,0))
  draw_reviewed_lash(weapon,state,reach,phase,active)
  return
 if form=="crossbow":
  weapon.set_meta("handle",Reviewed.point(Reviewed.grips.crossbow.grip_r,0))
  weapon.set_meta("support_grip",Reviewed.point(Reviewed.grips.crossbow.grip_l,0))
 if form=="knives" and actor.has("secondary_weapon"):
  actor.secondary_weapon.global_transform=Reviewed.mount(field,true,7)
 if form=="ring":
  if action.has("disc_away"):
   weapon.show();weapon.get_node("BriarDiscModel").visible=not bool(action.disc_away)
  else:
   var ring_size:=Reviewed.scalar(state,7)
   var released := active and phase>=float(preload("res://weapon_motion.gd").profile(form).release)
   weapon.visible=ring_size>.001 and not (released and float(state.b[7])<.001)
   weapon.basis=weapon.basis.scaled_local(Vector3.ONE*maxf(ring_size,.001))
 if form not in ["bow","crossbow"]:return
 var nock:=Reviewed.sampled_point(state,Reviewed.NOCK)
 if form=="crossbow":nock+=Vector3.UP*.02
 if form=="bow":
  var flex:=Reviewed.scalar(state,Reviewed.FLEX)
  segment(weapon.get_node("StringLower"),BOW_LOWER+Vector3(0,.021975,-.049944)*flex,nock)
  segment(weapon.get_node("StringUpper"),BOW_UPPER+Vector3(0,-.021974,-.049942)*flex,nock)
  var charged:bool=bool(action.get("charging",false)) and phase>=.477 and phase<=.53
  for side in ["StringLower","StringUpper"]:
   var mat:=weapon.get_node(side).material_override as StandardMaterial3D
   if mat!=null:mat.emission_enabled=charged;mat.emission=Color("#dbeea1");mat.emission_energy_multiplier=.7
 else:
  segment(weapon.get_node("StringLower"),Models.ARBALEST_LOWER,nock)
  segment(weapon.get_node("StringUpper"),Models.ARBALEST_UPPER,nock)
 var arrow: Node3D=weapon.get_node("NockedArrow")
 var rest:=Vector3(0,.2,-.20) if form=="bow" else Models.ARBALEST_NOCK
 var size:=Reviewed.scalar(state,Reviewed.AMMO_SCALE)
 arrow.visible=size>.001 and not (active and phase>=float(preload("res://weapon_motion.gd").profile(form).release))
 # Size the ammunition independently of the 1.5x bow, keeping its tail on the string.
 var length_factor:=1.0/Reviewed.BOW_SCALE if form=="bow" else 1.0/Reviewed.HELD_SCALE
 arrow.scale=Vector3.ONE*maxf(size,.001)*length_factor
 arrow.position=nock-arrow.basis*rest
 if form=="bow":
  var mesh: MeshInstance3D=weapon.get_meta("flex_mesh")
  mesh.set_blend_shape_value(0,Reviewed.scalar(state,Reviewed.FLEX))
## The replacement is a rigid loop-held prop, with no Censer suspension rig.
## Only its source-derived panel mask emits. Each actor owns its material.
static func prepare_omen_lantern(weapon:Node3D)->void:
 var panels:Array=[]
 var model:Node3D=weapon.get_node("OmenLanternModel")
 for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  for slot in mesh.mesh.get_surface_count():
   var material:=mesh.get_active_material(slot) as StandardMaterial3D
   if material==null or material.emission_texture==null:continue
   var local:=material.duplicate() as StandardMaterial3D
   local.emission_enabled=true;local.emission=Color("#81d6c7");local.emission_energy_multiplier=.28
   # This prepared model has one surface. A mesh-wide instance override
   # also follows the existing spectral material replacement boundary.
   if mesh.mesh.get_surface_count()==1:mesh.material_override=local
   else:mesh.set_surface_override_material(slot,local)
   panels.append({"mesh":mesh,"slot":slot})
 weapon.set_meta("omen_panels",panels)

static func pose_omen_lantern(weapon:Node3D,phase:float,active:bool)->void:
 var contact:=float(preload("res://weapon_motion.gd").profile("censer").release)
 var pulse:=smoothstep(0.0,contact,phase)*(1.0-smoothstep(contact,1.0,phase)) if active else 0.0
 for row in weapon.get_meta("omen_panels",[]):
  # Spectral copies intentionally retain their own appearance shader.
  var material:=row.mesh.get_active_material(row.slot) as StandardMaterial3D
  if material!=null:material.emission_energy_multiplier=.28+.82*pulse

## Each link inherits the reviewed rotation in grip space. Reach upgrades lengthen the released vine.
static func draw_reviewed_lash(weapon: Node3D,state: Dictionary,reach: float,phase: float,active: bool) -> void:
 var links: Array=weapon.get_meta("vine_segments")
 var release:=float(preload("res://weapon_motion.gd").profile("whip").release)
 var envelope:=smoothstep(0,release,phase)*(1.0-smoothstep(release,1,phase)) if active else 0.0
 var motion:=preload("res://weapon_motion.gd")
 var length:=float(motion.PROFILES.whip.vine_length)*lerpf(1.0,motion.lash_reach_scale(reach),envelope)/(Reviewed.HELD_SCALE*links.size())
 var joint:=Vector3.UP*.12
 for i in links.size():
  var index:=7+i*4
  var rotation:=Reviewed.rotation(state.a,index).slerp(Reviewed.rotation(state.b,index),state.fraction)
  var bone:=Basis(rotation)
  var end:=joint+bone.y*length
  var thickness:=lerpf(1.32,.27,(i+1.0)/links.size())
  links[i].transform=Transform3D(bone.scaled_local(Vector3(thickness,length,thickness)),(joint+end)*.5)
  joint=end


static func model_scale(form: String) -> float:
 if form=="bulwark":return 1.0
 return float(Reviewed.grips.fan.scale) if form=="fan" else Polearms.SCALE
