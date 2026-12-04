extends RefCounted
## Ordinary generated boss entry with fixture-controlled progression/loadout.
const Common=preload("res://tests/support/orchard_case.gd")
const Membership=preload("res://tests/support/expedition_case.gd")
const Rules=preload("res://bloom_moves.gd")
const Fight=preload("res://bloom_fight.gd")
const Hazards=preload("res://bloom_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Outgoing=preload("res://outgoing_hits.gd")

static func start(game:Node)->bool:
	if not game.participation.active():game.participation.reset_run()
	for peer in game.players:
		var actor:Dictionary=game.players[peer]
		Membership.set_membership(game,actor,true)
		actor[Life.STATE]=actor[Life.STATE].clear_inactive();Common.reset_hp(actor)
		actor.frame=0;actor.weapon_kind=1;actor.weapon=0;actor.secondary=0;actor.catalyst=0
		actor[Actions.STATE]=Actions.State.new();actor.mouse_aim=true
		game.expedition_statistics.bind_session(game.network_session.session_identity())
		game.expedition_statistics.admit(game.participation.run_id(),Session.identity_for(actor),str(actor.character.name),"Warden",10,Time.get_ticks_msec())
	Membership.set_world(game,{"destination":1,"encounter_number":10,"depth":4})
	var preview_random:=RandomNumberGenerator.new()
	for seed in range(1,10000):
		preview_random.seed=seed
		var generated_seed:=preview_random.randi_range(1,2147483647)
		if game.Bosses.choose(10,generated_seed,[])!=Rules.KIND:continue
		game.boss_floors.clear();game.used_bosses.clear();game.map_rng.seed=seed
		game.start_encounter()
		return Rules.modern(game) and game.enemy_kind==Rules.KIND and game.encounter.living_scout_count()==Rules.ANCHOR_COUNT
	return false

static func lock_phase(game:Node,mode:String,phase:int,limit:int=4200)->bool:
	for _i in limit:
		if game.tactics.boss_phase==phase and game.tactics.winding_up and game.tactics.attack_mode==mode:return true
		Common.step(game)
	return false

static func ring(game:Node,band:int)->Dictionary:
	for entry in game.enemy_hazards:
		if entry.kind==Hazards.RING_KIND and entry.band==band:return entry
	return {}

static func lanes(game:Node,repeat:=false)->Array:
	return game.enemy_hazards.filter(func(e):return e.kind==Hazards.LANE_KIND and (e.enhancement=="repeat_hit")==repeat)

static func midpoint(entry:Dictionary)->Vector3:
	return Vector3(entry.shape.from).lerp(entry.shape.to,float(entry.shape.meet))

static func cut(game:Node,peer:int,slot:int)->bool:
	if not game.encounter.alive(slot):return false
	var actor:Dictionary=game.players[peer]
	actor.pos=Rules.anchor(slot).move_toward(Vector3.ZERO,2.55)
	if not Common.strike(game,peer,slot):return false
	if game.encounter.alive(slot):
		Outgoing.hit_world(game,peer,slot,actor.pos,{"affinity_hp":game.encounter.hp(slot),"damage":0.0,"knockback":3.0},Clock.now())
	return not game.encounter.alive(slot) and game.encounter.position(slot).is_equal_approx(Rules.anchor(slot))

static func at_ring(distance:float)->Vector3:
	return Vector3(sin(.17),0,-cos(.17))*distance

static func garden_view(stage:Node,phase:int)->bool:
	var garden:Node=stage.terrain.get_node_or_null("BloomRootGarden")
	if garden==null or garden.get_meta("phase",-1)!=phase or garden.get_meta("map_key",Vector3i.ZERO)!=stage.visual_field.configured_key:return false
	if not garden.has_node("PetalEarth") or not garden.has_node("DormantRootChannels") or not garden.has_node("PaleFlowers") or not garden.has_node("LavenderFlowers"):return false
	for slot in Rules.ANCHOR_COUNT:
		var bed:Node3D=garden.get_node_or_null("GuardianBed%d"%slot)
		if bed==null or not (bed.position*Vector3(1.0,0.0,1.0)).is_equal_approx(Rules.anchor(slot)):return false
	return garden.find_children("*","PhysicsBody3D",true,false).is_empty()

static func bed_state(stage:Node,slot:int,state:int)->bool:
	var bed:Node=stage.terrain.get_node_or_null("BloomRootGarden/GuardianBed%d"%slot)
	return bed!=null and bed.get_meta("life_state",-1)==state
