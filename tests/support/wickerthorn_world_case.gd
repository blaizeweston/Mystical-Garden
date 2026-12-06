extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Perches=preload("res://enemy_perches.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const OPENING:="thornmaw_perch_launch"
const STAB:="thornmaw_pounce"
const KIND:=4

static func present(game:Node,slot:int)->Node3D:
	game._process(.016)
	return game.stage.scout_models[slot].model.get_node("WickerthornPresentation")

static func approach(game:Node,scout:Dictionary)->Vector3:
	var perch:Dictionary=scout.framework_perch
	var trunk:=Perches.tree(game.battlefield,perch.tree)
	if trunk.is_empty():return Vector3.INF
	var outward:Vector2=(Perches.v2(perch.anchor)-Vector2(trunk.center)).normalized()
	return Perches.v3(Perches.v2(perch.anchor)+outward*2.0)

static func generate(game:Node,actor:Dictionary,route:int=0,avoid_bark: String="")->int:
	Case.set_world(game,{"destination":route,"encounter_number":7,"depth":1})
	var previous:=int(game.get_meta("gate_elite",{}).get("kind",-1))
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(route,7,seed,previous)
		if KIND not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot) or not scout.framework_perched:continue
			if not Perches.valid(game.battlefield,scout.framework_perch):continue
			if not avoid_bark.is_empty():
				var scenery=preload("res://assets/terrain_m02/revised/scenery_art.gd").new();scenery.env_key="wilds"
				if scenery.choose(Perches.tree(game.battlefield,scout.framework_perch.tree),"tree")==avoid_bark:continue
			var at:=approach(game,scout)
			if not at.is_finite() or game.battlefield.occupied(at,.34):continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			return slot
	return -1

static func near(game:Node,origin:Vector3,range_m:float)->Vector3:
	for i in 24:
		var at:=origin+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*range_m
		if not game.battlefield.occupied(at,.34) and game.battlefield.clear_line(origin,at):return at
	return Vector3.INF

static func evade(game:Node,origin:Vector3,mark:Vector3)->Vector3:
	for i in 24:
		var at:=mark+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*1.55
		if not game.battlefield.occupied(at,.34) and game.battlefield.clear_line(mark,at) and at.distance_to(origin)>.70:return at
	return Vector3.INF

static func lock(game:Node,slot:int,ability:String)->bool:
	for _i in 420:
		var scout:Dictionary=game.encounter.scout(slot)
		if int(scout.windup)>0:return scout.get("attack",{}).get("framework_release",{}).get("ability","")==ability
		Roll.step(game)
	return false
