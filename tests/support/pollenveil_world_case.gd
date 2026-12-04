extends RefCounted
## Natural roster admission first; explicit controlled geometry is used only
## for the movement, overlap, rollback and packet checks.
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Fields=preload("res://enemy_support_fields.gd")
const KIND:=3

static func generate(game:Node,actor:Dictionary)->Dictionary:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	var previous:=int(game.get_meta("gate_elite",{}).get("kind",-1))
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(0,7,seed,previous)
		if KIND not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var flower:Dictionary=game.encounter.scout(slot)
			if Fields.strain(flower)<0 or not game.encounter.alive(slot):continue
			for escort in game.encounter.scout_count():
				if escort==slot or not game.encounter.alive(escort):continue
				var fighter:Dictionary=game.encounter.scout(escort)
				if game.Enemies.is_support(int(fighter.kind)):continue
				if flower.pos.distance_to(fighter.pos)>3.8 or not game.battlefield.clear_line(flower.pos,fighter.pos):continue
				actor.pos=fighter.pos
				return {"flower":slot,"escort":escort,"strain":Fields.strain(flower),"token":game.encounter.token(slot)}
	return {}

static func flower(game:Node,strain:int,at:Vector3,slot:int=-1)->int:
	# Stable spawn-token allocation determines the actual variant; this is
	# not a direct override of the behavior or any production definition.
	for _attempt in 3:
		var body:Dictionary=game.make_scout(KIND,at,game.participation.route())
		Framework.mark_new(body)
		if Fields.strain(body)==strain:
			return game.encounter.register_scout(body,slot)
	return -1

static func fighter(game:Node,at:Vector3,slot:int)->int:
	var body:Dictionary=game.make_scout(0,at,game.participation.route())
	Framework.mark_new(body)
	body.engaged=true
	return game.encounter.register_scout(body,slot)
