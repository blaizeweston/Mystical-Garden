extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const BASIC:="colossus_stomp"
const SLAM:="colossus_boulder_slam"

static func generate(game:Node,actor:Dictionary)->int:
	Case.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(1,7,seed)
		if not 7 in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=7 or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=Wicker.near(game,scout.pos,1.30)
			if not at.is_finite() or not Wicker.near(game,at,3.0).is_finite():continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1);scout.engaged=true
			return slot
	return -1

static func lane(game:Node,slot:int,actor:Dictionary)->void:
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var scout:Dictionary=game.encounter.scout(slot)
	scout.pos=Vector3.ZERO;scout.engaged=true;actor.pos=Vector3(0,0,1.30)

static func lock_slam(game:Node,slot:int,actor:Dictionary)->bool:
	var scout:Dictionary=game.encounter.scout(slot)
	if not Wicker.lock(game,slot,BASIC):return false
	var sector:Dictionary=scout.attack.framework_release.sector
	var origin:=Roll.v3(sector.from)
	var evade:=origin-Roll.v3(sector.facing)*1.20
	if game.battlefield.occupied(evade,.34):evade=Wicker.near(game,origin,2.8)
	if not evade.is_finite():return false
	actor.pos=evade
	Roll.advance(game,int(scout.windup))
	var at:=Wicker.near(game,scout.pos,1.30)
	if not at.is_finite():return false
	actor.pos=at
	Roll.advance(game,int(scout.ready)-20)
	return Wicker.lock(game,slot,SLAM)

static func hazard(game:Node)->Dictionary:
	for entry in game.enemy_hazards:
		if entry.get("kind","")=="rootwrought_wave":return entry
	return {}
