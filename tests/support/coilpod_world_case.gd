extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Out=preload("res://outgoing_hits.gd")
const Clock=preload("res://combat_clock.gd")
const LEFT:="hollowback_stomp"
const RIGHT:="hollowback_right_lash"

static func generate(game:Node,actor:Dictionary)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if not 11 in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=11 or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=Wicker.near(game,scout.pos,1.55)
			if not at.is_finite():continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1);scout.engaged=true
			return slot
	return -1

static func lane(game:Node,slot:int,actor:Dictionary)->void:
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var body:Dictionary=game.encounter.scout(slot)
	body.pos=Vector3.ZERO;body.engaged=true;actor.pos=Vector3(0,0,1.55)

static func attack(game:Node,peer:int,slot:int,amount:=8,affinity:=true)->int:
	var result:Dictionary
	if affinity:result=Out.affinity_world(game,peer,slot,amount,Clock.now(),Color.WHITE)
	else:result=Out.hit_world(game,peer,slot,game.players[peer].pos,{"damage":float(amount)/preload("res://combat_balance_preview.gd").scale(),"knockback":-.35},Clock.now())
	return int(result.get("applied_hp",0))

static func direction(scout:Dictionary)->Vector3:
	return Roll.v3(scout.attack.framework_release.sector.facing)
