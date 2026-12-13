extends SceneTree
## Real ordinary spawn, dormant/wake admission, fixed moving leading hit,
## recipient-local trailing slow, recovery, state reconstruction and loot.
const Case=preload("res://tests/support/expedition_case.gd")
const Mould=preload("res://tests/support/mouldmass_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Fields=preload("res://enemy_motion_fields.gd")
const Motion=preload("res://mob_sim/abilities/committed_motion.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Attacks=preload("res://enemy_attack.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,message:String)->bool:
	print("PASS " if ok else "FAIL ordinary Mouldmass: ",message)
	if not ok:failed=true
	return ok

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="mouldmass_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/mould-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(20000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true)
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	var slot:=Mould.generate(game,actor,1)
	if require(slot>=0,"actual generated terrain selects a stable dormant Mouldmass"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Mouldmass dormant/wake, true front hit, non-damaging trailing slow, regrouping, reconstruction and stable trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	var scout:Dictionary=game.encounter.scout(slot)
	var token:int=game.encounter.token(slot)
	Terrain.walls(game.battlefield,[])
	scout.pos=Vector3.ZERO;actor.pos=Vector3(20,0,20)
	if not require(game.prepare_resumed_enemy_framework(),"ordinary native adapter accepts marked dormant body"):return
	for _i in 15:Roll.step(game)
	var code:int=game.encounter.scout_codes(Clock.now())[slot]
	if not require(scout.framework_dormancy==1 and scout.pos==Vector3.ZERO and int(scout.windup)==0 and (code&Catalog.BOTANICAL_MOULD_DORMANT)!=0,"unengaged dormant body holds and publishes rock state"):return
	actor.pos=Vector3(2,0,0)
	for _i in 120:
		Roll.step(game)
		if scout.framework_dormancy==2:break
	if not require(scout.framework_dormancy==2 and scout.pos==Vector3.ZERO and int(scout.windup)==0 and scout.framework_wake_until>Clock.now(),"ordinary sensed player begins actual wake without movement or attack"):return
	var waking:int=scout.framework_wake_until
	var saved:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and scout.framework_wake_until==waking and scout.framework_dormancy==2,"wake deadline restores without accelerating or duplicating wake"):return
	while Clock.now()<waking-20:
		Roll.step(game)
		if not require(scout.pos==Vector3.ZERO and int(scout.windup)==0,"waking forbids early movement and attack"):return
	if not require(Mould.lock(game,slot),"actual ordinary warning starts after wake"):return
	var plan:Dictionary=scout.attack.duplicate(true)
	var from:Vector3=plan.from
	var to:Vector3=plan.to
	var heading:Vector3=(to-from).normalized()
	var side:=Vector3(-heading.z,0,heading.x)
	var hint:Dictionary=Attacks.hints(plan,slot,1.0)[0]
	if not require(plan.mode=="mould_rush" and hint.role=="mould_rush" and is_equal_approx(from.distance_to(to),4.0) and is_equal_approx(float(hint.width),1.6) and is_equal_approx(float(hint.front_depth),.51),"wide warning reflects locked path and exact shallow leading band"):return
	# Verify invalid captured front cannot be admitted through restart.
	scout.attack.framework_release.motion.front_depth=1.9;game.enemy_framework.invalidate()
	if not require(not game.enemy_framework.prepare(),"malformed captured front refused"):return
	scout.attack=plan;game.enemy_framework.invalidate()
	if not require(game.enemy_framework.prepare(),"valid committed warning reconstructs"):return
	actor.pos=from+heading*2+side*2.2
	var hp:=Vitals.current_hp(actor)
	Roll.advance(game,int(scout.windup))
	if not require(scout.pos==from and Vitals.current_hp(actor)==hp and Motion.trail_geometry(Roll.motion(scout)).is_empty(),"launch has no instantaneous whole-lane damage or full trailing body"):return
	actor.pos=from+heading*1.6
	for _i in 25:Roll.step(game)
	if not require(Vitals.current_hp(actor)<hp and Roll.motion(scout).contacts.size()==1,"actual advancing edge resolves one ordinary hit"):return
	hp=Vitals.current_hp(actor)
	actor.pos=from+heading*.75
	for _i in 10:Roll.step(game)
	var point:=Vector2(actor.pos.x,actor.pos.z)
	if not require(is_equal_approx(Fields.scale(game,point),.6) and Vitals.current_hp(actor)==hp and not Motion.trail_geometry(Roll.motion(scout)).is_empty(),"live stretched body slows overlap without additional damage"):return
	var hints:=Fields.hints(game)
	var pose:Dictionary=Attacks.poses(hints)[slot]
	hints.reverse()
	var reverse:Dictionary=Attacks.poses(hints)[slot]
	if not require(pose.mould_head.is_equal_approx(scout.pos+heading*.51) and pose.mould_back.is_equal_approx(scout.pos-heading*.51) and pose.mould_tail.is_equal_approx(from) and is_equal_approx(pose.mould_width,1.6) and reverse.mould_head==pose.mould_head and reverse.mould_tail==pose.mould_tail,"presentation joins the exact actor edge and tail in either hint order"):return
	var at:Vector3=actor.pos
	game.move_player(1,Vector2.RIGHT,.05)
	var inside:float=at.distance_to(actor.pos)
	actor.pos=from+side*6.0;at=actor.pos
	game.move_player(1,Vector2.RIGHT,.05)
	if not require(is_equal_approx(inside/at.distance_to(actor.pos),.6),"actual walking consumes only temporary overlapping slow"):return
	var lateral:Vector3=from+heading*.75+side*1.1
	var obstruction:Vector3=from+heading*.75+side*.55
	if not require(is_equal_approx(Fields.scale(game,Vector2(lateral.x,lateral.z)),.6),"unobstructed lateral body overlap slows"):return
	Terrain.add_wall(game.battlefield,Rect2(Vector2(obstruction.x,obstruction.z)-Vector2(.22,.22),Vector2(.44,.44)))
	if not require(Fields.scale(game,Vector2(lateral.x,lateral.z))==1.0,"a real intervening wall prevents slowdown through the body boundary"):return
	Terrain.walls(game.battlefield,[])
	actor.pos=from+heading*.75
	var state:Dictionary=Roll.motion(scout).duplicate(true)
	saved=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate();scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and Roll.motion(scout)==state and game.encounter.token(slot)==token and is_equal_approx(Fields.scale(game,Vector2(actor.pos.x,actor.pos.z)),.6),"rebuild restores exact moving point, field and one contact receipt"):return
	if not require(Roll.brake(game,scout) and scout.pos.distance_to(to)<.01,"front settles into genuine regrouping"):return
	var before:Dictionary=Motion.trail_geometry(Roll.motion(scout))
	for _i in 45:Roll.step(game)
	var after:Dictionary=Motion.trail_geometry(Roll.motion(scout))
	if not require(not before.is_empty() and not after.is_empty() and Vector2(after.from).distance_to(after.to)<Vector2(before.from).distance_to(before.to) and scout.pos.is_equal_approx(to) and Fields.scale(game,Vector2(actor.pos.x,actor.pos.z))==1.0 and Vitals.current_hp(actor)==hp,"regrouping gathers the trailing body and releases previous overlap without damage"):return
	var regroup:Dictionary=Attacks.poses(Fields.hints(game))[slot]
	if not require(not regroup.has("mould_head") and regroup.mould_tail.is_equal_approx(Fields.v3(after.from)), "regrouping advances the visual tail without a damaging edge"):return
	var last:Vector3=scout.pos
	scout.pos+=side*2.0
	if not require(Fields.hints(game).filter(func(h):return h.role=="mould_trail").is_empty(),"external displacement immediately prevents phantom trailing region"):return
	Roll.step(game)
	if not require(Roll.motion(scout).trail_cancelled and scout.pos.distance_to(last)>1.0,"shared recovery cancels displaced trailing body without snapping back"):return
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	var kills:int=game.encounter_kill_records.filter(func(row):return row.kind==Mould.KIND).size()
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and kills==1 and Fields.scale(game,Vector2(actor.pos.x,actor.pos.z))==1.0 and game.encounter_kill_records.filter(func(row):return row.kind==Mould.KIND).size()==1,"source defeat removes field and grants one stable trophy receipt")
