extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Brood=preload("res://enemy_sporemidden.gd")
const Clock=preload("res://combat_clock.gd")
const Practice=preload("res://tests/support/sporemidden_case.gd")

static func generate(game:Node,actor:Dictionary)->int:
	# The preview's first boss is forced at floor 10; test the ordinary
	# admission at the first actual unlock, not an unmarked boss escort.
	Case.set_world(game,{"destination":1,"encounter_number":9,"depth":1})
	var predicted:=0;var generated:=0;var far_clear:=0;var sites_clear:=0
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(1,9,seed)
		if not Brood.KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		predicted+=1
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var body:Dictionary=game.encounter.scout(slot)
			if not game.encounter.alive(slot) or int(body.kind)!=Brood.KIND or not Framework.marked(body):continue
			generated+=1
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			actor.pos=Practice.target(game,body.pos,5.3)
			if not Vector3(actor.pos).is_finite():continue
			far_clear+=1
			var sites:=0
			for offset:Vector2 in Brood.Hatch.SITES:
				var at:Vector3=body.pos+Vector3(offset.x,0,offset.y)
				if Brood.safe(game,slot,at) and game.battlefield.clear_line(body.pos,at,.45) and Practice.target(game,at,2.0).is_finite():sites+=1
			if sites<2:continue
			sites_clear+=1
			body.rooted_until=Clock.now()+60000;body.engaged=true
			return slot
	print("Sporemidden generated fixture admission: ",[predicted,generated,far_clear,sites_clear]," route/floor ",[game.participation.route(),game.participation.floor()])
	return -1
