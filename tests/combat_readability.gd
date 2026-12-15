extends SceneTree
const WorldViewCase = preload("res://tests/support/world_presentation_case.gd")
const WeaponCase = preload("res://tests/support/weapon_attack_case.gd")
const OutgoingHits = preload("res://outgoing_hits.gd")
const HitSession = preload("res://network_session.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Protection = preload("res://player_protection.gd")

const WeaponActions = preload("res://player_weapon_actions.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const IncomingPlayerHit = preload("res://incoming_player_hit.gd")
const PlayerLifecycle = preload("res://player_lifecycle.gd")

const PlayerVitals = preload("res://player_vitals.gd")
const Hurt=preload("res://enemy_hurtbox.gd")
const Motion=preload("res://weapon_motion.gd")
const Feedback=preload("res://combat_feedback.gd")
var failed:=false
func check(ok: bool,message: String):
 if not ok:failed=true;printerr("FAIL combat readability: ",message)
func _initialize():call_deferred("run")
func run():
 var game=load("res://world.tscn").instantiate();var token=str(Time.get_ticks_usec())
 game.progress.path="res://.godot/readability-"+token+".cfg";game.local_character.path=game.progress.path+".character";root.add_child(game)
 game.set_process(false);game.set_physics_process(false);WorldViewCase.component(game,"combat").set_process(false)
 var p: Dictionary=game.players[1];ExpeditionCase.set_membership(game, p, true);p.pos=Vector3.ZERO;p[PlayerVitals.STATE] = p[PlayerVitals.STATE].with_hp(10);p.power=0;p.weapon=0;p.secondary=0;p.catalyst=0
 game.encounter.clear_scouts();ExpeditionCase.set_world(game, {"depth": 1});ExpeditionCase.set_world(game, {"destination": 0});game.battlefield.configure(0,1);preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
 game.enemy_mutations=0;game.enemy_growth=0;game.tactics.position=Vector3(0,0,2)
 for kind in 24:
  game.enemy_kind=kind;game.tactics.boss_kind=kind if kind>=20 else -1
  var definition: Dictionary=game.Enemies.get_kind(kind)
  check(definition.has("hitbox") and str(definition.hitbox.shape)=="body_circle","species explicitly defines a reusable body profile: "+str(kind))
  var body=load("res://assets/enemies/"+str(definition.id)+".glb").instantiate();root.add_child(body)
  var core: MeshInstance3D=body.find_child("EnemyCore",true,false)
  var box: AABB=core.global_transform*core.get_aabb()
  var extent:=maxf(maxf(absf(box.position.x),absf(box.end.x)),maxf(absf(box.position.z),absf(box.end.z)))
  check(float(definition.hitbox.radius)+.03>=extent,"profile covers the actual model core: "+str(definition.id)+" extent="+str(extent)+" radius="+str(definition.hitbox.radius))
  body.free()
  var radius:=Hurt.radius(game,-1)
  check(radius>.3,"authored body footprint: "+str(kind))
  check(not Hurt.sweep(game,-1,Vector3(-5,0,2+radius*.85),Vector3(5,0,2+radius*.85)).is_empty(),"body edge and high-speed sweep hit: "+str(kind))
  check(Hurt.sweep(game,-1,Vector3(-5,0,2+radius+.3),Vector3(5,0,2+radius+.3)).is_empty(),"outside silhouette misses: "+str(kind))
 game.enemy_kind=0;game.tactics.boss_kind=-1
 var ordinary:=Hurt.radius(game,-1);ExpeditionCase.set_world(game, {"depth": 2})
 check(Hurt.radius(game,-1)>ordinary*1.2,"leader render scale applies to hit region")
 ExpeditionCase.set_world(game, {"depth": 1});game.enemy_mutations=game.Enemies.JUVENILE;game.enemy_growth=2
 check(absf(Hurt.radius(game,-1)-ordinary*.65*1.14)<.0001,"growth and juvenile scale match renderer")
 game.enemy_mutations=0;game.enemy_growth=0;preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[Rect2(-2,.9,4,.2)])
 check(Hurt.sweep(game,-1,Vector3.ZERO,Vector3(0,0,4)).is_empty(),"wall prevents a body-edge hit through terrain")
 game.enemy_kind=20;game.tactics.boss_kind=20
 var contact:=Hurt.contact(game,-1,Vector3.ZERO)
 check(not game.battlefield.clear_line(Vector3.ZERO,contact),"large melee footprint cannot reach through overlapping cover")
 game.enemy_kind=0;game.tactics.boss_kind=-1
 game.tactics.position=Vector3(sin(1.15)*1.8,0,cos(1.15)*1.8)
 var edge_stats={"pattern":"single","reach":2.0}
 check(game.MouseCombat.contact(game,Vector3.ZERO,Vector3(0,0,2),game.enemy_contact_point(-1,Vector3.ZERO),edge_stats,"blade",-1),"visible flank intersects a melee arc despite its center being outside")
 game.tactics.position=Vector3(0,0,-1)
 check(not game.MouseCombat.contact(game,Vector3.ZERO,Vector3(0,0,2),game.enemy_contact_point(-1,Vector3.ZERO),edge_stats,"blade",-1),"body-aware melee still misses an enemy behind the player")
 game.tactics.position=Vector3(0,0,3)
 check(not game.MouseCombat.contact(game,Vector3.ZERO,Vector3(0,0,2),game.enemy_contact_point(-1,Vector3.ZERO),edge_stats,"blade",-1),"body-aware melee still respects maximum reach")
 game.tactics.position=Vector3(0,0,2)
 preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[]);game.encounter.set_hp(-1, 1)
 var stats: Dictionary=game.weapon_stats(p);stats.damage=9
 OutgoingHits.hit_world(game, HitSession.peer_for(p), -1, p.pos, stats, Time.get_ticks_msec())
 var impact: Dictionary=game.combat_events.filter(func(e):return e.kind=="impact").back()
 check(impact.amount==1 and impact.target_id==-1,"finishing blow displays actual remaining HP, not overkill")
 # Rendering requires the complete authored landmarks; collision-only fixtures
 # above intentionally omit them. Restore the floor before visual assertions.
 game.battlefield.configure(0,1)
 game.encounter.set_hp(-1, 30);game.tactics.position=Vector3(0,0,2);game._process(.016)
 var fx=WorldViewCase.component(game,"combat")
 verify_boss_visual_warnings(fx)
 fx.sync([impact,impact],[],"test",Vector3.ZERO)
 check(fx.feedback.labels.size()==1,"duplicate RPC/detail events produce one damage number")
 check(fx.active.size()==1 and fx.active[impact.id].get("family","")=="impact","one localized burst per confirmed receipt")
 var rejected: Dictionary=impact.duplicate(true);rejected.id+=300;rejected.amount=0
 fx.sync([rejected],[],"test",Vector3.ZERO)
 check(fx.active.size()==1 and fx.feedback.labels.size()==1,"zero applied damage cannot display confirmed contact")
 var original_energy: float=fx.active[impact.id].material.get_shader_parameter("energy")
 check(is_equal_approx(original_energy,fx.IMPACT_EMISSION) and fx.contact_overrides.is_empty(),"ordinary world uses production presentation")
 check(fx.feedback.flashes.size()==1,"confirmed contact flashes the enemy silhouette")
 fx.step(.18);check(fx.feedback.flashes.is_empty(),"flash restores original materials")
 fx.step(1);check(fx.feedback.labels.is_empty(),"damage text expires")
 fx.clear();fx.sync([impact],[],"fog",Vector3(25,0,25))
 check(fx.feedback.labels.is_empty() and fx.feedback.flashes.is_empty(),"unseen combat creates no text or flash through fog")
 # A confirmed scythe cut can cross into the body. The glint stays
 # between the recorded face and target, even with a very small target.
 for sample in [[1.07,1.55],[1.13,1.22],[2.3,2.8]]:
  var blade_contact: Dictionary=impact.duplicate(true)
  blade_contact.form="scythe"
  blade_contact.from=[0.,0.,0.]
  blade_contact.strike_point=[0.,0.,sample[0]]
  blade_contact.to=[0.,0.,sample[1]]
  var original:=blade_contact.duplicate(true)
  fx.sync([blade_contact,blade_contact],[],"scythe "+str(sample),Vector3.ZERO)
  var glint:Vector3=fx.active[blade_contact.id].root.position-game.stage.WILD_OFFSET
  check(glint.y>1. and glint.y<1.25 and glint.z>=sample[0]-.001 and glint.z<=sample[1]+.001,"scythe glint stays on the hit body at cutting height")
  if sample[0]<1.1:check(glint.z>1.4,"close contact follows the hook past the shaft")
  if sample[0]>2.:check(is_equal_approx(glint.z,sample[0]),"distant contact stays on the near surface")
  check(fx.active.size()==1 and blade_contact==original,"glint uses a single unchanged receipt")
 fx.clear()
 var nearby: Array=[]
 for index in 3:
  var x: float=[0.,.7,4.][index]
  nearby.append({"id":1200+index,"role":"enemy_sweep","cue":"Needle stab","from":[x,0.,0.],"to":[x,0.,1.],"face":[x,0.,1.],"radius":1.65,"span":.72,"active":false,"remaining":.6})
 fx.sync([],nearby,"nearby",Vector3.ZERO)
 check(fx.hints.values().all(func(h):return h.root.visible and h.mesh.mesh.get_surface_count()>0),"all ordinary attacks retain their individual danger footprints")
 check(fx.hints[1200].label.visible and not fx.hints[1201].label.visible and fx.hints[1202].label.visible,"nearby identical attacks share the closest name and a distant threat keeps its label")
 fx.sync([],nearby.slice(1),"nearby",Vector3.ZERO)
 check(fx.hints[1201].label.visible,"remaining warning regains its own label as a nearby one expires")
 for warning in nearby:
  warning.role="charge";warning.cue="Bramble roll";warning.width=.83
 nearby.reverse()
 fx.sync([],nearby,"charges",Vector3.ZERO)
 check(fx.hints[1200].label.visible and not fx.hints[1201].label.visible and fx.hints[1202].label.visible,"Bramble roll prioritizes the nearest name regardless of replication order")
 preload("res://enemy_move_feedback.gd").release(game,"wicker_spring",Vector3.ZERO,Vector3.RIGHT,1.0)
 var spring: Dictionary=game.combat_events.back().duplicate()
 spring.age=float(spring.duration)*.98
 fx.sync([spring],[],"spring",Vector3.ZERO)
 check(fx.active[spring.id].mesh.mesh.get_surface_count()==1,"a spring landing received during the final fade retains a valid landing ring")
 fx.step(float(spring.duration)*.03)
 check(not fx.active.has(spring.id),"fading spring ring expires with its release")
 game.emit_combat_event("proc","Bramble Snare",Vector3.ZERO,Vector3.RIGHT,.45,Color.WHITE,0.0,-1,{"form":"trap_contact"})
 var trap_contact: Dictionary=game.combat_events.back()
 fx.sync([trap_contact],[],"trap contacts",Vector3.ZERO)
 check(fx.active.has(trap_contact.id) and fx.feedback.labels.is_empty(),"ordinary snare contact keeps its particles without repeating the skill name over the rooted target")
 fx.motion_overrides["text.detail"]=1
 fx.sync([trap_contact],[],"detailed trap contacts",Vector3.ZERO)
 check(fx.feedback.labels.size()==1 and fx.feedback.labels[0].node.text=="Bramble Snare","detailed feedback shows the per-target trap contact")
 fx.motion_overrides.erase("text.detail")
 # Real cursor projectile crosses the first body, stops its visual and cannot hit the second.
 p.frame=2;p.weapon_kind=0;p[WeaponActions.STATE] = p[WeaponActions.STATE].with_ready_at(0);p[WeaponActions.STATE] = p[WeaponActions.STATE].clear_active();p.cast_until=0;p.mouse_aim=true;p.aim_direction=Vector3.RIGHT
 game.encounter.set_hp(-1, 30);game.tactics.position=Vector3(1,0,0);game.encounter.clear_scouts();game.encounter.register_scout(game.make_scout(0,Vector3(2,0,0),1));game.encounter.set_hp(0, 30)
 game.weapon_attacks.clear();game.combat_events.clear();WeaponCase.start(game,1,p.pos)
 var shot: Dictionary=game.weapon_attacks.views()[0]
 WeaponCase.advance(game,int(shot.due))
 check(game.enemy_health()<30 and game.encounter.hp(0)==30,"single-target shot hits the first swept body only")
 check(game.combat_events.any(func(e):return e.kind=="projectile_end"),"confirmed projectile hit terminates flight visual")
 fx.clear();fx.sync(game.combat_events_snapshot(),[],"projectile",p.pos)
 check(not fx.active.values().any(func(e):return e.event.kind=="projectile"),"hit projectile is removed from rendered effects")
 var receipts: Array=game.combat_events_snapshot()
 receipts.reverse()
 fx.clear();fx.sync(receipts,[],"reordered",p.pos)
 check(not fx.active.values().any(func(e):return e.event.kind=="projectile"),"a late release cannot resurrect a terminated arrow")
 fx.feedback.proc_caption("Echo",Vector3.ZERO,Color.WHITE,520,false)
 fx.feedback.proc_caption("Echo",Vector3.ZERO,Color.WHITE,521,false)
 check(fx.feedback.labels.back().node.text=="Echo ×2","local duplicate proc captions retain the occurrence count")
 fx.feedback.proc_caption("Echo",Vector3.ZERO,Color.WHITE,522,true)
 check(fx.feedback.labels.back().node.text=="Echo","detailed captions stay available")
 var hp_before_dodge:=PlayerVitals.current_hp(p)
 var before_dodge: Vector3=p.pos
 game.combat_events.clear();game.dodge_player(1,Vector2.RIGHT)
 var scuffs: Array=game.combat_events.filter(func(e):return e.kind=="dodge")
 check(scuffs.size()==1 and p.pos!=before_dodge and PlayerVitals.current_hp(p)==hp_before_dodge,"accepted ordinary displacement emits one foot cue")
 game.dodge_player(1,Vector2.RIGHT)
 check(game.combat_events.filter(func(e):return e.kind=="dodge").size()==1,"unready dodge emits no foot cue")
 p.pos=before_dodge
 var terminal: Dictionary=receipts.filter(func(e):return e.kind=="projectile_end")[0]
 var arrow_hit: Dictionary=receipts.filter(func(e):return e.kind=="impact" and e.shape=="hit")[0]
 check(fx.point(arrow_hit.strike_point).distance_to(fx.point(terminal.to))<.001,"arrow splinters originate at its swept termination point")
 # Every ability family has a distinct mesh and a readable name; no legacy ring needed.
 game.combat_events.clear();fx.clear()
 for mode in ["guard","growth","bind","charge","salvo","quake"]:
  game.emit_combat_event("ability",mode,Vector3.ZERO,Vector3(0,0,2),.8,Color("#a6e5bc"),2,1)
 fx.sync(game.combat_events_snapshot(),[],"abilities",p.pos);fx.step(.2)
 check(fx.active.size()==6 and fx.feedback.labels.size()==6,"six ability families have geometry and labels")
 check(Feedback.family("guard")!=Feedback.family("bind") and Feedback.family("salvo")!=Feedback.family("growth"),"control, guard, ranged and restore styles differ")
 var actor: Dictionary={};var packet={"active":true,"phase":.1,"combo":12,"duration":500,"form":"weapon"}
 Motion.advance(actor,packet,1.0/240)
 for i in 24:Motion.advance(actor,packet,1.0/240)
 check(float(actor.motion_phase)>.29,"guest pose advances between network packets")
 packet.phase=.12;var after:=Motion.advance(actor,packet,.001)
 check(after.phase>.29,"late phase cannot rewind an ongoing attack")
 p[PlayerVitals.STATE] = p[PlayerVitals.STATE].with_hp(10);p[Protection.STATE] = p[Protection.STATE].grant(Time.get_ticks_msec()+2000,1,Time.get_ticks_msec(),game.participation.epoch());p[Conditions.STATE] = p[Conditions.STATE].clear_grace()
 game.combat_events.clear();IncomingPlayerHit.resolve_world(game, 1, PlayerLifecycle.generation(p), Time.get_ticks_msec(), 1)
 check(PlayerVitals.current_hp(p)==10 and game.combat_events.back().shape=="block","blocked contact is labeled without inventing damage")
 var delayed: Dictionary=game.combat_events.back().duplicate();delayed.age=.7;delayed.duration=.85
 var key:=str([game.participation.route(),game.participation.floor(),game.participation.seed()])
 game.receive_combat_event(delayed,key)
 var received: Array=game.guest_combat_events({})
 check(received.size()==1 and float(received[0].age)>=.7,"delayed event keeps host age rather than restarting its animation")
 # Rollback drops damage and its visual event together.
 game.combat_events.clear();game.encounter.set_hp(-1, 30);var old_hp: int=game.enemy_health()
 var committed=game.Transactions.run(game,func():OutgoingHits.hit_world(game, HitSession.peer_for(p), -1, p.pos, stats, Time.get_ticks_msec());game.SaveBatch.failure=ERR_CANT_CREATE)
 check(committed==false and game.enemy_health()==old_hp and game.combat_events.is_empty(),"rolled-back damage cannot leave a confirmed-hit event")
 fx.sync([],[],"garden",Vector3.ZERO);check(fx.feedback.labels.is_empty() and fx.feedback.flashes.is_empty(),"floor cleanup includes labels and material overlays")
 var comfort=preload("res://visual_preferences.gd").normalize({"level":"Low","fragments":0.4,"flash":0.0,"captions":false,"damage_numbers":false,"spectral":0.4})
 fx.apply_local_visuals(comfort)
 var hit=arrow_hit.duplicate(true)
 hit.age=0.0
 var health_before=game.enemy_health()
 fx.sync([hit],[],"local quality",fx.point(hit.to))
 check(fx.active.has(hit.id) and fx.feedback.labels.is_empty() and fx.feedback.flashes.is_empty(),"reducing flashes and numbers keeps the confirmed impact")
 var burst: ShaderMaterial=fx.active[hit.id].material
 check(is_zero_approx(burst.get_shader_parameter("flash_strength")) and burst.get_shader_parameter("fragment_count")==2.0,"local contact controls reach the actual shader")
 fx.feedback.proc_caption("Test",Vector3.ZERO,Color.WHITE,42,false)
 check(fx.feedback.labels.is_empty(),"routine captions can be hidden independently")
 fx.feedback.proc_caption("Test",Vector3.ZERO,Color.WHITE,42,true)
 fx.feedback.confirmed({"shape":"heal","amount":1,"color":Color.GREEN,"id":43},Vector3.ZERO)
 fx.feedback.confirmed({"shape":"block","id":44},Vector3.ZERO)
 check(fx.feedback.labels.size()==3 and game.enemy_health()==health_before,"developer detail, healing and protection survive reduced effects")
 var arc:={"id":1701,"kind":"link","shape":"storm_arc","from":[6.3,0,0],"to":[8.5,0,0],"duration":.25,"reach":0.0,"color":"#e3d184","combo":1,"form":"fork"}
 for level in ["Low","High"]:
  fx.apply_local_visuals(preload("res://visual_preferences.gd").normalize({"level":level}))
  fx.sync([arc],[],"storm-"+level,Vector3.ZERO)
  var bolt: Dictionary=fx.active[arc.id]
  var surface: ShaderMaterial=bolt.astral.material_override
  check(bolt.root.visible and Vector3(surface.get_shader_parameter("storm_sight")).is_equal_approx(Vector3(-6.3,0,6.8)) and not surface.get_shader_parameter("show_contact"),"Storm clips a crossing filament and withholds hidden endpoint sparks on "+level)
  fx.sync([],[],"storm-"+level,Vector3.RIGHT*2)
  fx.step(.01)
  check(bolt.root.visible and surface.get_shader_parameter("show_contact"),"the original contact becomes visible as the observer moves")
  fx.sync([],[],"storm-"+level,Vector3.LEFT*2)
  fx.step(.01)
  check(not bolt.root.visible,"a wholly hidden segment disappears during playback")
  fx.sync([],[],"storm-"+level,Vector3.ZERO)
  fx.step(.01)
  check(bolt.root.visible and not surface.get_shader_parameter("show_contact"),"a returning viewer sees only the in-range filament")
 game.queue_free();await process_frame
 if not failed:print("PASS: 24 scaled body footprints, swept edge hits, cover, confirmed damage, visual termination, fog, six ability families, smooth packet phases and rollback")
 quit(1 if failed else 0)


func verify_boss_visual_warnings(fx: Node) -> void:
 var hints := [
  {"role":"orchard_wave","profile":"small"},
  {"role":"drowned_breach"},
  {"role":"matriarch_rake","span":1.9},
  {"role":"bloom_ring","inner":1.25},
  {"role":"lair_phase","lair":"water"},
  {"role":"orchard_sweep","lair":"root","span":1.9,"inner":.5},
  {"role":"enemy_sweep","span":1.9},
 ]
 for index in hints.size():
  hints[index].merge({"id":100+index,"cue":"Wind-up","from":[0,0,0],"to":[0,0,0],"face":[0,0,1],"radius":3.0,"remaining":.8,"elapsed":.4})
 fx.clear()
 fx.sync([],hints,"boss-tells",Vector3.ZERO)
 var palette: Array[String] = []
 for index in range(hints.size()-1):
  var hint: Dictionary = fx.hints[100+index]
  var art := hint.mesh as MeshInstance3D
  check(hint.root.visible and art.mesh.get_surface_count()>0 and not hint.has("label"),"%s retains its world shape and never creates a label" % hints[index].role)
  if index<4:
   var tint := (art.material_override as StandardMaterial3D).albedo_color
   palette.append(tint.to_html(false))
 check(palette.size()==4 and palette.all(func(color):return palette.count(color)==1),"all four bosses have distinct tell colors")
 check(fx.hints[106].has("label") and fx.hints[106].label.visible,"ordinary enemy attacks still display their captions")
 for state in ["uprooting","drowned_settle","matriarch_braced","bloom_recovery","core_exposed","nursery_lull","memory_exposed"]:
  var event_id: int=201+state.hash()
  fx.statuses.consume({"id":event_id,"kind":"status","shape":state,"form":"enemy","combo":-1,"color":Color.WHITE})
  check(not fx.statuses.active.has(event_id),"%s leaves the recovery tell to the boss's pose" % state)
 fx.clear()
