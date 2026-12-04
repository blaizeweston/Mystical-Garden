extends RefCounted
const Case=preload("res://tests/support/expedition_case.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Lure=preload("res://enemy_lanternmaw.gd")
const Clock=preload("res://combat_clock.gd")
const Framework=preload("res://enemy_framework_encounter.gd")

static func harvest_position(game:Node,scout:Dictionary)->Vector3:
	var lure:=Lure.point(game,scout)
	if not lure.is_finite():return Vector3.INF
	var outward:Vector3=(lure-scout.pos).normalized()
	for i in 12:
		var at:=lure+outward.rotated(Vector3.UP,i*TAU/12)*.95
		if game.battlefield.occupied(at,.38) or not game.battlefield.clear_line(at,lure):continue
		var to:Vector3=game.battlefield.dash(at,at.move_toward(scout.pos,Lure.AMBUSH_PULL))
		if to.distance_to(at)<.65:continue
		return at
	return Vector3.INF

## Actual Wilds floor generation, genuine independent flora, composed
## roster and a terrain-certified concealed actor.
static func generate(game:Node,actor:Dictionary,need_flora:=true)->Dictionary:
	Case.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	for candidate in range(1,180):
		game.map_rng.seed=candidate
		game.start_encounter()
		var flora:Dictionary=game.wild_flora_view(1)
		if need_flora and flora.is_empty():continue
		for slot in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(slot)
			if not game.encounter.alive(slot) or int(scout.kind)!=Lure.KIND or not Framework.marked(scout) or not Lure.concealed(scout):continue
			var at:=harvest_position(game,scout)
			var contact:=Lure.point(game,scout)
			if not at.is_finite() or not contact.is_finite():continue
			var direction:Vector3=(contact-scout.pos).normalized()
			if not game.battlefield.clear_line(contact,scout.pos,.12):continue
			if not flora.is_empty() and contact.distance_to(flora.position)<1.4:continue
			scout.rooted_until=Clock.now()+60000
			for other in game.encounter.scout_count():
				if other!=slot:game.encounter.despawn(other)
			game.encounter.despawn(-1)
			actor.pos=at
			return {"slot":slot,"origin":scout.pos,"contact":contact,"direction":direction,"harvest_at":at,"identity":Lure.identity(game,slot),"flora":flora,"token":game.encounter.token(slot)}
	return {}
