extends RefCounted
const Common=preload("res://tests/support/orchard_case.gd")
const Membership=preload("res://tests/support/expedition_case.gd")
const Rules=preload("res://drowned_moves.gd")
const Fight=preload("res://drowned_fight.gd")
const Hazards=preload("res://drowned_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Session=preload("res://network_session.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
const Outgoing=preload("res://outgoing_hits.gd")

static func start(game:Node)->bool:
	if not game.participation.active():game.participation.reset_run()
	for peer in game.players:
		var actor:Dictionary=game.players[peer]
		Membership.set_membership(game,actor,true);actor[Life.STATE]=actor[Life.STATE].clear_inactive();Common.reset_hp(actor)
		actor.frame=0;actor.weapon_kind=1;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor[Actions.STATE]=Actions.State.new();actor.mouse_aim=true
		game.expedition_statistics.bind_session(game.network_session.session_identity())
		game.expedition_statistics.admit(game.participation.run_id(),Session.identity_for(actor),str(actor.character.name),"Warden",10,Time.get_ticks_msec())
	Membership.set_world(game,{"destination":1,"encounter_number":10,"depth":4})
	var random:=RandomNumberGenerator.new()
	for seed in range(1,10000):
		random.seed=seed
		if game.Bosses.choose(10,random.randi_range(1,2147483647),[])!=Rules.KIND:continue
		game.boss_floors.clear();game.used_bosses.clear();game.map_rng.seed=seed;game.start_encounter()
		return Rules.modern(game) and game.enemy_kind==Rules.KIND and game.encounter.living_scout_count()==0
	return false

static func entry(game:Node,kind:String)->Dictionary:
	for hazard in game.enemy_hazards:
		if hazard.kind==kind:return hazard
	return {}

static func lock(game:Node,mode:String,phase:int,limit:=2800)->bool:
	for _i in limit:
		if game.tactics.boss_phase==phase and game.tactics.winding_up and game.tactics.attack_mode==mode:return true
		for actor in game.players.values():
			if Common.hp(actor)<36:Common.reset_hp(actor)
		Common.step(game)
	return false

static func recover(game:Node)->void:
	while game.tactics.winding_up or Clock.now()+18<game.tactics.ready_at:
		for actor in game.players.values():
			if Common.hp(actor)<35:Common.reset_hp(actor)
		Common.step(game)

static func cast(game:Node,mode:String,target:int=1)->bool:
	recover(game)
	while Clock.now()<game.tactics.ready_at:Clock.step()
	return Fight.commit(game,mode,target,Clock.now())

static func melee(game:Node,preferred:=Vector3.LEFT)->Vector3:
	return Common.at_range(game,game.tactics.position,Rules.body_radius(game.tactics.boss_phase)+1.45,preferred)

static func clear_minions(game:Node)->void:
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.scout(slot).has("drowned_minion"):
			Outgoing.hit_world(game,1,slot,game.encounter.position(slot),{"affinity_hp":game.encounter.hp(slot),"damage":0.0,"knockback":0.0},Clock.now())
