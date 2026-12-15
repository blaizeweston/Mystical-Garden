extends SceneTree
const WorldViewCase = preload("res://tests/support/world_presentation_case.gd")
const WeaponCase = preload("res://tests/support/weapon_attack_case.gd")

const WeaponActions = preload("res://player_weapon_actions.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const PlayerVitals = preload("res://player_vitals.gd")
const Motion=preload("res://weapon_motion.gd")
const Contact=preload("res://weapon_contact.gd")
const Avatar=preload("res://traveller_avatar.gd")
const Field=preload("res://field_traveller.gd")
const Models=preload("res://plant_weapon_models.gd")
const Visuals=preload("res://weapon_visuals.gd")
var failed:=false
func check(ok: bool,message: String):
 if not ok:failed=true;printerr("FAIL weapon actions: ",message)
func _initialize():call_deferred("run")
func run():
 var segment:=MeshInstance3D.new();segment.mesh=CylinderMesh.new();segment.mesh.height=1.0
 var a:=Vector3(-.1,.3,-.4);var b:=Vector3(.2,.1,.2)
 preload("res://weapon_visuals.gd").segment(segment,a,b)
 check((segment.transform*Vector3(0,.5,0)).distance_to(b)<.0001 and (segment.transform*Vector3(0,-.5,0)).distance_to(a)<.0001,"rotated string/vine segments end at their actual endpoints")
 segment.free()
 var game=load("res://world.tscn").instantiate();var token:=str(Time.get_ticks_usec())
 game.progress.path="res://.godot/weapon-actions-"+token+".cfg";game.local_character.path=game.progress.path+".character";root.add_child(game)
 game.set_process(false);game.set_physics_process(false);WorldViewCase.component(game,"combat").set_process(false)
 var p: Dictionary=game.players[1];ExpeditionCase.set_membership(game, p, true);p.pos=Vector3.ZERO;p[PlayerVitals.STATE] = p[PlayerVitals.STATE].with_hp(10);p.power=0;p.weapon=0;p.secondary=0;p.catalyst=0;p.facing=Vector3(0,0,1);p.aim_direction=p.facing;p.mouse_aim=true
 game.battlefield.configure(0,1);game.encounter.clear_scouts();game.encounter.set_hp(-1, 100);game.tactics.position=Vector3(0,0,1.4)
 scythe_contacts(game)
 var actor: Dictionary=game.stage.avatar_models.get(1,{})
 game._process(.016);actor=game.stage.avatar_models[1]
 for sex in 2:
  p.character.appearance[5]=sex
  Avatar.swap(actor,sex)
  var poses: Array=[]
  for c in 5:
   for w in 3:
    p.frame=c;p.weapon_kind=w;p[WeaponActions.STATE] = p[WeaponActions.STATE].clear_active();p.cast_until=0;p[WeaponActions.STATE] = p[WeaponActions.STATE].with_ready_at(0)
    var form:=Motion.form(p);var profile:=Motion.profile(form)
    for variant in profile.basic_variants:
     check(actor.field_rig.player.has_animation(variant.clip),"reviewed basic clip on the visible rig: "+str(variant.clip))
    Avatar.animate(actor,true,float(profile.release),form,{"equipped":true,"maintaining":true,"delivery":"tether","clip":"Attack_wand_forward"} if form=="threadbloom" else {"equipped":true},1.0)
    var hand: int=actor.field_rig.skeleton.find_bone("hand_r")
    var left: int=actor.field_rig.skeleton.find_bone("hand_l")
    var signature:=str([actor.field_rig.skeleton.get_bone_global_pose(hand),actor.field_rig.skeleton.get_bone_global_pose(left)])
    if not poses.has(signature):poses.append(signature)
    game.stage.update_avatar(game.stage.avatars[1],actor,game.actor_presentation.avatar(1,Time.get_ticks_msec()),game.Stage.WILD_OFFSET,.016)
    if form=="ring":
     # Let the throwing hand close around the replacement disc after release.
     Avatar.animate(actor,false,0,form,{"equipped":true},1)
     preload("res://weapon_visuals.gd").animate(actor,form,0,false,0,3)
    var left_palm:=Field.hand(actor,true)
    var right_palm:=Field.hand(actor,false)
    var anchor:=Visuals.grave_mount(actor,0.0,false,Time.get_ticks_msec()/1000.0).origin if form=="whip" else preload("res://living_bulwark_visuals.gd").forearm_transform(actor).origin if form=="bulwark" else preload("res://graft_talon_visuals.gd").mount(actor,false).origin if form=="knives" else left_palm if form=="bow" else preload("res://seed_focus_animation.gd").held_center(actor.field_rig) if form=="orb" else right_palm
    var handle: Vector3=actor.visual_weapon.to_global(actor.visual_weapon.get_meta("handle",Vector3.ZERO))
    check(actor.visual_weapon.is_visible_in_tree() and handle.distance_to(anchor)<(.025 if form in ["knives","ring","whip"] else .001),"visible weapon follows its field attachment: "+form)
    check(actor.has("secondary_weapon")== (form=="knives"),"no residual off-hand weapon "+form)
    if Models.MODELS.has(form):
     var mesh: Node3D=actor.visual_weapon.get_node_or_null(Models.MODELS[form].name)
     check(is_instance_valid(mesh) and (mesh is MeshInstance3D or not mesh.find_children("*","MeshInstance3D",true,false).is_empty()),"the authored model is built through the normal equipment path "+form)
    if form=="knives":
     var offhand: Node3D=actor.secondary_weapon
     check(offhand.has_node("GraftTalonModel") and offhand.global_transform.is_equal_approx(preload("res://graft_talon_visuals.gd").mount(actor,true)),"the mirrored plate follows the left forearm")
    if form=="crossbow":
     arbalest_pose(actor,sex,profile)
    if form=="whip":
     lash_pose(actor,sex)
     lash_contacts(game)
    if form in ["spear","staff","wand"]:
     Avatar.animate(actor,true,float(profile.release),form,{"equipped":true},1.0)
     preload("res://weapon_visuals.gd").animate(actor,form,float(profile.release),true,0,float(game.Classes.DEFINITIONS[c].weapons[w].reach),{"delivery":"line" if form=="spear" else "projectile"})
     var tip: Node3D=actor.visual_weapon.get_node("WeaponTip")
     check((tip.global_position-Field.hand(actor,false)).dot(Vector3(0,0,1))>0,"weapon tip points toward its attack on model "+str(sex)+":"+form)
    if form=="bow":
     var sample_phase:=float(profile.release)-.01
     Avatar.animate(actor,true,sample_phase,form,{"equipped":true},1.0)
     preload("res://weapon_visuals.gd").animate(actor,form,sample_phase,true,0,6)
     var nock: Vector3=actor.visual_weapon.get_node("NockedArrow").to_global(Vector3(0,.2,-.2))
     check(nock.distance_to(Field.hand(actor,false))<.035,"visible draw hand reaches the bow string on body "+str(sex))
    var stats: Dictionary=game.weapon_stats(p);var description:=Contact.describe(form,stats)
    check(float(description.contact)==float(profile.release),"shared contact marker "+form)
    var outline:=Contact.outline(description,p.pos,p.pos+p.facing*float(stats.reach))
    check(outline.size()==2 if form=="threadbloom" else outline.size()>16,"visible delivery footprint "+form)
    game.weapon_attacks.clear();game.combat_events.clear();game.encounter.set_hp(-1, 100);game.tactics.position=Vector3(0,0,1.4)
    if form in ["orb","censer"]:game.mouse_controls.receive(game,1,Vector2(0,3.4),false,Time.get_ticks_msec())
    else:game.mouse_controls.states.erase(1)
    WeaponCase.start(game,1,p.pos)
    check(not game.combat_events.any(func(e):return e.kind=="windup"),"no generic circle at weapon wind-up "+form)
    check(game.weapon_attacks.pending_count()==1,"one coherent attack record "+form)
    var shot: Dictionary=game.weapon_attacks.views()[0]
    check(int(shot.release)-Time.get_ticks_msec()<=roundi(float(p[WeaponActions.STATE].duration_ms())*float(profile.release))+1,"release follows clip "+form)
    if Motion.is_projectile(form):
     check(game.combat_events.is_empty(),"projectile cannot appear before release "+form)
     WeaponCase.advance(game,int(shot.release)-1);check(game.enemy_health()==100,"no pre-release damage "+form)
     WeaponCase.advance(game,int(shot.due)+2)
     var flight: Array=game.combat_events.filter(func(e):return e.kind=="projectile")
     check(flight.size()==int(profile.get("projectiles",1)) and str(flight[0].form)==form,"matching projectiles "+form)
     if form=="fan":
      check(flight.size()==1 and flight[0].shape=="chorus_note" and flight[0].weapon_release.rim==1,"one note leaves the actual instrument")
      WeaponCase.advance(game,int(shot.due)+300)
      check(game.enemy_health()==100-int(shot.stats.preview_strike_hp) and game.weapon_attacks.is_empty(),"one direct note cannot repeat a lone target")
     if form=="orb":
      Avatar.animate(actor,true,float(profile.release),form,{"equipped":true,"aim_yaw":0.0},1.0)
      Visuals.animate(actor,form,float(profile.release),true,0.0,float(stats.reach))
      var center := Visuals.Models.MODELS.orb.grip as Vector3
      var release: Vector3=actor.visual_weapon.to_global(center)
      var muzzle: Vector3=Vector3(flight[0].from[0],float(flight[0].height),flight[0].from[2])+game.Stage.WILD_OFFSET
      check(release.distance_to(muzzle)<.16,"physical projectile originates in the held seed on both rigs")
     check(absf(float(flight[0].projectile_radius)-float(profile.projectile_radius))<.0001,"projectile width matches collision "+form)
     if form=="ring":
      check(flight[0].shape=="briar_disc_primary" and game.weapon_attacks.disc_projection(1).get("disc_away",false) and actor.visual_weapon.has_node("AwayDisc"),"one physical disc follows the authoritative projected position")
     elif form=="orb":
      WorldViewCase.component(game,"combat").sync([flight[0]],[],"weapon-model-flight",p.pos)
      var glyph: Node3D=WorldViewCase.component(game,"combat").active[int(flight[0].id)].glyph
      check(glyph.has_node(Models.MODELS[form].name),"the released projectile carries the held model "+form)
    else:
     WeaponCase.advance(game,int(shot.due)-1);check(game.enemy_health()==100,"melee waits for authored contact "+form)
     WeaponCase.advance(game,int(shot.due)+1)
     if form=="orb":
      check(game.enemy_health()==100 and game.combat_events.any(func(e):return e.kind=="projectile" and e.shape=="seed_focus_seed"),"seed flies independently without hitting")
      var released:Dictionary=game.weapon_attacks.inspect(int(shot.queue_id))
      WeaponCase.advance(game,int(released.arrival));check(game.enemy_health()==100,"germination never deals early damage")
      WeaponCase.advance(game,int(released.due))
     elif form=="bell":
      var wave:Dictionary=game.weapon_attacks.inspect(int(shot.queue_id))
      check(game.enemy_health()==100,"expanding wave has not instantly damaged distant foe")
      WeaponCase.advance(game,int(wave.due))
     elif form=="censer":
      var omen:Dictionary=game.weapon_attacks.inspect(int(shot.queue_id))
      check(game.enemy_health()==100 and not game.combat_events.any(func(e):return e.kind=="projectile"),"projected omen waits and has no physical flight")
      WeaponCase.advance(game,int(omen.due))
     check(game.enemy_health()<100,"authored contact reaches foe "+form)
     if Motion.is_autonomous(form):
      if form=="orb":check(game.combat_events.any(func(e):return e.kind=="field" and e.shape=="seed_focus_burst") and game.weapon_attacks.is_empty(),"one resolved seed eruption")
      elif form=="bell":check(game.combat_events.any(func(e):return e.kind=="field" and e.shape=="bloom_bell_wave") and game.weapon_attacks.is_empty(),"one completed expanding Bell wave")
      elif form=="censer":check(game.combat_events.any(func(e):return e.kind=="field" and e.shape=="omen_bloom") and game.weapon_attacks.is_empty(),"one completed Omen burst")
      else:check(game.combat_events.any(func(e):return e.kind=="field" and e.shape=="spore_staff_cloud") and game.weapon_attacks.pending_count()==1,"one released autonomous area")
     elif form=="threadbloom":
      check(game.combat_events.any(func(e):return e.kind=="link" and e.shape=="threadbloom") and not game.combat_events.any(func(e):return e.kind=="swing"),"selected tether uses no sweeping area indicator")
     else:
      var event: Dictionary=game.combat_events.filter(func(e):return e.kind=="swing")[0]
      check(str(event.pattern)==str(description.pattern) and float(event.width)==float(description.width),"effect and hit geometry share dimensions "+form)
  check(poses.size()==15,"fifteen genuinely distinct two-hand poses on model "+str(sex)+", got "+str(poses.size()))
 p.frame=0;p.weapon_kind=0;var altered: Dictionary=game.weapon_stats(p);altered.pattern="line"
 var front:=Contact.describe("bulwark",altered)
 check(front.pattern=="crescent","Living Bulwark retains its maintained front delivery")
 p.weapon_kind=1;altered=game.weapon_stats(p);altered.pattern="sweep"
 var cleave:=Contact.describe("spear",altered)
 check(cleave.pattern=="sweep" and cleave.clip=="Attack_spear_sweep","crafted spear sweep uses its matching action")
 # Narrow thrusts cannot hit something outside their visible corridor.
 p.frame=0;p.weapon_kind=1;var stats: Dictionary=game.weapon_stats(p)
 game.tactics.position=Vector3(1.1,0,1.4);check(not Contact.accepts(game,-1,p.pos,Vector3(0,0,3),"spear",stats),"no invisible wide spear strip")
 game.tactics.position=Vector3(.3,0,1.4);check(Contact.accepts(game,-1,p.pos,Vector3(0,0,3),"spear",stats),"visible spear corridor clips body edge")
 p.frame=4;p.weapon_kind=0;stats=game.weapon_stats(p);game.tactics.position=Vector3(0,0,-1.5)
 check(Contact.accepts(game,-1,p.pos,Vector3(0,0,3),"bell",stats),"bell pulse surrounds the caster")
 p.weapon_kind=1;stats=game.weapon_stats(p)
 check(not Contact.accepts(game,-1,p.pos,Vector3(0,0,3),"censer",stats),"retained forward Core contact geometry excludes rear foes")
 p.weapon_kind=2;p[WeaponActions.STATE] = p[WeaponActions.STATE].with_ready_at(0);p.cast_until=0;game.combat_events.clear();game.weapon_attacks.clear()
 game.encounter.set_hp(-1, 100);game.tactics.position=Vector3(0,0,3)
 var outer: Dictionary=game.make_scout(0,Vector3(.96,0,3.1),1)
 var outside: Dictionary=game.make_scout(0,Vector3(2,0,3.1),2)
 var distant:Dictionary=game.make_scout(0,Vector3(9,0,9),3)
 game.encounter.clear_scouts();game.encounter.register_scout(outer);game.encounter.register_scout(outside);game.encounter.register_scout(distant)
 WeaponCase.start(game,1,p.pos)
 var fan: Dictionary=game.weapon_attacks.views()[0]
 WeaponCase.advance(game,int(fan.release))
 WeaponCase.advance(game,int(fan.due)+350)
 for step in 4:WeaponCase.advance(game,int(fan.due)+500+step*100)
 check(game.enemy_health()<100 and game.encounter.hp_for(outer)<outer.max_hp and game.encounter.hp_for(outside)<outside.max_hp and game.encounter.hp_for(distant)==distant.max_hp,"one note cascades to real nearby targets but not a distant body")
 game.encounter.clear_scouts()
 p.frame=2;p.weapon_kind=0;p[WeaponActions.STATE] = p[WeaponActions.STATE].with_ready_at(0);p.cast_until=0;game.combat_events.clear();game.weapon_attacks.clear();game.tactics.position=Vector3(0,0,2)
 WeaponCase.start(game,1,p.pos);var bow: Dictionary=game.weapon_attacks.views()[0]
 p.pos=Vector3(1,0,0);WeaponCase.advance(game,int(bow.release))
 bow=game.weapon_attacks.inspect(int(bow.queue_id))
 check(Vector3(bow.origin).x>.9,"moving bow releases from the current grip, not the old position")
 game.queue_free();await process_frame
 if not failed:print("PASS: 30 model/weapon combinations, 15 Blender clip pairs, grips, no firing circles, shared areas, release timing and moving muzzles")
 quit(1 if failed else 0)


func arbalest_pose(actor: Dictionary, sex: int, profile: Dictionary) -> void:
 var yaw:=.47
 var phase:=float(profile.release)-.01
 var action: Dictionary={"equipped":true,"aim_yaw":yaw,"contact":profile.release}
 Avatar.animate(actor,true,phase,"crossbow",action,1.0)
 Visuals.animate(actor,"crossbow",phase,true,yaw,6.0)
 var weapon: Node3D=actor.visual_weapon
 check(weapon.to_global(weapon.get_meta("support_grip")).distance_to(Field.hand(actor,true))<.035,"the arbalest seats in both palms on body "+str(sex))
 var arrow: Node3D=weapon.get_node("NockedArrow")
 var nock:=arrow.transform*Models.ARBALEST_NOCK
 check(arrow.visible,"the bolt is seated during wind-up")
 for side in [-1.0,1.0]:
  var string: MeshInstance3D=weapon.get_node("StringLower" if side<0 else "StringUpper")
  var half: float=string.mesh.height*.5
  check((string.transform*(Vector3.UP*half)).distance_to(nock)<.001,"string halves meet the nocked bolt")
  check((string.transform*(Vector3.DOWN*half)).distance_to(Visuals.limb_tip("crossbow",side))<.001,"string stays seated on the limb tip")
 Visuals.animate(actor,"crossbow",float(profile.release),true,yaw,6.0)
 check(not arrow.visible,"the loaded bolt disappears at the release frame")


func lash_pose(actor: Dictionary, sex: int) -> void:
 var weapon:Node3D=actor.visual_weapon
 var model:Node3D=actor.model
 var old_yaw:=model.rotation.y
 var release:=float(Motion.profile("whip").release)
 check(not weapon.has_meta("vine_segments") and weapon.has_node("GraveGraspModel"),"Grave Grasp is the prepared floating equipment, not a lash")
 for step in [1,2]:
  var clip:String=Motion.basic_variant("whip",step).clip
  var yaw:=.73 if step==2 else -.35
  model.rotation.y=yaw
  var action:={"equipped":true,"clip":clip,"aim_yaw":yaw,"combo":step}
  Avatar.animate(actor,false,0,"whip",action,1.)
  Visuals.animate(actor,"whip",0.,false,yaw,3.4,action)
  var shoulder:Vector3=weapon.global_position
  Avatar.animate(actor,true,release,"whip",action,.016)
  Visuals.animate(actor,"whip",release,true,yaw,3.4,action)
  var forward:Vector3=model.global_basis.z.normalized()
  check((weapon.global_position-shoulder).dot(forward)>.15 and weapon.global_position.distance_to(Visuals.grave_mount(actor,release,true,Time.get_ticks_msec()/1000.).origin)<.002,"focus moves forward at cast on body "+str(sex))
  Avatar.animate(actor,true,1.,"whip",action,.016)
  Avatar.animate(actor,false,0.,"whip",action,1.)
  Visuals.animate(actor,"whip",0.,false,yaw,3.4,action)
  check(weapon.global_position.distance_to(shoulder)<.09,"focus recovers its hovering shoulder position")
 model.rotation.y=old_yaw


func lash_contacts(game: Node) -> void:
 var previous:Vector3=game.tactics.position
 var stats:={"pattern":"line","reach":3.4,"weapon_variant":"Attack_whip_forehand"}
 var radius:=preload("res://enemy_hurtbox.gd").radius(game,-1)
 for step in [1,2]:
  stats.weapon_variant=Motion.basic_variant("whip",step).clip
  var shape:=Contact.describe("whip",stats)
  check(shape.pattern=="line" and is_equal_approx(float(shape.width),.4),"one directional ground footprint")
  game.tactics.position=Vector3(.3+radius,0,1.8)
  check(Contact.accepts(game,-1,Vector3.ZERO,Vector3.BACK,"whip",stats),"path includes intersecting body")
  game.tactics.position=Vector3(.5+radius,0,1.8)
  check(not Contact.accepts(game,-1,Vector3.ZERO,Vector3.BACK,"whip",stats),"path excludes off-lane body")
  game.tactics.position=Vector3(0,0,3.4)
  check(Contact.accepts(game,-1,Vector3.ZERO,Vector3.BACK,"whip",stats),"path reaches the intended endpoint")
 game.tactics.position=previous

func scythe_contacts(game: Node) -> void:
 var previous: Vector3=game.tactics.position
 var reach:=float(game.Classes.DEFINITIONS[3].weapons[1].reach)
 var facing:=Vector3.BACK.rotated(Vector3.UP,.7)
 for step in [1,2]:
  var variant:=Motion.basic_variant("scythe",step)
  var stats:={"pattern":"sweep","reach":reach,"weapon_variant":variant.clip}
  var shape:=Contact.describe("scythe",stats)
  var outline:=Contact.outline(shape,Vector3.ZERO,facing)
  var polygon:=PackedVector2Array()
  for point in outline:polygon.append(Vector2(point.x,point.z))
  var limits:=Vector2(-76,56) if step==1 else Vector2(-114,60)
  for edge in [1,outline.size()-1]:
   var angle:=rad_to_deg(facing.signed_angle_to(outline[edge],Vector3.UP))
   check(absf(angle-(limits.x if edge==1 else limits.y))<.01 and is_equal_approx(outline[edge].length(),reach),"Scythe sector ends at the measured angle and full reach")
  # Include the newly covered follow-through and the far side of the return.
  # Miss probes leave room for the target's hurt radius at the boundary.
  for degrees in [-136,-107,-95,-74,-35,22,50,55,80,90]:
   game.tactics.position=facing.rotated(Vector3.UP,deg_to_rad(degrees))*reach*.98
   var at: Vector3=game.tactics.position
   var inside:=Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),polygon)
   check(inside==(degrees>=limits.x and degrees<=limits.y),"Scythe footprint follows "+str(variant.clip))
   check(Contact.accepts(game,-1,Vector3.ZERO,facing,"scythe",stats)==inside,"host and indicator agree on "+str([variant.clip,degrees]))
 game.tactics.position=previous
