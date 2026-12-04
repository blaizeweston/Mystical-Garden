extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Chorus=preload("res://tests/support/chorusreed_case.gd")
const Clock=preload("res://combat_clock.gd")
const KIND=19

static func generate(game:Node,actor:Dictionary)->Dictionary:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if not KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var direction:=Chorus.setup_lane(game,scout.pos)
			if not direction.is_finite():continue
			for ally in game.encounter.scout_count():
				if ally==slot or not game.encounter.alive(ally) or Catalog.is_support(int(game.encounter.scout(ally).kind)):continue
				var escort:Dictionary=game.encounter.scout(ally)
				var origin:Vector3=scout.pos
				# Keep genuine roster entries, but place the test fighter in
				# the certified clear relay lane before the adapter starts.
				escort.pos=origin+direction*3.1;escort.ready=Clock.now()+60000
				escort.rooted_until=Clock.now()+60000
				scout.rooted_until=Clock.now()+60000
				actor.pos=origin+direction*3.8
				for other in game.encounter.scout_count():
					if other!=slot and other!=ally:game.encounter.despawn(other)
				game.encounter.despawn(-1);scout.engaged=true
				return {"slot":slot,"ally":ally,"origin":origin,"direction":direction}
	return {}
