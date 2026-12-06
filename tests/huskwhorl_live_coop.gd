extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Husk=preload("res://tests/support/huskwhorl_world_case.gd")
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
	if not ok:failed=true;printerr("FAIL Huskwhorl ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="huskwhorl_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/husk-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Huskwhorl ",role," actual ordinary drop, held body and separately warned shell ring")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=Husk.generate(game,own)
	if not require(slot>=0,"ordinary generated marked Huskwhorl"):return
	guest.pos=game.battlefield.entry
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Husk.DROP),"actual host drop commitment"):return
	var scout:Dictionary=game.encounter.scout(slot);var origin:Vector3=scout.pos;var landing:Vector3=scout.attack.to
	mark("warning",{"slot":slot,"from":origin,"to":landing})
	if not require(await until(func():return marked("warning-seen")),"guest sees the precise landing warning"):return
	own.pos=origin.lerp(landing,.4);guest.pos=landing
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==100 and Vitals.current_hp(guest)<100 and scout.pos.distance_to(landing)<.05 and scout.framework_sequence==1,"guest at mark hit; safe approach route and grounded phase"):return
	mark("landed",Vitals.current_hp(guest))
	if not require(await until(func():return marked("landed-seen")),"guest receives actual landing loss and grounded appearance"):return
	own.pos=Husk.retreat(game,landing);guest.pos=own.pos
	if not require(Vector3(own.pos).is_finite(),"connected retreat outside ring"):return
	Roll.advance(game,int(scout.ready)-20)
	if not require(scout.pos.distance_to(landing)<.05 and Wicker.lock(game,slot,Husk.RING),"ring locks despite both participants retreating"):return
	var spots:Array=scout.attack.patches;own.pos=landing;guest.pos=Vector3(spots[0]).lerp(spots[1],.5)
	guest[Cond.STATE]=guest[Cond.STATE].clear_grace()
	var hp:=Vitals.current_hp(guest);var seq:int=guest.get("damage_seq",0)
	mark("ring",{"origin":landing,"point":spots[0]})
	if not require(await until(func():return marked("ring-seen")),"guest sees exact shell ring warning"):return
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==100 and Vitals.current_hp(guest)<hp and int(guest.get("damage_seq",0))==seq+1 and scout.framework_sequence==0,"center safe, overlapping lobes deal one guest hit"):return
	mark("done",Vitals.current_hp(guest))
	if not require(await until(func():return marked("done-seen")),"same exact resolved HP on guest"):return

func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func pos(value:Array)->Vector3:return Vector3(value[0],value[1],value[2])
func art_mode(slot:int,expected:String)->bool:
	var model:Node3D=game.stage.scout_models[slot].get("model")
	if not is_instance_valid(model):return false
	var art:Node3D=model.get_node_or_null("HuskwhorlPresentation")
	return is_instance_valid(art) and art.mode==expected
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("warning") and game.guest_replication.has_details()),"host publishes real Huskwhorl"):return
	var expected:Dictionary=read("warning");var slot:int=expected.slot
	if not require(await until(func():return hints().any(func(h):return h.get("cue","")=="Seed drop" and h.role=="pounce" and pos(h.to).is_equal_approx(expected.to) and is_equal_approx(float(h.radius),1.15)) and game.stage.scout_models[slot].get("botanical",false)),"actual captured drop and model"):return
	if not require(await until(func():return art_mode(slot,"drop_tell")),"guest sees loaded model gather on captured tell"):return
	mark("warning-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("landed") and Vitals.current_hp(game.players[peer])==float(read("landed")) and Vector3(game.stage.scout_models[slot].get("last",Vector3.INF)).distance_to(game.Stage.WILD_OFFSET+expected.to)<.05 and game.stage.scout_models[slot].get("husk_grounded",false)),"actual loss, landing and grounded visual on guest"):return
	if not require(await until(func():return art_mode(slot,"drop_land") or art_mode(slot,"ground_pause")),"guest sees accepted landed seed pose"):return
	mark("landed-seen")
	if not require(await until(func():return marked("ring") and hints().any(func(h):return h.role=="shell_ring" and pos(h.from).is_equal_approx(read("ring").origin) and is_equal_approx(float(h.radius),2.35) and is_equal_approx(float(h.width),.75))),"exact ring on guest"):return
	if not require(await until(func():return art_mode(slot,"ring_tell")),"guest sees separate low ring anticipation"):return
	mark("ring-seen")
	if not require(await until(func():return marked("done") and Vitals.current_hp(game.players[peer])==float(read("done"))),"no repeated guest loss from overlapping lobes"):return
	if not require(await until(func():return art_mode(slot,"ring_recovery")),"guest receives accepted ring spin recovery pose"):return
	mark("done-seen")
