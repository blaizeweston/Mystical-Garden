extends RefCounted
## Fixture-controlled starts, normal boss selection, accepted input and host
## combat clock. No test code is reachable from ordinary gameplay.
const Case=preload("res://tests/support/expedition_case.gd")
const Clock=preload("res://combat_clock.gd")
const Fight=preload("res://orchard_fight.gd")
const Rules=preload("res://orchard_moves.gd")
const Hazards=preload("res://orchard_hazards.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Life=preload("res://player_lifecycle.gd")
const Session=preload("res://network_session.gd")
const Outgoing=preload("res://outgoing_hits.gd")

static func isolated(fixture:String)->bool:
	var prefix:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	return OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(prefix) and OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")==fixture

static func start(game:Node)->bool:
	if not game.participation.active():game.participation.reset_run()
	for peer in game.players:
		var actor:Dictionary=game.players[peer]
		Case.set_membership(game,actor,true)
		actor[Life.STATE]=actor[Life.STATE].clear_inactive()
		actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
		actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()
		actor.frame=0;actor.weapon_kind=1;actor.weapon=0;actor.secondary=0;actor.catalyst=0
		actor[Actions.STATE]=Actions.State.new();actor.mouse_aim=true
		game.expedition_statistics.bind_session(game.network_session.session_identity())
		game.expedition_statistics.admit(game.participation.run_id(),Session.identity_for(actor),str(actor.character.name),"Warden",10,Time.get_ticks_msec())
	Case.set_world(game,{"destination":1,"encounter_number":10,"depth":4})
	var preview_random:=RandomNumberGenerator.new()
	for seed in range(1,10000):
		preview_random.seed=seed
		var generated_seed:=preview_random.randi_range(1,2147483647)
		if game.Bosses.choose(10,generated_seed,[])!=20:continue
		game.boss_floors.clear();game.used_bosses.clear();game.map_rng.seed=seed
		game.start_encounter()
		return Rules.modern(game) and game.enemy_kind==20 and game.encounter.living_scout_count()==0
	return false

static func step(game:Node)->void:
	Clock.step()
	var now:=Clock.now()
	game.weapon_attacks.advance(game.weapon_attack_world,now)
	game.Bosses.tick_hazards(game,now)
	if game.participation.active() and game.persistence_session.can_simulate():game.tick_enemies(1.0/60.0,now)

static func advance(game:Node,due:int)->void:
	while Clock.now()<due and game.participation.active():step(game)

static func lock(game:Node,mode:String,limit:int=3200)->bool:
	for _i in limit:
		if game.tactics.winding_up and game.tactics.attack_mode==mode:return true
		step(game)
	return false

static func at_range(game:Node,origin:Vector3,distance:float,preferred:Vector3=Vector3.BACK)->Vector3:
	for index in 24:
		var at:=origin+preferred.normalized().rotated(Vector3.UP,float(index)*TAU/24.0)*distance
		if not game.battlefield.occupied(at,.5) and game.battlefield.clear_line(origin,at,.34):return at
	return Vector3.INF

static func reset_hp(actor:Dictionary)->void:
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()

static func hp(actor:Dictionary)->int:return Vitals.current_hp(actor)

static func world_input(direction:Vector3)->Vector2:
	var vector:=direction.normalized().rotated(Vector3.UP,-atan2(3.3,14.0))
	return Vector2(vector.x,vector.z)

static func walk(game:Node,peer:int,to:Vector3,until:int)->bool:
	while Clock.now()<until and game.players.has(peer) and Vector3(game.players[peer].pos).distance_to(to)>.15:
		game.move_player(peer,world_input(to-Vector3(game.players[peer].pos)),1.0/60.0)
		step(game)
	return Vector3(game.players[peer].pos).distance_to(to)<.25

static func dodge(game:Node,peer:int,toward:Vector3)->bool:
	var before:Vector3=game.players[peer].pos
	game.dodge_player(peer,world_input(toward-before))
	return before.distance_to(game.players[peer].pos)>1.0

static func hit_to(game:Node,peer:int,target_hp:int)->bool:
	var before:int=game.enemy_health()
	if before<=target_hp:return true
	# Precise stage setup uses the real outgoing HP/defeat owner; the
	# fixture independently delivers actual queued melee/ranged actions.
	var origin:Vector3=game.players[peer].pos
	var amount:=before-target_hp
	if game.Bosses.exposed(game,Clock.now()):
		for base in range(1,amount+1):
			if base+game.Director.Balance.exposed_bonus(base)>=amount:amount=base;break
	Outgoing.hit_world(game,peer,-1,origin,{"affinity_hp":amount,"damage":0.0,"knockback":-.35},Clock.now())
	return game.enemy_health()<=target_hp and game.enemy_health()>0

static func aim(actor:Dictionary,point:Vector3)->void:
	var facing:Vector3=(point-Vector3(actor.pos)).normalized()
	actor.aim_direction=facing;actor.facing=facing;actor.mouse_aim=true

static func strike(game:Node,peer:int,slot:int)->bool:
	var actor:Dictionary=game.players[peer]
	advance(game,actor[Actions.STATE].ready_at_ms())
	if not game.encounter.alive(slot):return false
	var target:Vector3=game.enemy_position(slot)
	aim(actor,target)
	var before:int=game.encounter.hp(slot)
	if not game.weapon_attacks.try_start(game.weapon_attack_world,peer,actor.pos,Clock.now()):return false
	var shot:Dictionary=game.weapon_attacks.views().back()
	advance(game,int(shot.due)+100)
	return game.encounter.hp(slot)<before

static func wave(game:Node,profile:String)->Dictionary:
	for entry in game.enemy_hazards:
		if entry.get("kind")==Hazards.WAVE_KIND and str(entry.profile)==profile:return entry
	return {}

static func wall_slots(game:Node,only_alive:=true)->Array[int]:
	var result:Array[int]=[]
	for slot in game.encounter.scout_count():
		if game.encounter.scout(slot).has("orchard_wall") and (not only_alive or game.encounter.alive(slot)):result.append(slot)
	return result

static func rockfall(game:Node)->Array:
	return game.enemy_hazards.filter(func(entry):return entry.get("kind")==Hazards.ROCK_KIND)

static func on_recovery(game:Node)->bool:
	return game.Bosses.exposed(game,Clock.now()) and game.tactics.ready_at>Clock.now()
