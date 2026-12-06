extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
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
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Wickerthorn ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="wickerthorn_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/wicker-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Wickerthorn ",role," real perch, one-shot landing, exact replicated poses and guest contact")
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
	var slot:=Wicker.generate(game,own,0)
	if not require(slot>=0,"ordinary generated valid tree"):return
	guest.pos=game.battlefield.entry
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(Wicker.lock(game,slot,Wicker.OPENING),"shared brain locks a real spring"):return
	var origin:Vector3=scout.pos
	var landing:Vector3=scout.attack.to
	mark("warning",{"slot":slot,"tree":scout.framework_perch.tree,"from":origin,"to":landing})
	if not require(await until(func():return marked("seen")),"guest sees warning, tree and wrapped model"):return
	own.pos=Wicker.evade(game,origin,landing)
	if not require(Vector3(own.pos).is_finite(),"actual sidestep"):return
	guest.pos=landing
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==100 and Vitals.current_hp(guest)<100 and scout.pos.distance_to(landing)<.01 and not scout.framework_perched,"evading host misses, later guest at landing is hit once, body detaches"):return
	mark("landed",{"point":scout.pos,"hp":Vitals.current_hp(guest)})
	if not require(await until(func():return marked("landed-seen")),"guest sees actual landing and own applied damage"):return
	own.pos=game.battlefield.entry
	guest.pos=Wicker.near(game,scout.pos,1.05)
	if not require(Vector3(guest.pos).is_finite() and Wicker.lock(game,slot,Wicker.STAB),"only the grounded follow-up now locks"):return
	mark("stab")
	if not require(await until(func():return marked("stab-seen")),"guest sees distinct narrow stab warning"):return
	mark("done")

func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func pos(value:Array)->Vector3:return Vector3(float(value[0]),float(value[1]),float(value[2]))
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("warning") and game.guest_replication.has_details()),"host publishes spring warning"):return
	var expected:Dictionary=read("warning")
	var slot:int=expected.slot
	if not require(await until(func():return hints().any(func(h):return h.role=="pounce" and h.get("cue","")=="Perch spring" and pos(h.from).is_equal_approx(expected.from) and pos(h.to).is_equal_approx(expected.to) and is_equal_approx(float(h.radius),.95)) and hints().any(func(h):return h.role=="perch_pose" and h.actor==slot and h.perch_tree==expected.tree and h.perch_active)),"exact landing, tree identity and actual perch state"):return
	if not require(await until(func():return game.stage.scout_models[slot].get("botanical",false) and game.stage.scout_models[slot].model.has_meta("wicker_bark_asset") and game.stage.scout_models[slot].model.get_node("WickerthornPresentation").presentation_mode=="peel"),"guest renders the actual tree bark and imported peel"):return
	mark("seen")
	if not require(await until(func():return marked("landed")),"host publishes release"):return
	var state:Dictionary=read("landed")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return game.players.has(peer) and is_equal_approx(Vitals.current_hp(game.players[peer]),float(state.hp)) and Vector3(game.stage.scout_models[slot].get("last",Vector3.INF)).distance_to(game.Stage.WILD_OFFSET+state.point)<.03 and hints().any(func(h):return h.role=="perch_pose" and h.actor==slot and not h.perch_active) and game.stage.scout_models[slot].model.get_node("WickerthornPresentation").presentation_mode=="land" and game.stage.scout_models[slot].model.get_node("WickerthornPresentation").reveal==1.),"actual host landing, guest HP and detached imported landing pose"):return
	mark("landed-seen")
	if not require(await until(func():return marked("stab") and hints().any(func(h):return h.role=="enemy_sweep" and h.get("cue","")=="Needle stab" and is_equal_approx(float(h.radius),1.65) and is_equal_approx(float(h.span),.72))),"distinct exact ground sector"):return
	mark("stab-seen")
	require(await until(func():return marked("done")),"host completes fixture")
