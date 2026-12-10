extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/sporemidden_world_case.gd")
const Practice=preload("res://tests/support/sporemidden_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var game:Node
var role:String
var base:String
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Sporemidden ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="sporemidden_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/spore-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Sporemidden ",role," real hatch warning, distinct child and resolved lunge contact and loss")
	quit(1 if failed else 0)
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered actual guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=World.generate(game,own)
	if not require(slot>=0,"normally generated marked Sporemidden"):return
	guest.pos=own.pos
	var parent:Dictionary=game.encounter.scout(slot)
	if not require(Practice.lock(game,slot,Practice.HATCH),"real host hatch commitment"):return
	var site:Vector3=parent.attack.hatch[0]
	mark("hatch",{"slot":slot,"site":site})
	if not require(await until(func():return marked("hatch-seen")),"guest sees true committed hatch point"):return
	Lob.advance_to(game,int(parent.windup))
	var children:=Practice.children(game)
	if not require(children.size()==1 and parent.summons==1,"one actual accepted offspring"):return
	var child:=children[0];var body:Dictionary=game.encounter.scout(child)
	mark("child",{"slot":child,"site":site,"hp":game.encounter.hp(child)})
	if not require(await until(func():return marked("child-seen")),"guest sees distinct Stalkling body, exact position and health"):return
	guest.pos=Practice.target(game,site,2.0);own.pos=guest.pos
	if not require(Vector3(guest.pos).is_finite() and Practice.lock(game,child,Practice.LUNGE),"child starts independently authored attack"):return
	var mark_point:Vector3=body.attack.to
	guest.pos=mark_point;own.pos=Practice.target(game,mark_point,2.0)
	guest[Cond.STATE]=guest[Cond.STATE].clear_grace();own[Cond.STATE]=own[Cond.STATE].clear_grace()
	mark("lunge",{"slot":child,"point":mark_point})
	if not require(await until(func():return marked("lunge-seen")),"guest sees actual fixed landing warning"):return
	var before:=Vitals.current_hp(guest);var host_before:=Vitals.current_hp(own)
	Lob.advance_to(game,int(body.windup))
	if not require(game.encounter.position(child).is_equal_approx(mark_point) and Vitals.current_hp(guest)<before and Vitals.current_hp(own)==host_before,"actual lunge movement, guest damage, host evade"):return
	mark("hit",Vitals.current_hp(guest))
	if not require(await until(func():return marked("hit-seen")),"guest receives actual applied HP"):return
	var kills:int=game.encounter_kill_records.size()
	var config:Dictionary=game.Director.config()
	var original:=config.duplicate(true)
	config.trophy_chance=1.0;config.trophy_cap=1.0
	var xp:Array=guest.character.xp.duplicate();var familiarity:Array=guest.character.monsters.duplicate()
	var wallet:int=game.wallet_for(guest).earned_sparks()
	Outgoing.hit_world(game,peer,child,mark_point,{"damage":1000.0,"knockback":0.0},Clock.now())
	config.merge(original,true)
	if not require(not game.encounter.alive(child) and game.encounter_kill_records.size()==kills and game.flush_kill_rewards(),"child death settles without ordinary kill credit"):return
	for player:Dictionary in [own,guest]:
		var visible:Array=game.inventory_floor_snapshot(player)
		if not require(visible.size()==1 and visible[0].item=="monster_10" and str(visible[0].id).ends_with(":"+str(Session.peer_for(player))),"each traveler sees one privately owned sprout"):return
	if not require(guest.character.xp==xp and guest.character.monsters==familiarity and game.wallet_for(guest).earned_sparks()==wallet,"guest receives no duplicate progression"):return
	mark("dead",child)
	require(await until(func():return marked("dead-seen")),"guest receives actual defeated body state")
func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func guest_position(slot:int)->Vector3:
	var pack:PackedFloat32Array=game.guest_replication.scouts()
	var start:int=slot*game.EncounterConfig.PACK_STRIDE
	return Vector3(pack[start],0,pack[start+1]) if start+1<pack.size() else Vector3.INF
func body(slot:int,id:String)->bool:
	var actor:Dictionary=game.stage.scout_models[slot]
	return actor.get("botanical",false) and is_instance_valid(actor.get("model")) and actor.model.get_meta("prototype_enemy_id","")==id
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():
		if not marked("hatch") or not game.guest_replication.has_details():return false
		var expected:Dictionary=read("hatch")
		return body(expected.slot,"broodmother") and hints().any(func(h):return h.role=="hatch" and Lob.world_point(h.to).is_equal_approx(expected.site))
	),"guest sees parent and exact hatch mark"):return
	mark("hatch-seen")
	if not require(await until(func():
		if not marked("child"):return false
		var expected:Dictionary=read("child")
		return game.enemy_health(expected.slot)==expected.hp and guest_position(expected.slot).is_equal_approx(expected.site) and body(expected.slot,"stalkling")
	),"guest sees independent Stalkling at correct site and HP"):return
	mark("child-seen")
	if not require(await until(func():
		if not marked("lunge"):return false
		var expected:Dictionary=read("lunge")
		return hints().any(func(h):return h.role=="pounce" and int(h.get("actor",-2))==expected.slot and Lob.world_point(h.to).is_equal_approx(expected.point))
	),"guest sees independently warned lunge"):return
	mark("lunge-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("hit") and Vitals.current_hp(game.players[peer])==float(read("hit"))),"guest exact applied HP"):return
	mark("hit-seen")
	if not require(await until(func():return marked("dead") and game.enemy_health(int(read("dead")))==0),"actual child defeated"):return
	if not require(await until(func():
		var drops:Array=game.players[peer].get("ground_items",[])
		return drops.size()==1 and drops[0].item=="monster_10" and str(drops[0].id).ends_with(":"+str(peer))),"sprout reaches only its real guest owner"):return
	mark("dead-seen")
