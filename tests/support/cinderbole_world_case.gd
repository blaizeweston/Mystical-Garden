extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const KIND:=17
const BASIC:="ashen_hart_charge"
const BLAST:="cinderbole_threshold_blast"

static func approach(game:Node,origin:Vector3,distance:float)->Vector3:
	for i in 24:
		var at:=origin+Vector3(cos(i*TAU/24),0,sin(i*TAU/24))*distance
		if game.battlefield.can_spawn(at) and game.battlefield.clear_line(origin,at,.7):return at
	return Vector3.INF

static func generate(game:Node,actor:Dictionary,far:=false,readable:=false)->int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed});game.enemy_kind=Elite.choose(0,7,seed)
		if not KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=KIND or not Framework.marked(scout) or not game.encounter.alive(slot):continue
			var at:=approach(game,scout.pos,7.5) if far else Wicker.near(game,scout.pos,1.8)
			if not at.is_finite() or not Wicker.near(game,scout.pos,1.6).is_finite():continue
			if readable:
				# Render-review preference only: never edit ordinary terrain or
				# roster admission to obtain a clearer camera capture.
				var trees:Array=game.battlefield.ground.layout.plants.filter(func(p):return p.kind=="tree")
				var perches=preload("res://enemy_perches.gd")
				var midpoint:Vector3=scout.pos.lerp(at,.36)
				if perches.readable_clearance(trees,Vector2(midpoint.x,midpoint.z),.85)<1.25 or perches.readable_clearance(trees,Vector2(scout.pos.x,scout.pos.z),.85)<.40:continue
			actor.pos=at
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1);scout.engaged=true
			return slot
	return -1

static func ember(game:Node,slot:int)->Dictionary:
	for entry in game.enemy_hazards:
		if entry.kind=="ember" and entry.get("source_commitment",{}).get("token",-1)==game.encounter.token(slot):return entry
	return {}

## Apply a real admitted hit via the existing hit world. Keep the source
## living, and stop only at the actually applied threshold.
static func cross_both(game:Node,peer:int,slot:int)->bool:
	var body:Dictionary=game.encounter.scout(slot)
	var desired:=maxi(1, floori(float(body.max_hp)*.25))
	for i in 4:
		var hp:int=game.encounter.hp(slot)
		if hp<=desired:break
		var receipt:=preload("res://outgoing_hits.gd").affinity_world(game,peer,slot,hp-desired,game.CombatClock.now(),Color.ORANGE)
		print("CINDER_THRESHOLD_CONTACT ",receipt.get("applied_hp",0)," remaining=",game.encounter.hp(slot)," state=",body.framework_pressure)
	return game.encounter.alive(slot) and int(body.framework_pressure.reached)==2
