extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const KIND:=2
const MOVE:="gallhorn_charge"

static func generate(game:Node,actor:Dictionary,dormant:=-1)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	var previous:=int(game.get_meta("gate_elite",{}).get("kind",-1))
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(0,7,seed,previous)
		if KIND not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot) or (dormant>=0 and scout.framework_dormancy!=dormant):continue
			var at:=position_at(game,scout.pos)
			if not at.is_finite():continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			return slot
	return -1

static func position_at(game:Node,origin:Vector3)->Vector3:
	for i in 24:
		var heading:=Vector2(cos(i*TAU/24),sin(i*TAU/24))
		var from:=Vector2(origin.x,origin.z)
		var end:=from+heading*4.0
		var at:=Roll.v3(from+heading*2.0)
		if not game.battlefield.occupied(at,.45) and game.battlefield.combat_sight(origin,at) and game.battlefield.ground.travel(from,end,.72).distance_to(end)<.002:return at
	return Vector3.INF

static func lock(game:Node,slot:int)->bool:
	for _i in 420:
		Roll.step(game)
		var scout:Dictionary=game.encounter.scout(slot)
		if int(scout.windup)>0:return scout.get("attack",{}).get("framework_release",{}).get("ability","")==MOVE
	return false
