extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Husk=preload("res://tests/support/huskwhorl_case.gd")
const KIND=8
const DROP="wasp_skirmish"
const RING="huskwhorl_shell_ring"

static func generate(game:Node,actor:Dictionary,site:=0)->int:
	Case.set_world(game,{"destination":site,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(site,7,seed)
		if not KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var mark:=Husk.drop_point(game,scout.pos)
			if not mark.is_finite():continue
			actor.pos=mark
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1);scout.engaged=true
			return slot
	return -1

static func retreat(game:Node,origin:Vector3)->Vector3:
	for radius in [5.0,4.0,6.0]:
		for i in 24:
			var at:=origin+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*float(radius)
			if game.battlefield.can_spawn(at):return at
	return Vector3.INF
