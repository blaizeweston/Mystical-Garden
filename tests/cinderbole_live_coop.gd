extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Cinder=preload("res://tests/support/cinderbole_world_case.gd")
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
	if not ok:failed=true;printerr("FAIL Cinderbole ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="cinderbole_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/cinder-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Cinderbole ",role," ordinary state, both queued thresholds and recipient-authoritative damage")
	quit(1 if failed else 0)
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=Cinder.generate(game,own)
	if not require(slot>=0,"ordinary generated marked Cinderbole"):return
	guest.pos=game.battlefield.entry
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Cinder.BASIC),"actual host first sweep"):return
	var body:Dictionary=game.encounter.scout(slot);var origin:Vector3=body.pos
	var near:=Wicker.near(game,origin,1.8);var far:=Wicker.near(game,origin,3.5)
	if not require(near.is_finite() and far.is_finite(),"actual reachable inside/outside spots"):return
	var due:int=body.windup
	if not require(Cinder.cross_both(game,1,slot) and body.framework_pressure.spent==0 and body.windup==due,"real damage crosses both thresholds during existing windup"):return
	own.pos=far;guest.pos=far
	mark("cracks",{"slot":slot,"origin":origin})
	if not require(await until(func():return marked("cracks-seen")),"guest sees persistent two-crack state during first warning"):return
	Roll.advance(game,due)
	if not require(Wicker.lock(game,slot,Cinder.BLAST) and body.framework_pressure.spent==1,"first queued blast"):return
	guest.pos=near
	mark("blast1")
	if not require(await until(func():return marked("blast1-seen")),"guest sees the actual first radial warning"):return
	var guest_hp:=Vitals.current_hp(guest);var own_hp:=Vitals.current_hp(own)
	Roll.advance(game,int(body.windup))
	if not require(Vitals.current_hp(guest)<guest_hp and Vitals.current_hp(own)==own_hp,"first blast damages only inside guest"):return
	mark("hp1",Vitals.current_hp(guest))
	if not require(await until(func():return marked("hp1-seen")),"guest sees actual accepted health"):return
	guest.pos=far;own.pos=near
	if not require(Wicker.lock(game,slot,Cinder.BLAST) and body.framework_pressure.spent==2,"second distinct threshold warning"):return
	mark("blast2")
	if not require(await until(func():return marked("blast2-seen")),"guest sees second independent warning"):return
	guest_hp=Vitals.current_hp(guest)
	Roll.advance(game,int(body.windup))
	if not require(Vitals.current_hp(guest)==guest_hp and Vitals.current_hp(own)<own_hp,"second blast damages only inside host"):return
	mark("done",guest_hp)
	if not require(await until(func():return marked("done-seen")),"guest retains first loss without fabricated second hit"):return
func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func pos(value:Array)->Vector3:return Vector3(value[0],value[1],value[2])
func warned(expected:Dictionary)->bool:
	return hints().any(func(h):return h.get("cue","")=="Bark rupture" and h.role=="stomp" and pos(h.from).is_equal_approx(expected.origin) and is_equal_approx(float(h.radius),3.2))
func art_mode(slot:int,expected:String)->bool:
	var model:Node3D=game.stage.scout_models[slot].get("model")
	if not is_instance_valid(model):return false
	var art:Node3D=model.get_node_or_null("CinderbolePresentation")
	return is_instance_valid(art) and art.mode==expected and art.crack_stage==2 and art.material.get_shader_parameter("crack_stage")==2.
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("cracks") and game.guest_replication.has_details()),"host publishes actual Cinderbole"):return
	var expected:Dictionary=read("cracks")
	if not require(await until(func():return int(game.stage.scout_models[expected.slot].get("cinder_cracks",0))==2 and hints().any(func(h):return h.get("cue","")=="Burning bough")),"guest receives persistent cracks during existing sweep"):return
	if not require(await until(func():return art_mode(expected.slot,"sweep_tell")),"guest's imported body applies both fissures during live sweep"):return
	mark("cracks-seen")
	if not require(await until(func():return marked("blast1") and warned(expected)),"exact first radial warning"):return
	if not require(await until(func():return art_mode(expected.slot,"rupture_tell")),"guest's rig selects the separate radial brace"):return
	mark("blast1-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("hp1") and Vitals.current_hp(game.players[peer])==float(read("hp1"))),"first health sync"):return
	if not require(await until(func():return art_mode(expected.slot,"rupture_recovery")),"guest's accepted blast recovery retains both fissures"):return
	mark("hp1-seen")
	if not require(await until(func():return marked("blast2") and warned(expected)),"exact second radial warning"):return
	mark("blast2-seen")
	if not require(await until(func():return marked("done") and Vitals.current_hp(game.players[peer])==float(read("done"))),"no duplicate guest damage"):return
	mark("done-seen")
