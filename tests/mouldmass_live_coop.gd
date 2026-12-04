extends SceneTree
## Ordinary independent host and guest: one actual front contact, a late
## entrant with no receipt crossing only the slowing body, replicated cleanup.
const Case=preload("res://tests/support/expedition_case.gd")
const Mould=preload("res://tests/support/mouldmass_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Fields=preload("res://enemy_motion_fields.gd")
const Motion=preload("res://mob_sim/abilities/committed_motion.gd")
var game:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Mouldmass ",role,": ",detail)
	return ok
func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE)
	file.store_var(value)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="mouldmass_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/mould-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Mouldmass ",role," leading hit, unhit late entrant, derived slowdown and replicated regrouping")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true)
		p[Life.STATE]=p[Life.STATE].clear_inactive()
		p[Vitals.STATE]=p[Vitals.STATE].with_hp(100)
		p[Conditions.STATE]=p[Conditions.STATE].clear_grace()
	var own:Dictionary=game.players[1]
	var peer:int=game.players.keys().filter(func(id):return id!=1)[0]
	var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(20000)
	var slot:=Mould.generate(game,own,0)
	if not require(slot>=0,"ordinary natural Mouldmass"):return
	Terrain.walls(game.battlefield,[])
	var scout:Dictionary=game.encounter.scout(slot)
	scout.pos=Vector3.ZERO;own.pos=Vector3(2,0,0);guest.pos=Vector3(6,0,0)
	if not require(Mould.lock(game,slot),"actual fixed warning"):return
	var from:Vector3=scout.attack.from
	var to:Vector3=scout.attack.to
	var dir:Vector3=(to-from).normalized()
	var side:=Vector3(-dir.z,0,dir.x)
	mark("warning",{"slot":slot,"from":from,"to":to})
	if not require(await until(func():return marked("seen")),"guest exact leading warning"):return
	own.pos=from+dir*1.3;guest.pos=from+side*3
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==100 and Vitals.current_hp(guest)==100,"no launch damage"):return
	for _i in 35:Roll.step(game)
	if not require(Vitals.current_hp(own)<100 and Vitals.current_hp(guest)==100 and Roll.motion(scout).contacts.size()==1,"actual leading hit only host"):return
	guest.pos=from+dir*.7
	var hp:=Vitals.current_hp(own)
	for _i in 5:Roll.step(game)
	preload("res://combat_status.gd").sync(game,Clock.now())
	if not require(is_equal_approx(Fields.scale(game,Vector2(guest.pos.x,guest.pos.z)),.6) and Vitals.current_hp(guest)==100 and Roll.motion(scout).contacts.size()==1,"late guest with NO contact receipt enters slow-only region, remains undamaged"):return
	var start:Vector3=guest.pos
	game.move_player(peer,Vector2.RIGHT,.05)
	var distance:float=start.distance_to(guest.pos)
	start=guest.pos;guest.pos=from+side*6
	var outside:Vector3=guest.pos
	game.move_player(peer,Vector2.RIGHT,.05)
	if not require(is_equal_approx(distance/outside.distance_to(guest.pos),.6),"host-authoritative guest speed changes only inside body"):return
	guest.pos=start
	var trail:=Motion.trail_geometry(Roll.motion(scout))
	mark("trail",{"from":Roll.v3(trail.from),"to":Roll.v3(trail.to),"guest":guest.pos})
	if not require(await until(func():return marked("trail-seen")),"guest sees true trailing region and unchanged HP"):return
	if not require(Roll.brake(game,scout),"front reaches stationary recovery"):return
	for _i in 45:Roll.step(game)
	preload("res://combat_status.gd").sync(game,Clock.now())
	if not require(scout.pos.distance_to(to)<.01 and Fields.scale(game,Vector2(guest.pos.x,guest.pos.z))==1.0 and Vitals.current_hp(guest)==100 and Vitals.current_hp(own)==hp,"regrouping releases guest without causing a contact"):return
	for _i in int(Roll.motion(scout).brake_left)+1:Roll.step(game)
	mark("cleared")
	if not require(await until(func():return marked("clear-seen")),"guest sees no obsolete body or edge"):return
	mark("done")

func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func pos(value:Array)->Vector3:return Vector3(float(value[0]),float(value[1]),float(value[2]))
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary guest join"):return
	if not require(await until(func():return marked("warning") and game.guest_replication.has_details()),"host publishes warning"):return
	var expected:Dictionary=read("warning")
	var slot:int=expected.slot
	if not require(await until(func():return hints().any(func(h):return h.role=="mould_rush" and pos(h.from).is_equal_approx(expected.from) and pos(h.to).is_equal_approx(expected.to) and is_equal_approx(float(h.width),1.6) and is_equal_approx(float(h.front_depth),.51))),"exact rectangle and leading depth"):return
	if not require(await until(func():return game.stage.scout_models[slot].get("botanical",false)),"botanical body"):return
	mark("seen")
	if not require(await until(func():return marked("trail")),"host publishes actual trailing field"):return
	expected=read("trail")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return hints().any(func(h):return h.role=="mould_trail" and pos(h.from).is_equal_approx(expected.from) and pos(h.to).is_equal_approx(expected.to) and is_equal_approx(float(h.width),1.6)) and game.players.has(peer) and game.players[peer].pos.distance_to(expected.guest)<.03 and Vitals.current_hp(game.players[peer])==100),"actual region, recipient position and unchanged HP"):return
	mark("trail-seen")
	if not require(await until(func():return marked("cleared") and not hints().any(func(h):return h.role in ["mould_trail","mould_edge"])),"all presentation cleared"):return
	mark("clear-seen")
	require(await until(func():return marked("done")),"host completes fixture")
