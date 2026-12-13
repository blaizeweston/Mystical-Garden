extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Seam=preload("res://tests/support/seamroot_world_case.gd")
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
	if not ok:failed=true;printerr("FAIL Seamroot ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="seamroot_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/seam-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Seamroot ",role," actual ordinary held origin, guest-local emergence contact, follow-up sector and distinct recipients")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=Seam.generate(game,own)
	if not require(slot>=0,"normal generated marked Seamroot"):return
	Seam.lane(game,slot,own);guest.pos=Vector3(0,0,7)
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Seam.EMERGE),"actual host first emergence lock"):return
	var scout:Dictionary=game.encounter.scout(slot);var origin:Vector3=scout.pos;var exit:Vector3=scout.attack.to
	mark("warning",{"slot":slot,"from":origin,"to":exit})
	if not require(await until(func():return marked("warning-seen")),"guest sees exact route and exit circle"):return
	own.pos=origin.lerp(exit,.45);guest.pos=exit
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==100 and Vitals.current_hp(guest)<100 and scout.pos.distance_to(exit)<.05 and scout.framework_sequence==1,"guest at exact landing hit; host inside non-damage route not hit"):return
	mark("landed",Vitals.current_hp(guest))
	if not require(await until(func():return marked("landed-seen")),"guest sees actual accepted HP and source at exit"):return
	own.pos=exit+Vector3(1.4,0,0);guest.pos=exit-Vector3(4,0,0)
	Roll.advance(game,int(scout.ready)-20)
	if not require(Wicker.lock(game,slot,Seam.LASH),"successful landing gates separately warned real lash"):return
	var direction:=Roll.v3(scout.attack.framework_release.sector.facing)
	var lash_from:Vector3=scout.pos;own.pos=lash_from+direction*1.4;guest.pos=lash_from-direction*1.4
	var guest_hp:=Vitals.current_hp(guest)
	mark("lash",{"from":lash_from,"direction":direction})
	if not require(await until(func():return marked("lash-seen")),"guest sees actual narrow arc direction and footprint"):return
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)<100 and Vitals.current_hp(guest)==guest_hp and scout.framework_sequence==0,"actual separately aimed lash hits host, not rear guest"):return
	mark("done",guest_hp)
	if not require(await until(func():return marked("done-seen")),"guest retains exactly the earlier landing loss"):return

func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func pos(value:Array)->Vector3:return Vector3(value[0],value[1],value[2])
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("warning") and game.guest_replication.has_details()),"host publishes actual Seamroot"):return
	var expected:Dictionary=read("warning");var slot:int=expected.slot
	if not require(await until(func():return hints().any(func(h):return h.role=="burrow" and h.get("cue","")=="Marked emergence" and pos(h.from).is_equal_approx(expected.from) and pos(h.to).is_equal_approx(expected.to) and is_equal_approx(float(h.radius),1.0)) and game.stage.scout_models[slot].get("botanical",false)),"actual captured emergence and model"):return
	mark("warning-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("landed") and Vitals.current_hp(game.players[peer])==float(read("landed")) and Vector3(game.stage.scout_models[slot].get("last",Vector3.INF)).distance_to(game.Stage.WILD_OFFSET+expected.to)<.05),"same guest HP and exact actual landing"):return
	mark("landed-seen")
	if not require(await until(func():return marked("lash") and hints().any(func(h):return h.get("cue","")=="Braided root lash" and h.role=="enemy_sweep" and pos(h.from).is_equal_approx(read("lash").from) and is_equal_approx(float(h.radius),2.8) and is_equal_approx(float(h.span),2.35))),"exact separate follow-up sector"):return
	var rig:Node3D=game.stage.scout_models[slot].model.get_node("RootBundle")
	if not require(await until(func():return rig.pending and rig.lashing and rig.get_parent().basis.z.normalized().distance_to(read("lash").direction)<.01),"guest braid aligned with committed direction"):return
	mark("lash-seen")
	if not require(await until(func():return marked("done") and Vitals.current_hp(game.players[peer])==float(read("done"))),"no fictitious second damage in the rear"):return
	mark("done-seen")
