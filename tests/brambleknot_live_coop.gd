extends SceneTree
## Independent ordinary host and guest. The two lives enter different
## segments of one committed pass, then the guest sees the real brake.
const Case=preload("res://tests/support/expedition_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
var game:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,message:String)->bool:
	if not ok:failed=true;printerr("FAIL ordinary Brambleknot ",role,": ",message)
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
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="brambleknot_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/bramble-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: ordinary Brambleknot ",role," fixed warning, distinct swept contacts, exact receipts and replicated braking")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"host ordinary session"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true)
		p[Life.STATE]=p[Life.STATE].clear_inactive()
		p[Vitals.STATE]=p[Vitals.STATE].with_hp(100)
		p[Conditions.STATE]=p[Conditions.STATE].clear_grace()
	var own:Dictionary=game.players[1]
	var guest_peer:int=game.players.keys().filter(func(peer):return peer!=1)[0]
	var guest:Dictionary=game.players[guest_peer]
	Clock.begin_stepped(20000)
	var slot:=Roll.generate(game,own)
	if not require(slot>=0,"actual normal encounter composition"):return
	Terrain.walls(game.battlefield,[])
	var scout:Dictionary=game.encounter.scout(slot)
	scout.pos=Vector3.ZERO;own.pos=Vector3(0,0,2);guest.pos=own.pos
	if not require(Roll.lock(game,slot),"actual committed ground warning"):return
	var from:Vector3=scout.attack.from
	var to:Vector3=scout.attack.to
	var direction:Vector3=(to-from).normalized()
	mark("warning",{"slot":slot,"from":from,"to":to})
	if not require(await until(func():return marked("seen")),"guest receives exact warning and model"):return
	own.pos=from+direction*.8;guest.pos=from+direction*2.5
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==100 and Vitals.current_hp(guest)==100 and scout.pos==from,"launch cannot apply entire lane damage"):return
	for _i in 5:Roll.step(game)
	if not require(Vitals.current_hp(own)<100 and Vitals.current_hp(guest)==100 and Roll.motion(scout).contacts.size()==1,"first intersecting player alone damaged"):return
	var first_hp:=Vitals.current_hp(own)
	for _i in 20:
		own.pos=scout.pos+direction*.2
		Roll.step(game)
	if not require(Vitals.current_hp(own)==first_hp and Vitals.current_hp(guest)<100 and Roll.motion(scout).contacts.size()==2,"later guest contact once, no repeated host damage"):return
	var guest_hp:=Vitals.current_hp(guest)
	mark("moving",{"point":scout.pos,"hp":guest_hp})
	if not require(await until(func():return marked("moving-seen")),"guest sees actual travel and health"):return
	guest.pos=to;own.pos=to
	if not require(Roll.brake(game,scout) and scout.pos.distance_to(to)<.01 and Vitals.current_hp(own)==first_hp and Vitals.current_hp(guest)==guest_hp,"both contacts remain consumed at endpoint"):return
	mark("brake",{"point":scout.pos,"hp":guest_hp})
	if not require(await until(func():return marked("brake-seen")),"guest sees exact endpoint and braking pose"):return
	mark("done")

func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary guest join"):return
	if not require(await until(func():return marked("warning") and game.guest_replication.has_details()),"host publishes warning"):return
	var expected:Dictionary=read("warning")
	var slot:int=expected.slot
	if not require(await until(func():return game.guest_replication.details().get("attack_hints",[]).any(func(h):return h.role=="charge" and h.get("cue","")=="Bramble roll" and Vector3(float(h.from[0]),0,float(h.from[2])).is_equal_approx(expected.from) and Vector3(float(h.to[0]),0,float(h.to[2])).is_equal_approx(expected.to) and is_equal_approx(float(h.radius),.83) and is_equal_approx(float(h.width),.83))),"exact capsule and cue"):return
	if not require(await until(func():return (game.guest_replication.campaign_word(19+slot)&game.Enemies.BOTANICAL_PRESENTATION)!=0 and game.stage.scout_models[slot].get("botanical",false)),"botanical model"):return
	mark("seen")
	for phase_key in ["moving","brake"]:
		if not require(await until(func():return marked(phase_key)),"host phase "+phase_key):return
		var state:Dictionary=read(phase_key)
		var peer:=game.multiplayer.get_unique_id()
		if not require(await until(func():return game.players.has(peer) and is_equal_approx(Vitals.current_hp(game.players[peer]),float(state.hp)) and Vector3(game.stage.scout_models[slot].get("last",Vector3.INF)).distance_to(game.Stage.WILD_OFFSET+state.point)<.03 and game.stage.scout_models[slot].get("botanical_recovery",false)==(phase_key=="brake")),"exact replicated position, HP and phase "+phase_key):return
		if not require(await until(func():
			var visual:Dictionary=game.stage.scout_models[slot]
			var art:Node3D=visual.model.get_node("BrambleknotPresentation")
			var radius:float=art.RADIUS*float(visual.model.scale.x)*float(game.stage.support_models[slot].scale.x)
			return art.loaded and art.mode==("brake" if phase_key=="brake" else "roll") and absf(art.roll_phase-expected.from.distance_to(state.point)/radius)<.08
		),"guest samples the imported body from the same accepted path and brake"):return
		mark(phase_key+"-seen")
	require(await until(func():return marked("done")),"host completes pass")
