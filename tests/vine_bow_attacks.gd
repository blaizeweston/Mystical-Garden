extends SceneTree
## Charged fantasy weapon delivery: real accepted input edges, frozen aim and
## single-target contact. The model and strand are presentation only.
const Actions=preload("res://player_weapon_actions.gd")
const Identity=preload("res://network_action_identity.gd")
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Vine Bow: ",why)

func _initialize()->void:call_deferred("run")

func run()->void:
	var game:Node=load("res://world.tscn").instantiate()
	var path:="user://vine-bow-"+str(OS.get_process_id())
	game.progress.path=path+".garden";game.local_character.path=path+".character";game.guest_character.path=path+".guest"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	var actor:Dictionary=game.players[1];Expedition.set_membership(game,actor,true)
	actor.frame=2;actor.weapon_kind=0;actor.weapon=0;actor.secondary=0;actor.catalyst=0
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	Terrain.walls(game.battlefield,[]);game.encounter.clear_scouts();game.tactics.position=Vector3(0,0,2.2)
	var second:int=game.encounter.register_scout(game.make_scout(0,Vector3(0,0,4.0),1))
	var key:=Identity.current_stamp(game,actor);var now:=preload("res://combat_clock.gd").now();var serial:=0
	var damages:Array=[]
	for hold in [40,600,920]:
		serial+=1;now+=2500;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0);game.encounter.set_hp(-1,1000);game.encounter.set_hp(second,1000)
		game.tactics.position=Vector3(0,0,2.2);game.encounter.scout(second).pos=Vector3(0,0,4.0)
		game.mouse_controls.receive_charge_edge(game,1,Vector2(1,0),"press",key,serial,now)
		check(game.weapon_attacks.has_charge(1) and game.weapon_attacks.is_empty(),"draw does not acquire a pending action")
		game.mouse_controls.receive(game,1,Vector2(0,1),true,now+hold-10,serial)
		var pose:Dictionary=game.weapon_attacks.charge_projection(game.weapon_attack_world,1,now+hold-10)
		check(not pose.is_empty() and pose.charging and pose.direction==Vector3.BACK,"current draw projects aim")
		if hold==600:check(pose.phase>=.477 and pose.phase<=.53,"timed-ready draw presentation")
		if hold==920:check(pose.phase<.477,"overhold no longer advertises timing bonus")
		game.mouse_controls.receive_charge_edge(game,1,Vector2(0,1),"release",key,serial,now+hold)
		game.mouse_controls.receive_charge_edge(game,1,Vector2(-1,0),"release",key,serial,now+hold+1)
		check(game.weapon_attacks.pending_count()==1 and not game.weapon_attacks.has_charge(1),"one accepted release, duplicate rejected")
		if game.weapon_attacks.is_empty():continue
		var shot:Dictionary=game.weapon_attacks.views()[0]
		check(shot.stats.targets==1 and shot.stats.timed_release==(hold==600),"single-target capture and only timely release bonus")
		damages.append(float(shot.stats.damage))
		game.mouse_controls.receive(game,1,Vector2(-1,0),false,now+hold+1,serial)
		Case.advance(game,int(shot.release)-1);check(game.enemy_health()==1000,"no damage before released projectile")
		Case.advance(game,int(shot.release));var flight:Dictionary=game.weapon_attacks.inspect(int(shot.queue_id))
		check(not flight.is_empty() and Vector3(flight.aim).z>5.0 and absf(Vector3(flight.aim).x)<.2,"release aim stays frozen despite changed cursor")
		Case.advance(game,int(shot.release)+1000)
		check(game.enemy_health()==1000-int(shot.stats.preview_strike_hp) and game.encounter.hp(second)==1000 and game.weapon_attacks.is_empty(),"first eligible body consumes single-projectile budget")
	check(damages.size()==3 and damages[1]>damages[2] and damages[2]>damages[0],"tap, timed and held potency are distinct")
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0);now+=2500;serial+=1
	game.mouse_controls.receive_charge_edge(game,1,Vector2(0,1),"press",key,serial,now)
	game.mouse_controls.receive_charge_edge(game,1,Vector2(0,1),"cancel",key,serial,now+150)
	game.mouse_controls.receive_charge_edge(game,1,Vector2(0,1),"release",key,serial,now+160)
	check(game.weapon_attacks.is_empty() and not game.weapon_attacks.has_charge(1),"canceled or duplicate release cannot fire")
	check_recovery_hold(game, actor, key, now + 2500, serial)
	game.free();await process_frame
	if not failed:print("PASS: Vine Bow tap, timed and overheld release, held charge after recovery, captured aim and single target")
	quit(int(failed))


func check_recovery_hold(game: Node, actor: Dictionary, key: String, now: int, last_serial: int) -> void:
	var aim := Vector2(0, 1)
	var controls = game.mouse_controls
	var queue = game.weapon_attacks
	var port = game.weapon_attack_world
	actor[Actions.STATE] = actor[Actions.STATE].with_ready_at(0)
	controls.receive_charge_edge(game, 1, aim, "press", key, last_serial + 1, now)
	controls.receive_charge_edge(game, 1, aim, "release", key, last_serial + 1, now + 40)
	var ready: int = actor[Actions.STATE].ready_at_ms()
	var sequence: int = actor[Actions.STATE].sequence()

	controls.receive_charge_edge(game, 1, aim, "press", key, last_serial + 2, now + 80)
	controls.receive_charge_edge(game, 1, aim, "release", key, last_serial + 2, now + 120)
	check(not queue.has_charge(1) and actor[Actions.STATE].sequence() == sequence,
		"a tap entirely within recovery neither fires nor leaves a queued hold")

	var held_serial := last_serial + 3
	controls.receive_charge_edge(game, 1, aim, "press", key, held_serial, ready - 500)
	controls.receive(game, 1, aim, false, ready - 450, last_serial + 2)
	controls.receive(game, 1, aim, true, ready - 100, held_serial)
	check(queue.has_charge(1) and queue.charge_projection(port, 1, ready - 1).is_empty(),
		"holding through the old shot's recovery queues preparation without drawing yet")
	Case.advance(game, ready)
	var pose: Dictionary = queue.charge_projection(port, 1, ready)
	check(pose.get("charging", false) and is_zero_approx(float(pose.get("phase", -1.0))),
		"draw starts at zero on the recovery deadline without a second press")
	controls.receive(game, 1, aim, true, ready + 590, held_serial)
	Case.advance(game, ready + 590)
	check(actor[Actions.STATE].sequence() == sequence, "holding past recovery never fires on its own")
	controls.receive_charge_edge(game, 1, aim, "release", key, held_serial, ready + 600)
	controls.receive_charge_edge(game, 1, aim, "release", key, held_serial, ready + 601)
	var shots: Array = queue.views()
	check(actor[Actions.STATE].sequence() == sequence + 1 and not shots.is_empty()
		and shots.back().stats.timed_release, "one release fires with charge measured from the recovery deadline")

	ready = actor[Actions.STATE].ready_at_ms()
	controls.receive_charge_edge(game, 1, aim, "press", key, held_serial + 1, ready - 250)
	controls.receive(game, 1, aim, false, ready - 1, held_serial + 1)
	controls.receive_charge_edge(game, 1, aim, "release", key, held_serial + 1, ready + 20)
	check(not queue.has_charge(1) and actor[Actions.STATE].sequence() == sequence + 1,
		"a release observed during recovery cannot fire when the reliable edge arrives later")
