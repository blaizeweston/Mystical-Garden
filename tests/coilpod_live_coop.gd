extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Coil=preload("res://tests/support/coilpod_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Phase=preload("res://mob_sim/abilities/phase_shell.gd")
var game:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Coilpod ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="coilpod_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/coil-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Coilpod ",role," ordinary conditional armor and two exact authoritative separately targeted warnings")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0]
	var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=Coil.generate(game,own)
	if not require(slot>=0,"normal generated marked Coilpod"):return
	Coil.lane(game,slot,own);guest.pos=Vector3(0,0,-3)
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(game.prepare_resumed_enemy_framework() and Coil.attack(game,1,slot,8)==6,"confirmed closed-host six HP damage"):return
	mark("closed",{"slot":slot,"hp":game.encounter.hp(slot)})
	if not require(await until(func():return marked("closed-seen")),"guest sees actual closed visual and HP"):return
	if not require(Wicker.lock(game,slot,Coil.LEFT) and Coil.attack(game,peer,slot,8)==8,"actual guest-attributed attack has full open HP outcome"):return
	var direction:=Coil.direction(scout);var origin:Vector3=scout.pos
	mark("left",{"hp":game.encounter.hp(slot),"direction":direction})
	if not require(await until(func():return marked("left-seen")),"guest sees actual first warning and open HP"):return
	own.pos=origin-direction*3;guest.pos=origin-direction*1.4
	var hp:=Vitals.current_hp(guest)
	Roll.advance(game,int(scout.windup));Roll.advance(game,int(scout.ready)-20)
	if not require(Vitals.current_hp(guest)==hp and scout.framework_sequence==1 and Wicker.lock(game,slot,Coil.RIGHT) and Coil.direction(scout).dot(direction)<-.8,"evaded first beat enables fresh separately warned guest-facing right lash"):return
	mark("right",Coil.direction(scout))
	if not require(await until(func():return marked("right-seen")),"guest sees independent right warning"):return
	guest.pos=origin+Coil.direction(scout)*1.4;guest[Cond.STATE]=guest[Cond.STATE].clear_grace()
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(guest)<hp and Vitals.current_hp(own)==100 and scout.framework_sequence==0 and not Phase.host_closed(scout,Clock.now()),"right hits guest only and actual exposed recovery persists"):return
	mark("hit",Vitals.current_hp(guest))
	if not require(await until(func():return marked("hit-seen")),"guest observes exact HP result"):return
	own.pos=origin+Vector3(0,0,5);guest.pos=origin-Vector3(0,0,5)
	Roll.advance(game,int(scout.ready))
	if not require(Phase.host_closed(scout,Clock.now()),"real reclosure after recovery"):return
	mark("reclosed")
	if not require(await until(func():return marked("reclosed-seen")),"guest sees closed state again"):return
	mark("done")

func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func visible_plate(slot:int,open:bool)->bool:
	var body:Dictionary=game.stage.scout_models[slot]
	if not body.get("botanical",false) or not is_instance_valid(body.get("model")):return false
	var rig:Node3D=body.model.get_node("IvoryRift")
	var spread:=0.
	for i in rig.body.get_blend_shape_count():spread+=rig.body.get_blend_shape_value(i)
	return spread>.625 if open else is_zero_approx(spread)
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("closed") and game.guest_replication.has_details()),"host publishes real Coilpod"):return
	var slot:int=read("closed").slot
	if not require(await until(func():return game.enemy_health(slot)==int(read("closed").hp) and visible_plate(slot,false)),"closed shell and exact mitigated HP"):return
	mark("closed-seen")
	if not require(await until(func():return marked("left") and game.enemy_health(slot)==int(read("left").hp) and visible_plate(slot,true) and not game.stage.scout_models[slot].model.get_node("IvoryRift").middle and hints().any(func(h):return h.get("pose","")=="coil_lash_left" and h.get("cue","")=="Left tendril lash")),"left open warning and authoritative full damage"):return
	mark("left-seen")
	if not require(await until(func():return marked("right") and hints().any(func(h):return h.get("pose","")=="coil_lash_right" and h.get("cue","")=="Right tendril lash") and visible_plate(slot,true) and game.stage.scout_models[slot].model.get_node("IvoryRift").middle),"fresh right warning, open plates"):return
	mark("right-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("hit") and Vitals.current_hp(game.players[peer])==float(read("hit")) and visible_plate(slot,true)),"actual guest health and exposed recovery"):return
	mark("hit-seen")
	if not require(await until(func():return marked("reclosed") and visible_plate(slot,false)),"replicated reclosure"):return
	mark("reclosed-seen");require(await until(func():return marked("done")),"host finishes fixture")
