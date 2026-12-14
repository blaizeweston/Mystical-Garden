extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/chorusreed_world_case.gd")
const Chorus=preload("res://tests/support/chorusreed_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
var game:Node
var role:String
var base:String
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Chorusreed ",role,": ",detail)
	else:print("PASS ",detail)
	return ok
func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE);file.store_var(value)
func marked(key:String)->bool:return FileAccess.file_exists(base+key)
func read(key:String)->Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()
func until(predicate:Callable)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if role=="host" and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="chorusreed_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/chorus-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Chorusreed ",role," real direct and bent relay, fresh warning and one hit per life")
	quit(1 if failed else 0)
func wire(at:Vector2)->Array:return [at.x,0.0,at.y]
func publish(key:String,scout:Dictionary,slot:int)->void:
	var cap:Dictionary=scout.attack.framework_release
	mark(key,{"slot":slot,"source":wire(cap.origin),"face":wire(cap.aim),"relay_source":wire(cap.relay.point),"relay_face":wire(cap.relay.point+cap.relay.facing*float(game.enemy_framework.sim.species.tables.row_relay[game.enemy_framework.sim.species.attack_row[World.KIND*4+cap.attack]].extension)),"radius":cap.sector.radius,"mode":cap.relay.mode})
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var pair:=World.generate(game,own)
	if not require(not pair.is_empty(),"ordinary generated Chorusreed and real fighter"):return
	var slot:int=pair.slot;var scout:Dictionary=game.encounter.scout(slot);var ally:Dictionary=game.encounter.scout(pair.ally)
	var origin:Vector3=pair.origin;var dir:Vector3=pair.direction
	guest.pos=origin-dir*5.25
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Chorus.BASIC),"actual host direct relay warning"):return
	guest.pos=origin+dir*5.25
	publish("straight",scout,slot)
	if not require(await until(func():return marked("straight-seen")),"guest sees exact two warned sectors"):return
	Roll.advance(game,int(scout.windup))
	var own_hp:=Vitals.current_hp(own);var guest_hp:=Vitals.current_hp(guest)
	if not require(own_hp<100 and guest_hp<100 and Chorus.pulses(game,0).size()==2,"both actual lives hit once, extended guest reached"):return
	mark("straight-hit",guest_hp)
	if not require(await until(func():return marked("straight-hit-seen")),"guest receives actual damage"):return
	own.pos=origin+dir*2.5;guest.pos=origin-dir*5.25
	if not require(Wicker.lock(game,slot,Chorus.CHAIN),"real first light chain warning"):return
	Roll.advance(game,int(scout.windup))
	if not require(scout.framework_chorus_remaining==2,"two shots remain after first burst"):return
	var side:=dir.cross(Vector3.UP)
	var incoming:=origin+dir+side
	var target:=origin+dir*2.0
	if game.battlefield.occupied(incoming,.45) or not game.battlefield.clear_line(origin,incoming) or not game.battlefield.clear_line(incoming,target):
		side=-side;incoming=origin+dir+side
	if not require(not game.battlefield.occupied(incoming,.45) and game.battlefield.clear_line(origin,incoming) and game.battlefield.clear_line(incoming,target),"clear actual bend geometry"):return
	ally.pos=incoming;own.pos=target;own[Cond.STATE]=own[Cond.STATE].clear_grace()
	if not require(Wicker.lock(game,slot,Chorus.CHAIN) and scout.attack.framework_release.relay.get("mode","")=="bend","actual second chain selects a real bent relay"):return
	guest.pos=origin+dir*.75+side*.75;guest[Cond.STATE]=guest[Cond.STATE].clear_grace()
	publish("bend",scout,slot)
	if not require(await until(func():return marked("bend-seen")),"guest sees both actual bent legs"):return
	own_hp=Vitals.current_hp(own);guest_hp=Vitals.current_hp(guest)
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)<own_hp and Vitals.current_hp(guest)<guest_hp and scout.framework_chorus_remaining==1,"both independently placed lives reached by the bent cast"):return
	mark("bend-hit",Vitals.current_hp(guest))
	if not require(await until(func():return marked("bend-hit-seen")),"guest sees actual bent result"):return
func exact(key:String)->bool:
	var expected:Dictionary=read(key)
	var hints:Array=game.guest_replication.details().get("attack_hints",[])
	var root_hint:Dictionary={};var relay_hint:Dictionary={}
	for h in hints:
		if h.role!="enemy_sweep":continue
		if h.get("actor",-1)==expected.slot:root_hint=h
		elif h.get("cue","")=="Relay":relay_hint=h
	if key=="bend" and root_hint.get("pulse",0)!=2:return false
	return not root_hint.is_empty() and not relay_hint.is_empty() and point_equal(root_hint.from,expected.source) and point_equal(root_hint.face,expected.face) and is_equal_approx(float(root_hint.radius),float(expected.radius)) and point_equal(relay_hint.from,expected.relay_source) and point_equal(relay_hint.face,expected.relay_face) and game.stage.scout_models[expected.slot].get("botanical",false)
func point_equal(a:Array,b:Array)->bool:
	return Vector3(a[0],0,a[2]).is_equal_approx(Vector3(b[0],0,b[2]))
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("straight") and game.guest_replication.has_details() and exact("straight")),"guest exact straight relay warnings"):
		print("RELAY TRACE ",read("straight") if marked("straight") else {}, " guest=",game.guest_replication.details().get("attack_hints",[]));return
	mark("straight-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("straight-hit") and Vitals.current_hp(game.players[peer])==float(read("straight-hit"))),"guest actual received straight HP"):return
	mark("straight-hit-seen")
	if not require(await until(func():return marked("bend") and exact("bend")),"guest exact bent relay warnings"):return
	mark("bend-seen")
	if not require(await until(func():return marked("bend-hit") and Vitals.current_hp(game.players[peer])==float(read("bend-hit"))),"guest actual received bent HP"):return
	mark("bend-hit-seen")
