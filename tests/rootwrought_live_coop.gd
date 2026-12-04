extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Root=preload("res://tests/support/rootwrought_world_case.gd")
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
	if not ok:failed=true;printerr("FAIL Rootwrought ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="rootwrought_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/rootwrought-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Rootwrought ",role," exact shared warnings and one heavy/weak contact per life")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Conditions.STATE]=p[Conditions.STATE].clear_all()
	var host:Dictionary=game.players[1]
	var peer:int=game.players.keys().filter(func(id):return id!=1)[0]
	var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(24000)
	var slot:=Root.generate(game,host)
	if not require(slot>=0,"normal generated Rootwrought"):return
	Root.lane(game,slot,host);guest.pos=Vector3(8,0,0)
	if not require(game.prepare_resumed_enemy_framework() and Root.lock_slam(game,slot,host),"actual host sweep and separately chosen slam"):return
	var scout:Dictionary=game.encounter.scout(slot)
	var at:Vector3=scout.attack.to;var due:int=scout.windup
	host.pos=at;guest.pos=at+Vector3(3,0,0)
	var a:=Vitals.current_hp(host);var b:=Vitals.current_hp(guest)
	host[Conditions.STATE]=host[Conditions.STATE].clear_grace();guest[Conditions.STATE]=guest[Conditions.STATE].clear_grace()
	mark("warning",at)
	if not require(await until(func():return marked("warning-seen")),"guest sees both locked boundaries"):return
	Roll.advance(game,due)
	if not require(Vitals.current_hp(host)<a and Vitals.current_hp(guest)==b and Root.hazard(game).wave.contacts==[Life.generation(host)],"heavy center only commits host life, guest not yet hit"):return
	var heavy:=a-Vitals.current_hp(host);a=Vitals.current_hp(host)
	host.pos=at+Vector3(-3,0,0);host[Conditions.STATE]=host[Conditions.STATE].clear_grace()
	Roll.advance(game,due+220)
	mark("front",{"radius":Root.hazard(game).wave.front,"host_hp":a,"guest_hp":b})
	if not require(await until(func():return marked("front-seen")),"guest sees the as-yet uncontacted front"):return
	Roll.advance(game,due+520)
	if not require(Vitals.current_hp(host)==a and Vitals.current_hp(guest)<b and b-Vitals.current_hp(guest)<heavy and Root.hazard(game).wave.contacts.size()==2,"weaker actual guest contact, no second host HP loss"):return
	mark("weak",{"hp":Vitals.current_hp(guest)})
	if not require(await until(func():return marked("weak-seen")),"guest observes actual weak health loss"):return
	Roll.advance(game,due+720);mark("expired")
	if not require(await until(func():return marked("expired-seen")),"guest removes expired front"):return
	mark("done")

func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func at(value:Array)->Vector3:return Vector3(value[0],value[1],value[2])
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("warning") and game.guest_replication.has_details()),"host publishes warning"):return
	var center:Vector3=read("warning")
	if not require(await until(func():return hints().any(func(h):return h.role=="slam" and at(h.to).is_equal_approx(center) and is_equal_approx(float(h.radius),1.65)) and hints().any(func(h):return h.role=="rootwrought_wave_preview" and at(h.to).is_equal_approx(center) and is_equal_approx(float(h.radius),4.10))),"exact heavy and outer boundaries"):return
	mark("warning-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("front") and hints().any(func(h):return h.role=="rootwrought_wave" and is_equal_approx(float(h.radius),float(read("front").radius))) and game.players.has(peer) and Vitals.current_hp(game.players[peer])==float(read("front").guest_hp)),"moving front and unchanged guest HP"):return
	mark("front-seen")
	if not require(await until(func():return marked("weak") and Vitals.current_hp(game.players[peer])==float(read("weak").hp)),"exact host-resolved weak HP"):return
	mark("weak-seen")
	if not require(await until(func():return marked("expired") and not hints().any(func(h):return h.role=="rootwrought_wave")),"expired wave no longer presented"):return
	mark("expired-seen");require(await until(func():return marked("done")),"host finishes fixture")
