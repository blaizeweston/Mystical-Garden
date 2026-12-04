extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Seam=preload("res://tests/support/seamroot_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Seamroot: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="seamroot_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/seam-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()
	var slot:=Seam.generate(game,actor)
	if require(slot>=0,"ordinary generated roster contains marked Seamroot"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary certified Seamroot, follow-up gate, invalid movement, real contact and stable trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	Seam.lane(game,slot,actor)
	var scout:Dictionary=game.encounter.scout(slot)
	actor.pos=Vector3(0,0,1.1)
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Seam.EMERGE) and scout.framework_sequence==0 and Vector3(scout.pos).distance_to(actor.pos)>=3.0,"actual ordinary brain moves from close range to legal emergence distance before first lock"):return
	var origin:Vector3=scout.pos;var mark:Vector3=scout.attack.to;var due:int=scout.windup
	var hp:=Vitals.current_hp(actor);actor.pos=origin.lerp(mark,.4)
	Roll.advance(game,due-20)
	if not require(Vitals.current_hp(actor)==hp and scout.pos==origin,"warning is a held origin and harmless route, not a damage lane"):return
	var capture:Dictionary=scout.attack.duplicate(true)
	var data:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(data);game.enemy_framework.invalidate();scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and scout.attack==capture,"exact committed source and landing restore through existing codec"):return
	Roll.advance(game,due)
	if not require(Vitals.current_hp(actor)==hp and scout.pos.distance_to(mark)<.05 and scout.framework_sequence==1,"actual clean evade lands at original exit and gates second beat"):return
	var deadline:int=scout.framework_cooldowns.seamroot_burrow
	actor.pos=mark+Vector3(4.0,0,0)
	Roll.advance(game,int(scout.ready)-20)
	if not require(scout.pos.distance_to(mark)<.05 and int(scout.windup)==0,"actual held post-landing recovery despite moving target"):return
	var locked:=Wicker.lock(game,slot,Seam.LASH)
	if not locked:
		var sim=game.enemy_framework.sim
		print("SEAM follow-up diagnostic ",{"body":scout.pos,"player":actor.pos,"distance":scout.pos.distance_to(actor.pos),"sequence":scout.framework_sequence,"native_step":sim.pool.sequence_step[slot],"ready":scout.ready,"now":Clock.now(),"native_ready":sim.pool.ready_at[slot],"native_tick":sim.clock.tick,"windup":scout.windup,"mode":scout.mode,"behaviour":sim.pool.behaviour[slot],"manoeuvre":sim.pool.manoeuvre[slot],"ready_special":sim.rules.attack_ready(slot,3,sim.clock.tick),"range":sim.abilities.in_reach(slot,3,0),"sees":sim.perception.sees(slot,0),"native_pos":Vector2(sim.pool.xz[slot*2],sim.pool.xz[slot*2+1])})
	if not require(locked and scout.pos.distance_to(actor.pos)<=2.61,"follow-up seek enters its real range instead of stalling outside it"):return
	var direction:=Roll.v3(scout.attack.framework_release.sector.facing)
	var lash_origin:Vector3=scout.pos
	actor.pos=lash_origin+direction*1.4;actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)<hp and scout.pos.distance_to(lash_origin)<.05 and scout.framework_sequence==0,"actual independently aimed grounded lash hits once and closes sequence"):return
	var at:Vector3=scout.pos
	actor.pos=at+Vector3(0,0,-4)
	Roll.advance(game,maxi(deadline,int(scout.ready)))
	if not require(Wicker.lock(game,slot,Seam.EMERGE),"second fresh ordinary emergence"):return
	mark=scout.attack.to;origin=scout.pos;hp=Vitals.current_hp(actor)
	actor.pos=mark;actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	scout.rooted_until=int(scout.windup)+200
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)==hp and scout.pos==origin and scout.framework_sequence==0,"root before release blocks move, impact, and subsequent arc"):return
	actor.pos=Vector3(scout.pos)+Vector3(7.2,0,0)
	Roll.advance(game,maxi(int(scout.ready),int(scout.framework_cooldowns.seamroot_burrow))-35)
	actor.pos=Vector3(scout.pos)+Vector3(7.2,0,0)
	var far_lock:=Wicker.lock(game,slot,Seam.EMERGE)
	if not far_lock:print("SEAM far approach ",{"source":scout.pos,"player":actor.pos,"distance":scout.pos.distance_to(actor.pos),"sequence":scout.framework_sequence,"windup":scout.windup})
	if not require(far_lock and scout.pos.distance_to(actor.pos)<=6.51,"first emergence also seeks from outside legal range without stalling"):return
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(row):return row.kind==13).size()==1,"stable Seamroot trophy once")
