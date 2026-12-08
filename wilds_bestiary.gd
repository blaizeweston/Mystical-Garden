extends RefCounted
## The journal uses the same stable IDs and catalog as live enemy bodies.
const Drowned = preload("res://drowned_moves.gd")
const Enemies = preload("res://enemy_catalog.gd")
const Journal = preload("res://diagnostic_journal.gd")


static func normalize_seen(value: Variant) -> Array[String]:
	var seen: Array[String] = []
	if value is Array:
		for id in value:
			if id is String and not id.is_empty() and not seen.has(id):
				seen.append(id)
	return seen


static func entries(seen: Array[String]) -> Array:
	var result := []
	var catalog := Enemies.combat_all()
	for kind in catalog.size():
		var definition: Dictionary = catalog[kind]
		if seen.has(definition.id):
			result.append({"id":definition.id,"kind":kind,"name":definition.name})
	return result


static func present(world: Node) -> void:
	world.ui.present_bestiary(entries(_profile(world).bestiary_seen))


## The stage has already applied the local sight radius and enemy occlusion.
static func observe(world: Node, lures: Array) -> void:
	if world.is_practice_world() or world.has_meta(&"developer_garden"): return
	var seen: Array[String] = _profile(world).bestiary_seen
	var previous_count := seen.size()
	var stage: Node = world.stage
	var leader: Dictionary = stage.foe_model
	if stage.foe.visible and not (leader.get("drowned_presentation",false) and leader.get("drowned_phase",-1) == Drowned.WHIRLPOOL):
		_record_kind(seen,leader.kind)
	var concealed := {}
	for lure in lures:
		if lure.concealed: concealed[int(lure.slot)] = true
	for i in stage.support_models.size():
		if stage.support_models[i].visible and not concealed.has(i):
			_record_kind(seen,stage.scout_models[i].kind)
	if seen.size() != previous_count:
		world.character_dirty = true
		Journal.event("progression","bestiary_discovery",{"enemies":seen.slice(previous_count),
			"role":world.network_session.role(),"peer":world.local_player_id()})
		if world.ui.panel_is_open("bestiary"):
			world.ui.present_bestiary(entries(seen))


static func _profile(world: Node) -> RefCounted:
	return world.guest_character if world.network_session.role() == "Guest" else world.local_character


static func _record_kind(seen: Array[String], kind: int) -> void:
	var catalog := Enemies.combat_all()
	if kind < 0 or kind >= catalog.size(): return
	var id: String = catalog[kind].id
	if not seen.has(id): seen.append(id)
