extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Practice=preload("res://tests/support/thornweft_case.gd")
const KIND=14
const MOVE="spore_widow_web"

static func generate(game:Node,actor:Dictionary,readable:=false)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if not KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=Practice.at_range(game,scout.pos,Vector3.INF,0,slot%2==1)
			if not at.is_finite() or not Practice.at_range(game,scout.pos,Vector3.INF,1,slot%2==1).is_finite() or not Practice.at_range(game,scout.pos,Vector3.INF,2,slot%2==1).is_finite():continue
			if readable:
				const Perches=preload("res://enemy_perches.gd")
				var crowns:Array=game.battlefield.ground.layout.get("plants",[]).filter(func(p):return p.get("kind","")=="tree")
				# A separate review capture chooses a generated opening; the
				# dense foliage reproduction retains the original seed.
				if Perches.readable_clearance(crowns,Perches.v2(scout.pos),.45)<.25 or Perches.readable_clearance(crowns,Perches.v2(at),.4)<.1:continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1);scout.engaged=true
			return slot
	return -1
