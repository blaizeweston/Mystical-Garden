extends RefCounted
## Select a real ordinary Brambleknot and a terrain-certified travel lane.
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Clock=preload("res://combat_clock.gd")
const KIND:=0
const MOVE:="rootbound_sweep"

static func v3(point:Vector2)->Vector3:return Vector3(point.x,0,point.y)

static func position_at(game:Node,origin:Vector3)->Vector3:
	for i in 24:
		var heading:=Vector2(cos(i*TAU/24),sin(i*TAU/24))
		var from:=Vector2(origin.x,origin.z)
		var end:=from+heading*3.6
		var at:=v3(from+heading*2.0)
		if not game.battlefield.occupied(at,.45) and game.battlefield.combat_sight(origin,at) and game.battlefield.ground.travel(from,end,.48).distance_to(end)<.002:return at
	return Vector3.INF

static func generate(game:Node,actor:Dictionary)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	var previous:=int(game.get_meta("gate_elite",{}).get("kind",-1))
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(0,7,seed,previous)
		if KIND not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=position_at(game,scout.pos)
			if not at.is_finite():continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			scout.engaged=true
			return slot
	return -1

static func step(game:Node)->void:
	Clock.step()
	game.tick_enemies(1.0/60,Clock.now())
	game.Bosses.tick_hazards(game,Clock.now())

static func advance(game:Node,due:int)->void:
	while Clock.now()<due:step(game)

static func lock(game:Node,slot:int)->bool:
	for _i in 420:
		step(game)
		var scout:Dictionary=game.encounter.scout(slot)
		if int(scout.windup)>0:return scout.get("attack",{}).get("framework_release",{}).get("ability","")==MOVE
	return false

static func motion(scout:Dictionary)->Dictionary:return scout.get("framework_motion",{})

static func drawn_pose(game:Node,slot:int,state:Dictionary)->bool:
	# Inspect only the actual Stage consumer, not a full world redraw.
	# The guarded-process fixture checks remaining live milliseconds;
	# first-use terrain rendering must not consume its deliberately short
	# synthetic leader warning before Save & Quit.
	var visual:Dictionary=game.stage.scout_models[slot] if slot>=0 else game.stage.foe_model
	var parent:Node3D=game.stage.support_models[slot] if slot>=0 else game.stage.foe
	var code:int=game.campaign_snapshot()[19+slot if slot>=0 else 18]
	game.stage.ensure_enemy(parent,visual,code)
	var art:Node3D=visual.model.get_node("BrambleknotPresentation")
	var pose:Dictionary=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot()).get(slot,{})
	for _i in 5:game.stage.animate_enemy(parent,visual,game.stage.WILD_OFFSET+game.enemy_position(slot),false,.1,pose)
	var distance:=Vector2(state.origin).distance_to(state.point)
	var scale_factor:float=parent.scale.x*visual.model.scale.x
	var radians:float=distance/(art.RADIUS*scale_factor)
	return art.loaded and art.mode==("brake" if int(state.brake_left)>=0 else "roll") and absf(art.roll_phase-radians)<.025

static func brake(game:Node,scout:Dictionary)->bool:
	for _i in 90:
		if motion(scout).is_empty():return false
		if int(motion(scout).brake_left)>=0:return true
		step(game)
	return false
