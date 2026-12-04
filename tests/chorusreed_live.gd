extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/chorusreed_world_case.gd")
const Chorus=preload("res://tests/support/chorusreed_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Chorusreed: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="chorusreed_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/chorus-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()
	var pair:=World.generate(game,actor)
	if require(not pair.is_empty(),"normal generated marked Chorusreed and real fighter"):exercise(game,actor,pair)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Chorusreed optional real relay, charged pulse, independent light chain and stable trophy")
	quit(1 if failed else 0)
func exercise(game:Node,actor:Dictionary,pair:Dictionary)->void:
	var slot:int=pair.slot;var scout:Dictionary=game.encounter.scout(slot)
	var origin:Vector3=pair.origin;var direction:Vector3=pair.direction
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Chorus.BASIC),"ordinary scripted basic in range"):return
	var capture:Dictionary=scout.attack.framework_release.duplicate(true);var due:int=scout.windup
	if not require(capture.relay.slot==pair.ally and capture.relay.token==game.encounter.token(pair.ally),"captured actual fighter registration"):return
	actor.pos=origin+direction*5.25
	var hp:=Vitals.current_hp(actor);var start:int=game.combat_event_serial
	Roll.advance(game,due-20)
	if not require(Vitals.current_hp(actor)==hp and Chorus.pulses(game,start).is_empty(),"no damage outside the base until warning completes"):return
	Roll.advance(game,due)
	if not require(Vitals.current_hp(actor)<hp and Chorus.pulses(game,start).size()==2,"optional extended leg contacts the actual participant"):return
	actor.pos=origin+direction*4.65;actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	if not require(Wicker.lock(game,slot,Chorus.CHARGED),"ordinary longer range selects charged ability"):return
	capture=scout.attack.framework_release
	if not require(is_equal_approx(float(capture.sector.radius),5.1) and is_equal_approx(float(capture.sector.span),1.8),"charged actual shape"):return
	game.encounter.despawn(pair.ally)
	hp=Vitals.current_hp(actor);start=game.combat_event_serial
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)<hp and Chorus.pulses(game,start).size()==1,"no phantom relay after removal; actual independent charged attack"):return
	for remaining in [2,1,0]:
		actor.pos=origin+direction*(2.5 if remaining==1 else -2.5);actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
		if not require(Wicker.lock(game,slot,Chorus.CHAIN),"ordinary light beat %d with independent tell"%(3-remaining)):return
		hp=Vitals.current_hp(actor);start=game.combat_event_serial
		Roll.advance(game,int(scout.windup))
		if not require(scout.framework_chorus_remaining==remaining and Vitals.current_hp(actor)<hp and Chorus.pulses(game,start).size()==1,"exact one chain release and remaining count"):return
	var token:int=game.encounter.token(slot)
	Outgoing.hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(r):return r.kind==World.KIND).size()==1,"stable Chorusreed trophy once")
