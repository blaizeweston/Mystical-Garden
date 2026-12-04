extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Husk=preload("res://tests/support/huskwhorl_world_case.gd")
const Practice=preload("res://tests/support/huskwhorl_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Huskwhorl: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="huskwhorl_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/husk-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()
	var slot:=Husk.generate(game,actor)
	if require(slot>=0,"ordinary generated roster contains marked Huskwhorl"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary certified Huskwhorl, grounded ring, safe center and stable trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Husk.DROP) and scout.framework_sequence==0,"actual ordinary first drop"):return
	var origin:Vector3=scout.pos;var mark:Vector3=scout.attack.to;var due:int=scout.windup
	var hp:=Vitals.current_hp(actor);actor.pos=origin.lerp(mark,.4)
	Roll.advance(game,due-20)
	if not require(Vitals.current_hp(actor)==hp and scout.pos==origin,"no motion or damage during drop tell"):return
	Roll.advance(game,due)
	if not require(Vitals.current_hp(actor)==hp and scout.pos.distance_to(mark)<.05 and scout.framework_sequence==1,"clean evade still lands and gates the ring"):return
	actor.pos=Husk.retreat(game,mark)
	if not require(Vector3(actor.pos).is_finite(),"connected retreat beyond ordinary ring initiation radius"):return
	Roll.advance(game,int(scout.ready)-20)
	if not require(scout.pos.distance_to(mark)<.05 and int(scout.windup)==0,"stationary recovery does not chase the retreating player"):return
	if not require(Wicker.lock(game,slot,Husk.RING),"mandatory ring after recovery despite player outside normal range"):return
	actor.pos=mark
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)==hp and scout.pos.distance_to(mark)<.05 and scout.framework_sequence==0,"safe center avoids the actual ring; sequence closes"):return
	var threshold:int=scout.ready
	actor.pos=Practice.drop_point(game,mark)
	if not require(Vector3(actor.pos).is_finite(),"second certified point on the real floor"):return
	Roll.advance(game,threshold-20)
	if not require(scout.pos.distance_to(mark)<.05,"body stays grounded until ring recovery ends"):return
	if not require(Wicker.lock(game,slot,Husk.DROP),"second ordinary drop"):return
	mark=scout.attack.to;origin=scout.pos;actor.pos=mark
	scout.rooted_until=int(scout.windup)+200
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)==hp and scout.pos==origin and scout.framework_sequence==0,"root blocks drop, impact, and ring"):return
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(row):return row.kind==Husk.KIND).size()==1,"stable Huskwhorl trophy once")
