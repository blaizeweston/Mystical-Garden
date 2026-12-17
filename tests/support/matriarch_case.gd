extends RefCounted
const Common=preload("res://tests/support/orchard_case.gd")
const Membership=preload("res://tests/support/expedition_case.gd")
const Rules=preload("res://matriarch_moves.gd")
const Fight=preload("res://matriarch_fight.gd")
const Hazards=preload("res://matriarch_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Session=preload("res://network_session.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Art=preload("res://matriarch_arena_visuals.gd")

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
	var random:=RandomNumberGenerator.new()
	for seed in range(1,10000):
		random.seed=seed
		if game.Bosses.choose(10,random.randi_range(1,2147483647),[])!=Rules.KIND:continue
		game.boss_floors.clear();game.used_bosses.clear();game.map_rng.seed=seed;game.start_encounter()
		return Rules.modern(game) and game.enemy_kind==Rules.KIND and game.encounter.living_scout_count()==0
	return false

static func entry(game:Node,kind:String,waiting:=true)->Dictionary:
	for hazard in game.enemy_hazards:
		if hazard.kind==kind and (not waiting or not hazard.started):return hazard
	return {}

static func lock(game:Node,mode:String,phase:int,limit:=3600)->bool:
	for _i in limit:
		if game.tactics.boss_phase==phase and game.tactics.winding_up and game.tactics.attack_mode==mode:return true
		for actor in game.players.values():
			if Common.hp(actor)<38:Common.reset_hp(actor)
		Common.step(game)
	return false

static func recover(game:Node)->void:
	while game.tactics.winding_up or Clock.now()+18<game.tactics.ready_at:
		for actor in game.players.values():
			if Common.hp(actor)<35:Common.reset_hp(actor)
		Common.step(game)

static func request_cast(game:Node,mode:String,target:int)->bool:
	recover(game)
	# Choose a move of the ordinary repertoire at a fully recovered
	# boundary for a controlled peer or restart reproduction.
	while Clock.now()<game.tactics.ready_at:Clock.step()
	return Fight.commit(game,mode,target,Clock.now())

# Follow the actual holes on each bank. The player may have to turn in
# the space between the two raised rows rather than crossing straight.
static func opening(rib:Dictionary,bank:int)->Vector3:
	for i in 6:
		var tooth:=bank*6+i
		if not Rules.enabled(rib.pattern,tooth):return Rules.socket(rib.slot,tooth,rib.pattern)
	return Vector3.INF

static func cross_rows(game:Node,rib:Dictionary)->bool:
	var normal:=Rules.transverse(rib.slot)
	var front:=opening(rib,0)
	var back:=opening(rib,1)
	if not front.is_finite() or not back.is_finite():return false
	game.players[1].pos=front-normal*.9
	var deadline:int=rib.activate+2600
	for at in [front+normal*Rules.RIB_WIDTH,back-normal*Rules.RIB_WIDTH,back+normal*.9]:
		if not Common.walk(game,1,at,deadline):return false
	return true

static func contact_at(entry_value:Dictionary)->Vector3:
	if entry_value.kind==Hazards.RIB:return preload("res://battlefield.gd").world(Rules.bases(entry_value.slot,entry_value.get("pattern",0))[0].get_center())
	return entry_value.point+(Vector3(entry_value.face)-Vector3(entry_value.point)).normalized()*3.9

static func cut(game:Node,peer:int,slot:int)->bool:
	var actor:Dictionary=game.players[peer]
	actor.pos=Common.at_range(game,game.enemy_position(slot),2.3)
	if not actor.pos.is_finite():return false
	if not Common.strike(game,peer,slot):return false
	if game.encounter.alive(slot):
		Outgoing.hit_world(game,peer,slot,actor.pos,{"affinity_hp":game.encounter.hp(slot),"damage":0.0,"knockback":0.0},Clock.now())
	return not game.encounter.alive(slot)

static func nursery_view(stage:Node,phase:int,mask:int)->bool:
	var boss:Node3D=stage.foe_model.model
	if not boss.has_meta("sapling") or boss.get_meta("sapling") or boss.find_children("*","Skeleton3D",true,false).size()!=1:return false
	var nursery:Node=stage.terrain.get_node_or_null("MatriarchNursery")
	if nursery==null or nursery.get_meta("map_key",Vector3i.ZERO)!=stage.visual_field.configured_key or nursery.get_meta("phase",-1)!=phase or nursery.get_meta("rib_mask",-1)!=mask:return false
	for name in ["TurnedEarth","RootwoodBeds","BuriedRibSeams","PaleFronds","Bowers","ShedScales","WitheredLeaves","Shelter","Nursery_fern_e","Nursery_fungus_a"]:
		if not nursery.has_node(name):return false
	if nursery.get_node("Bowers").multimesh.instance_count!=Rules.BED_COUNT:return false
	var wake_mask:=0
	for slot in Rules.active_beds(phase):wake_mask|=1<<slot
	if int(nursery.get_node("TurnedEarth").material_override.get_shader_parameter("awake_mask"))!=wake_mask:return false
	for slot in Rules.BED_COUNT:
		var bed:Node3D=nursery.get_node_or_null("Bed%d"%slot)
		var awake:=slot in Rules.active_beds(phase)
		if bed==null or not bed.position.is_equal_approx(Rules.bed(slot)) or bed.get_meta("awake",not awake)!=awake:return false
		for side in [-1,1]:
			var socket:Node3D=bed.get_node_or_null("Hatch%d"%side)
			if socket==null or not (bed.position+socket.position).is_equal_approx(Rules.hatch(slot,side)):return false
			if socket.get_node("Socket").mesh!=Art.cradle or socket.get_node("Bud").mesh!=Art.pith:return false
			if socket.get_node("Socket").material_override.get_shader_parameter("awake")!=awake:return false
			if socket.get_node("Socket").material_override!=(Art.awake if awake else Art.dormant):return false
			if socket.get_node("Bud").material_override!=(Art.socket_awake if awake else Art.socket_dark):return false
	for slot in Rules.RIB_COUNT:
		var strip:Node3D=nursery.get_node_or_null("Strip%d"%slot)
		if bool(mask&(1<<slot))!=(strip!=null):return false
		if strip!=null:
			var pattern:=Rules.pattern_at(mask,slot)
			if strip.get_meta("pattern",-1)!=pattern:return false
			for tooth in Rules.TEETH:
				var pivot:=strip.get_node_or_null("Socket%d"%tooth) as Node3D
				if (pivot!=null)!=Rules.enabled(pattern,tooth):return false
				if pivot!=null and not pivot.position.is_equal_approx(Rules.socket(slot,tooth,pattern)):return false
	return nursery.find_children("*","PhysicsBody3D",true,false).is_empty()
