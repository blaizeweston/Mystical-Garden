extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const EMERGE:="seamroot_burrow"
const LASH:="seamroot_root_arc"

static func exit_at(game:Node,origin:Vector3)->Vector3:
	for i in 24:
		var at:=origin+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*4.0
		if not game.battlefield.occupied(at,.34) and game.battlefield.dash(origin,at).distance_to(at)<.035 and game.battlefield.clear_line(origin,at):return at
	return Vector3.INF

static func generate(game:Node,actor:Dictionary)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if not 13 in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=13 or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=exit_at(game,scout.pos)
			if not at.is_finite() or not Wicker.near(game,at,1.4).is_finite():continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1);scout.engaged=true
			return slot
	return -1

static func lane(game:Node,slot:int,actor:Dictionary)->void:
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var body:Dictionary=game.encounter.scout(slot)
	body.pos=Vector3.ZERO;body.engaged=true;actor.pos=Vector3(0,0,4.0)
