extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const KIND:=5

static func generate(game:Node)->PackedInt32Array:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if KIND not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		var source:=-1;var ally:=-1
		for slot in game.encounter.scout_count():
			if not game.encounter.alive(slot):continue
			var body:Dictionary=game.encounter.scout(slot)
			if int(body.kind)==KIND and Framework.marked(body):source=slot
			# The controlled lane replaces terrain for the projectile test;
			# do not select a real tree-bound actor as its inert ally.
			elif int(body.kind)!=KIND and not body.has("framework_perch"):ally=slot
		if source>=0 and ally>=0:return PackedInt32Array([source,ally])
	return PackedInt32Array()

static func lane(game:Node,slot:int,ally:int)->void:
	game.encounter.despawn(-1)
	for other in game.encounter.scout_count():
		if other!=slot and other!=ally:game.encounter.despawn(other)
	Terrain.walls(game.battlefield,[])
	var scout:Dictionary=game.encounter.scout(slot)
	var friend:Dictionary=game.encounter.scout(ally)
	scout.pos=Vector3.ZERO;scout.engaged=true
	friend.pos=Vector3(1.0,0,2.0);friend.ready=Clock.now()+60000;friend.rooted_until=friend.ready

static func bow(actor:Dictionary)->void:
	actor.frame=2;actor.weapon_kind=0;actor.weapon=0;actor.secondary=0;actor.catalyst=0
	actor.facing=Vector3.BACK;actor.mouse_aim=true;actor.aim_direction=Vector3.BACK
