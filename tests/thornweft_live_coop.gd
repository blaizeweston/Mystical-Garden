extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Thorn=preload("res://tests/support/thornweft_world_case.gd")
const Practice=preload("res://tests/support/thornweft_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Paths=preload("res://enemy_runner_paths.gd")
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
var game:Node
var role:String
var base:String
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Thornweft ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="thornweft_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/runner-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Thornweft ",role," exact warning, moving front, settled pulse and retraction")
	quit(1 if failed else 0)
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=Thorn.generate(game,own)
	if not require(slot>=0,"normal generated marked Thornweft"):return
	guest.pos=game.battlefield.entry
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Thorn.MOVE),"actual host first runner"):return
	var scout:Dictionary=game.encounter.scout(slot);var path:PackedVector2Array=scout.attack.framework_release.points
	own.pos=Paths.v3(path[3]);guest.pos=Paths.v3(path[10])
	mark("warn",{"slot":slot,"points":Paths.transport(path)})
	if not require(await until(func():return marked("warn-seen")),"guest sees full original trace"):return
	Roll.advance(game,int(scout.windup))
	var entry:=Practice.entry(game)
	if not require(not entry.is_empty() and Vitals.current_hp(own)==100 and Vitals.current_hp(guest)==100,"no instant whole-lane hit"):return
	Roll.advance(game,int(entry.activate)+230)
	if not require(Vitals.current_hp(own)<100 and Vitals.current_hp(guest)==100 and entry.runner_path.contacts==[Life.generation(own)],"only near host is reached first"):return
	mark("front",float(entry.runner_path.front))
	if not require(await until(func():return marked("front-seen")),"guest observes actual shorter active front and no damage"):return
	own.pos=Paths.v3(path[-1]);own[Cond.STATE]=own[Cond.STATE].clear_grace()
	var hp:=Vitals.current_hp(own)
	Roll.advance(game,int(entry.activate)+900)
	if not require(Vitals.current_hp(own)==hp and Vitals.current_hp(guest)<100 and entry.runner_path.contacts.size()==2,"far guest reached once; moving host cannot replay"):return
	mark("settled",Vitals.current_hp(guest))
	if not require(await until(func():return marked("settled-seen")),"guest sees full settled trace and actual HP"):return
	guest.pos=game.battlefield.entry
	own[Cond.STATE]=own[Cond.STATE].clear_grace()
	var guest_hp:=Vitals.current_hp(guest)
	Roll.advance(game,int(entry.activate)+1900)
	if not require(Vitals.current_hp(own)<hp and Vitals.current_hp(guest)==guest_hp,"settled global pulse hits current host only"):return
	Roll.advance(game,int(entry.activate)+3100)
	mark("retract",float(Paths.hint(entry,Clock.now()).runner_length))
	if not require(await until(func():return marked("retract-seen")),"guest sees shorter non-damaging retraction"):return
	Roll.advance(game,int(entry.until))
	mark("done",guest_hp)
	if not require(await until(func():return marked("done-seen")),"guest sees path cleared and no duplicate damage"):return
func hints()->Array:return game.guest_replication.details().get("attack_hints",[]).filter(func(h):return h.role=="runner_path")
func phase(expected:int)->Dictionary:
	for h in hints():
		if int(h.runner_phase)==expected:return h
	return {}
func drawn(hint:Dictionary)->Dictionary:
	if hint.is_empty():return {}
	return game.stage.get_node("CombatEffects").hints.get(hint.id,{})
func actual_body(slot:int)->bool:
	var model:Node3D=game.stage.scout_models[slot].get("model")
	if not is_instance_valid(model):return false
	var art:Node3D=model.get_node_or_null("ThornweftPresentation")
	return is_instance_valid(art) and art.loaded and art.phase=="warn"
func actual_front(hint:Dictionary)->bool:
	var record:=drawn(hint)
	if not record.has("thorn_runner"):return false
	var runner:Node3D=record.thorn_runner
	var path:=PackedVector2Array()
	for p in hint.runner_points:path.append(Vector2(p[0],p[2]))
	return runner.geometry.get_surface_count()==1 and runner.last_front.is_equal_approx(Runner.slice(path,0.,float(hint.runner_length))[-1])
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("warn") and game.guest_replication.has_details()),"host publishes actual Thornweft"):return
	var expected:Dictionary=read("warn");var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return not phase(0).is_empty() and phase(0).runner_points==expected.points and game.stage.scout_models[expected.slot].get("botanical",false) and actual_body(expected.slot)),"guest exact warning points and actual imported animated body"):return
	mark("warn-seen")
	if not require(await until(func():return marked("front") and not phase(1).is_empty() and is_equal_approx(float(phase(1).runner_length),float(read("front"))) and Vitals.current_hp(game.players[peer])==100 and actual_front(phase(1))),"guest actual shorter rendered path/front and no premature damage"):return
	mark("front-seen")
	if not require(await until(func():return marked("settled") and not phase(2).is_empty() and phase(2).runner_points==expected.points and Vitals.current_hp(game.players[peer])==float(read("settled")) and actual_front(phase(2))),"guest actual settled mesh and accepted HP"):return
	mark("settled-seen")
	if not require(await until(func():return marked("retract") and not phase(3).is_empty() and not phase(3).active and is_equal_approx(float(phase(3).runner_length),float(read("retract")))),"guest explicitly non-damaging retract"):return
	mark("retract-seen")
	if not require(await until(func():return marked("done") and hints().is_empty() and Vitals.current_hp(game.players[peer])==float(read("done"))),"path retires and no repeat damage"):return
	mark("done-seen")
