extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Wilt=preload("res://enemy_wiltshade.gd")
const Manifest=preload("res://mob_sim/abilities/manifestations.gd")
const Practice=preload("res://tests/support/wiltshade_case.gd")
const Clock=preload("res://combat_clock.gd")

static func generate(game:Node,actor:Dictionary)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if not Wilt.KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var body:Dictionary=game.encounter.scout(slot)
			if not game.encounter.alive(slot) or int(body.kind)!=Wilt.KIND or not Framework.marked(body):continue
			var origin:Vector3=body.pos
			var at:=Practice.point_for(game,origin)
			if not at.is_finite():continue
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			actor.pos=at
			var clear:=func(a:Vector2,b:Vector2,width:float):return game.battlefield.clear_line(Wilt.v3(a),Wilt.v3(b),width)
			var sites:=Manifest.sites(Wilt.xz(origin),Wilt.xz(at),func(point):return Wilt.site(game,Wilt.v3(point)),clear)
			if sites.size()!=2:continue
			var test_nodes:=[{"slot":0,"token":1,"point":Wilt.xz(origin)},{"slot":1,"token":2,"point":sites[0]},{"slot":2,"token":3,"point":sites[1]}]
			if Manifest.links(test_nodes,1.0,clear).size()!=2:continue
			body.rooted_until=Clock.now()+60000;body.engaged=true
			return slot
	return -1
