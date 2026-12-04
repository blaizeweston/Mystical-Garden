extends RefCounted
## Reusable ordinary floor entry and exact pair checkpoints; no practice or
## alternate enemy execution. Tests may choose a seed and participant position.
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Clock=preload("res://combat_clock.gd")
const KIND:=1
const FIRST:="nightbloom_volley"
const SECOND:="nightbloom_second_lob"

static func position_at(game:Node,origin:Vector3,avoid:=Vector3.INF,distance:=3.5) -> Vector3:
	for i in 24:
		var at:=origin+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*distance
		if avoid.is_finite() and at.distance_to(avoid)<3.0:continue
		if not game.battlefield.occupied(at,.45) and game.battlefield.combat_sight(origin,at):return at
	return Vector3.INF

## Compose and create a normal floor, selecting a genuinely reachable actor.
static func generate(game:Node,player:Dictionary) -> int:
	Case.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	var previous:=int(game.get_meta("gate_elite",{}).get("kind",-1))
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(1,7,seed,previous)
		if KIND not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=position_at(game,scout.pos)
			if not at.is_finite() or not position_at(game,scout.pos,at).is_finite():continue
			player.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			scout.engaged=true
			return slot
	return -1

static func step(game:Node) -> void:
	Clock.step()
	game.tick_enemies(1.0/60,Clock.now())
	game.Bosses.tick_hazards(game,Clock.now())

static func advance(game:Node,due:int) -> void:
	while Clock.now()<due:step(game)

static func lock(game:Node,slot:int,id:String) -> bool:
	for _i in 420:
		step(game)
		var scout:Dictionary=game.encounter.scout(slot)
		if int(scout.windup)>0:
			return scout.get("attack",{}).get("framework_release",{}).get("ability","")==id and scout.attack.patches.size()==1
	return false

static func impact(game:Node,slot:int) -> Dictionary:
	for hazard in game.enemy_hazards:
		if hazard.get("source_commitment",{}).get("token",-1)==game.encounter.token(slot) and hazard.get("impact_once",false):return hazard
	return {}
