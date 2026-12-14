extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/gravegraft_world_case.gd")
const Practice=preload("res://tests/support/gravegraft_case.gd")
const Grave=preload("res://enemy_gravegraft.gd")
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
	if not ok:failed=true;printerr("FAIL Gravegraft ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="gravegraft_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/grave-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Gravegraft ",role," actual defeated body, tether, funded restore, fresh life, no repeated reward")
	quit(1 if failed else 0)
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered actual guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var setup:=World.generate(game,own)
	if not require(not setup.is_empty(),"normal generated marked Gravegraft and fighter"):return
	var source:int=setup.caster;var fallen:int=setup.fighter
	var caster:Dictionary=game.encounter.scout(source);var origin:Vector3=caster.pos
	var old:int=game.encounter.token(fallen);guest.pos=own.pos
	if not require(Practice.die(game,fallen,peer) and game.encounter.can_reanimate(fallen,old),"actual guest attributed original defeat now eligible"):return
	var corpse:Vector3=game.encounter.position(fallen);var receipts:=Practice.receipts(game)
	if not require(Practice.lock(game,source),"actual host commits real reanimation"):return
	var captured:Dictionary=caster.attack.framework_release.revival
	var hp:int=game.encounter.hp(source)
	var death:Dictionary=game.enemy_death_events.filter(func(e):return int(e.get("source_token",-1))==old)[0]
	mark("tether",{"source":source,"fallen":fallen,"from":origin,"to":corpse,"source_hp":hp,"death_id":death.id})
	if not require(await until(func():return marked("tether-seen")),"guest sees actual defeated target, unchanged caster HP, true tether/wilting model"):return
	Lob.advance_to(game,int(caster.windup))
	if not require(game.encounter.reanimated(fallen) and game.encounter.hp(source)==hp-int(captured.cost) and game.encounter.hp(fallen)==int(captured.restored) and game.encounter.token(fallen)!=old and Practice.receipts(game)==receipts,"actual one health debit and reduced-health fresh life, no extra receipt"):return
	mark("revived",{"source":source,"source_hp":game.encounter.hp(source),"fallen":fallen,"hp":game.encounter.hp(fallen),"point":corpse,"death_id":death.id})
	if not require(await until(func():return marked("revived-seen")),"guest sees authoritative caster health, reappeared actual ally and exact remaining HP"):return
	var stale:=Outgoing.hit_world(game,peer,fallen,corpse,{"damage":1000.0},Clock.now(),old)
	if not require(stale.is_empty() and game.encounter.hp(fallen)==int(captured.restored),"old defeated combat token cannot hit restored life"):return
	if not require(Practice.die(game,fallen,peer) and not game.encounter.can_reanimate(fallen) and Practice.receipts(game)==receipts,"guest attributed second actual hit does not duplicate XP/loot/defeat"):return
	mark("dead_again",fallen)
	require(await until(func():return marked("dead-seen")),"guest sees restored life removed again")
func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func guest_position(slot:int)->Vector3:
	var pack:PackedFloat32Array=game.guest_replication.scouts()
	var start:int=slot*game.EncounterConfig.PACK_STRIDE
	return Vector3(pack[start],0,pack[start+1]) if start+1<pack.size() else Vector3.INF
func body(slot:int,identity:String)->bool:
	var actor:Dictionary=game.stage.scout_models[slot]
	return actor.get("botanical",false) and is_instance_valid(actor.get("model")) and actor.model.get_meta("prototype_enemy_id","")==identity
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():
		if not marked("tether") or not game.guest_replication.has_details():return false
		var e:Dictionary=read("tether")
		if not body(e.source,"pallbearer"):return false
		var rig:Node3D=game.stage.scout_models[e.source].model.get_node("FungalBody")
		return rig.pending=="rite" and rig.socket.is_visible_in_tree() and game.enemy_health(e.fallen)==0 and game.enemy_health(e.source)==e.source_hp and hints().any(func(h):return h.role=="corpse_tether" and h.get("cue","")=="Reanimation tether" and Lob.world_point(h.from).is_equal_approx(e.from) and Lob.world_point(h.to).is_equal_approx(e.to))
	),"guest actual dead ally and tether endpoints"):return
	mark("tether-seen")
	if not require(await until(func():
		if not marked("revived"):return false
		var e:Dictionary=read("revived")
		var corpse_fx=preload("res://tests/support/world_presentation_case.gd").component(game,"deaths")
		if not body(e.source,"pallbearer"):return false
		var rig:Node3D=game.stage.scout_models[e.source].model.get_node("FungalBody")
		return rig.released>=0 and game.enemy_health(e.source)==e.source_hp and game.enemy_health(e.fallen)==e.hp and body(e.fallen,"rootbound") and guest_position(e.fallen).is_equal_approx(e.point) and not hints().any(func(h):return h.role=="corpse_tether") and not corpse_fx.corpses.has(e.death_id)
	),"guest actual fresh restored body, paid source HP, cleared warning and retired old visual"):return
	mark("revived-seen")
	if not require(await until(func():return marked("dead_again") and game.enemy_health(int(read("dead_again")))==0),"guest sees final defeated body"):return
	mark("dead-seen")
