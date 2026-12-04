extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Grave=preload("res://enemy_gravegraft.gd")
const Clock=preload("res://combat_clock.gd")

static func generate(game:Node,player:Dictionary)->Dictionary:
	Case.set_world(game,{"destination":0,"encounter_number":6,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,6,seed)
		var predicted:=Composition.roster(game,game.Director.scout_count(game))
		if not Grave.KIND in predicted or not 0 in predicted:continue
		game.reset_encounter(seed)
		var caster:=-1;var fighter:=-1
		for slot in game.encounter.scout_count():
			var body:Dictionary=game.encounter.scout(slot)
			if not game.encounter.alive(slot) or not Framework.marked(body):continue
			if int(body.kind)==Grave.KIND:caster=slot
			if int(body.kind)==0:fighter=slot
		if caster<0 or fighter<0:continue
		var source:Dictionary=game.encounter.scout(caster)
		var other:Dictionary=game.encounter.scout(fighter)
		for i in 24:
			var direction:=Vector3(cos(i*TAU/24.0),0,sin(i*TAU/24.0))
			var corpse:Vector3=source.pos+direction*2.8
			var observer:Vector3=source.pos-direction*3.5
			if corpse.distance_to(game.battlefield.leader)<1.8 or not game.battlefield.can_spawn(corpse) or not game.battlefield.can_spawn(observer) or not game.battlefield.clear_line(source.pos,corpse,.45) or not game.battlefield.clear_line(source.pos,observer,.45):continue
			for slot in game.encounter.scout_count():
				if slot!=caster and slot!=fighter:game.encounter.despawn(slot)
			game.encounter.despawn(-1)
			other.pos=corpse;other.ready=Clock.now()+60000;other.rooted_until=Clock.now()+60000
			source.rooted_until=Clock.now()+60000;source.engaged=true
			player.pos=observer
			return {"caster":caster,"fighter":fighter,"observer":observer}
	return {}
