extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Cinder=preload("res://tests/support/cinderbole_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Preview=preload("res://tests/support/cinder_wilt_preview_case.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Cinderbole: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="cinderbole_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/cinder-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Cond.STATE]=actor[Cond.STATE].clear_all()
	var slot:=Cinder.generate(game,actor,true)
	if require(slot>=0,"normal generated Cinderbole and dry approach"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Cinderbole steps, queued threshold blasts, actual damage, stable trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	var body:Dictionary=game.encounter.scout(slot)
	var start:Vector3=body.pos
	if not require(game.prepare_resumed_enemy_framework(),"ordinary shared executor"):return
	var traveled:=0.0;var last:Vector3=body.pos
	var ember:Dictionary={}
	for i in 360:
		Roll.step(game)
		traveled+=last.distance_to(body.pos)
		ember=Cinder.ember(game,slot)
		if not ember.is_empty():break
		last=body.pos
	if not require(not ember.is_empty() and traveled>=2.49 and traveled<2.6,"actual admitted movement, not idle time or teleport, emits first patch"):return
	if not require(float(ember.radius)==.65 and ember.activate>Clock.now() and ember.until-ember.activate==2200 and ember.point.distance_to(body.pos)<.10 and start.distance_to(ember.point)>2.3,"actual step location, warning and lifetime"):return
	var ember_hint:Array=game.attack_hints_snapshot().filter(func(h):return h.id==-1000-int(ember.id))
	if not require(ember_hint.size()==1 and ember_hint[0].has("cinder_left") and not ember_hint[0].active and is_equal_approx(float(ember_hint[0].cinder_duration),2.2),"real movement hazard projects warning and exact lifetime to particle owner"):return
	var hp:=Vitals.current_hp(actor)
	actor.pos=ember.point;actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
	Roll.advance(game,int(ember.activate)-20)
	if not require(Vitals.current_hp(actor)==hp,"no ember damage before its telegraph expires"):return
	Roll.advance(game,int(ember.activate))
	if not require(Vitals.current_hp(actor)<hp,"one actual active ember pulse damages participant"):return
	ember_hint=game.attack_hints_snapshot().filter(func(h):return h.id==-1000-int(ember.id))
	if not require(ember_hint.size()==1 and ember_hint[0].active and float(ember_hint[0].cinder_left)<=2.2,"particle heat follows actual hazard activation"):return
	actor.pos=Wicker.near(game,body.pos,1.8)
	if not require(Vector3(actor.pos).is_finite() and Wicker.lock(game,slot,Cinder.BASIC),"actual bough sweep commitment"):return
	var due:int=body.windup;var capture:Dictionary=body.attack.duplicate(true);var origin:Vector3=body.pos
	if not require(Cinder.cross_both(game,1,slot) and body.framework_pressure.spent==0 and body.windup==due and body.attack==capture,"two actual HP thresholds queue without replacing accepted sweep"):return
	var evade:=Wicker.near(game,origin,3.4)
	if not require(evade.is_finite(),"real outside blast position"):return
	actor.pos=evade;var serial:int=game.enemy_hazard_serial
	Roll.advance(game,due)
	var ready:int=body.ready
	var pose:Dictionary=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot()).get(slot,{})
	if not require(pose.get("mode","")=="cinder_sweep_recovery" and pose.get("total",0.)>0.,"accepted sweep publishes bounded recovery pose"):return
	Roll.advance(game,ready-20)
	if not require(body.pos==origin and body.framework_pressure.spent==0 and int(body.windup)==0 and game.enemy_hazard_serial==serial,"true recovery stays planted, no extra trail, no premature blast"):return
	if not require(not game.attack_hints_snapshot().any(func(h):return h.id==-1000-int(ember.id)),"expired authoritative patch no longer projects ember particles"):return
	if not require(Wicker.lock(game,slot,Cinder.BLAST) and body.framework_pressure.spent==1 and body.attack.framework_release.threshold==1,"first queued radial blast has independent warning"):return
	var hint:Array=game.attack_hints_snapshot().filter(func(h):return h.get("cue","")=="Bark rupture")
	if not require(hint.size()==1 and is_equal_approx(float(hint[0].radius),3.2) and body.attack.to==origin,"exact self-centered 3.2 m warning"):return
	actor.pos=Wicker.near(game,origin,1.8);actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
	hp=Vitals.current_hp(actor);due=body.windup
	Roll.advance(game,due-20)
	if not require(Vitals.current_hp(actor)==hp,"no early radial contact"):return
	Roll.advance(game,due)
	if not require(Vitals.current_hp(actor)<hp and body.framework_pressure.spent==1,"first blast once at actual committed center"):return
	pose=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot()).get(slot,{})
	var receipts:Array=game.combat_events.filter(func(e):return e.kind=="enemy_release" and e.shape=="cinder_rupture")
	if not require(pose.get("mode","")=="cinder_rupture_recovery" and receipts.size()==1 and is_equal_approx(float(receipts[0].reach),3.2),"one actual radial particle receipt with exact captured radius"):return
	actor.pos=evade
	Roll.advance(game,maxi(int(body.ready),int(body.framework_cooldowns[Cinder.BLAST]))-20)
	if not require(Wicker.lock(game,slot,Cinder.BLAST) and body.framework_pressure.spent==2 and body.attack.framework_release.threshold==2,"second threshold gets its own full warning after cooldown"):return
	hp=Vitals.current_hp(actor)
	Roll.advance(game,int(body.windup))
	if not require(Vitals.current_hp(actor)==hp and body.framework_pressure.spent==2,"outside genuinely evades second blast without repeating it"):return
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,body.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,body.pos,body.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(row):return row.kind==Cinder.KIND).size()==1,"stable Cinderbole trophy once")
