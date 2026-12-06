extends SceneTree
## Ordinary spawn, locked warning, swept damage, recovery and reconstruction.
const Case=preload("res://tests/support/expedition_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Attacks=preload("res://enemy_attack.gd")
var failed:=false

func _initialize()->void:call_deferred("run")

func require(ok:bool,message:String)->bool:
	if not ok:failed=true;printerr("FAIL ordinary Brambleknot: ",message)
	return ok

func run()->void:
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="brambleknot_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/bramble-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(20000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true)
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	var slot:=Roll.generate(game,actor)
	if require(slot>=0,"actual generated terrain selects stable kind"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Brambleknot locked roll, actual contact and brake, receipt reconstruction, terrain interruption and stable reward")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(scout.get(Framework.MARKER,"")==Framework.KIT and Roll.lock(game,slot),"normal scripted warning"):return
	var plan:Dictionary=scout.attack.duplicate(true)
	var from:Vector3=plan.from
	var to:Vector3=plan.to
	var direction:Vector3=(to-from).normalized()
	var side:=Vector3(-direction.z,0,direction.x)
	var hp:float=Vitals.current_hp(actor)
	var token:int=game.encounter.token(slot)
	var hints:=Attacks.hints(plan,slot,1.0)
	if not require(plan.mode=="bramble_roll" and plan.role=="charge" and plan.cue=="Bramble roll" and is_equal_approx(from.distance_to(to),3.6) and hints.size()==1 and is_equal_approx(float(hints[0].width),.83) and is_equal_approx(float(hints[0].radius),.83),"exact warning capsule includes contact radius"):return
	var warned:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(warned);game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and scout.attack==plan,"captured warning reconstructs exact heading and target identity"):return
	actor.pos=from+direction*.5+side*1.3
	Roll.advance(game,int(scout.windup))
	if not require(not Roll.motion(scout).is_empty() and scout.pos.is_equal_approx(from) and Vitals.current_hp(actor)==hp,"launch neither snaps to endpoint nor damages the sidestepping actor"):return
	for _i in 5:Roll.step(game)
	if not require(scout.pos.distance_to(from+direction*.5)<.01 and Vitals.current_hp(actor)==hp,"actual movement follows locked heading and misses outside lane"):return
	if not require(Roll.drawn_pose(game,slot,Roll.motion(scout)),"imported whole body samples actual rolled metres at effective radius"):return
	actor.pos=from+direction*1.25
	Roll.step(game)
	if not require(Vitals.current_hp(actor)<hp and Roll.motion(scout).contacts.size()==1,"one accepted actual swept contact"):return
	hp=Vitals.current_hp(actor)
	var saved:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	var expected:Dictionary=Roll.motion(scout).duplicate(true)
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and Roll.motion(scout)==expected and game.encounter.token(slot)==token,"reconstruction restores exact path and contact receipt"):return
	for _i in 6:
		actor.pos=scout.pos+direction*.3
		Roll.step(game)
	if not require(Vitals.current_hp(actor)==hp and Roll.motion(scout).contacts.size()==1,"following previously contacted life cannot replay damage"):return
	if not verify_rebound_life(game,scout,direction):return
	actor.pos=to+side*1.5
	if not require(Roll.brake(game,scout) and scout.pos.distance_to(to)<.01 and scout.framework_recovery>Clock.now(),"overshoots to actual committed endpoint then brakes"):return
	var end:Vector3=scout.pos
	var braking:Dictionary=Roll.motion(scout).duplicate(true)
	for _i in 12:Roll.step(game)
	if not require(scout.pos.is_equal_approx(end) and Roll.motion(scout).brake_left==braking.brake_left-12 and Vitals.current_hp(actor)==hp,"brake is a genuine stationary punish window"):return
	if not require(Roll.drawn_pose(game,slot,Roll.motion(scout)) and game.stage.scout_models[slot].model.get_node("BrambleknotPresentation").weights.y>.8,"actual stationary brake splays the same authored hooks"):return
	# Verify a malformed receipt is not admitted through the rebuild path.
	var valid:Dictionary=Roll.motion(scout).duplicate(true)
	scout.framework_motion.contacts.append(valid.contacts[0]);game.enemy_framework.invalidate()
	if not require(not game.enemy_framework.prepare(),"duplicate persisted contact identities are refused"):return
	scout.framework_motion=valid;game.enemy_framework.invalidate()
	if not require(game.enemy_framework.prepare(),"valid recovery reconstructs after rejection"):return
	# Start a second actual attack on a controlled terrain fixture, and add a
	# wall after commitment. The host must sweep the actual current geometry.
	Terrain.walls(game.battlefield,[])
	scout.pos=Vector3.ZERO;actor.pos=Vector3(0,0,2)
	game.enemy_framework.invalidate()
	for _i in 170:Roll.step(game)
	if not require(Roll.lock(game,slot),"next actual attack admitted after recovery"):return
	plan=scout.attack.duplicate(true);from=plan.from;to=plan.to;direction=(to-from).normalized()
	actor.pos=to
	Roll.advance(game,int(scout.windup))
	var wall_center:=from+direction*1.25
	Terrain.add_wall(game.battlefield,Rect2(Vector2(wall_center.x-.5,wall_center.z-.5),Vector2.ONE))
	if not require(Roll.brake(game,scout) and scout.pos.distance_to(from)<1.25 and Vitals.current_hp(actor)==hp,"late obstacle stops real motion; no hit beyond blocker"):return
	var source:Vector3=scout.pos
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,source,{"damage":1000.0,"knockback":0.0},Clock.now())
	var kills:int=game.encounter_kill_records.filter(func(row):return row.kind==Roll.KIND).size()
	game.record_enemy_death(slot,source,source,token)
	require(game.encounter.hp(slot)==0 and kills==1 and game.encounter_kill_records.filter(func(row):return row.kind==Roll.KIND).size()==1,"single stable reward and duplicate death rejected")


func verify_rebound_life(game:Node,scout:Dictionary,direction:Vector3)->bool:
	# Parked players may return in a different admission order. Use the
	# existing binding and participation owners to emulate that seat change;
	# the independent co-op and guest rejoin fixtures test real transport.
	const Life=preload("res://player_lifecycle.gd")
	const Session=preload("res://network_session.gd")
	game.add_player(2);game.add_player(3)
	var guest:Dictionary=game.players[3]
	if not require(game.network_session.bind_character(3,"roll-rebound-guest",game.network_session.binding(3)),"synthetic guest obtains a real binding"):return false
	Case.set_membership(game,guest,true)
	guest[Vitals.STATE]=guest[Vitals.STATE].with_hp(100)
	guest[Conditions.STATE]=guest[Conditions.STATE].clear_grace()
	guest.pos=scout.pos+direction*.45
	var old_slot:=Session.slot_for(guest)
	var life:=Life.generation(guest)
	Roll.step(game)
	var hp:=Vitals.current_hp(guest)
	if not require(hp<100 and Roll.motion(scout).contacts.has(life),"a guest contact consumes its actual life receipt"):return false
	Case.remove_actor(game,3);Case.remove_actor(game,2)
	guest.profile_ready=true;guest.seed_owner="roll-rebound-guest"
	Case.install_actor(game,4,guest);Case.set_membership(game,guest,true)
	if not require(Session.slot_for(guest)!=old_slot and Life.generation(guest)==life,"same persistent life rebound to a different network seat"):return false
	guest.pos=scout.pos+direction*.35
	Roll.step(game)
	var ok:=require(Vitals.current_hp(guest)==hp and Roll.motion(scout).contacts.size()==2,"rebound life cannot consume the same roll twice")
	Case.remove_actor(game,4)
	return ok
