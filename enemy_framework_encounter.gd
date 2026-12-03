extends "res://enemy_framework_bridge.gd"
## Normal Wilds admission and lifetime. Only explicitly admitted, newly
## spawned, fully supported base kits enter this adapter. Historical suspended
## actors and unsupported species keep their existing resolver.

const KIT := "botanical_base_v1"
const SUPPORTED := ["orchid"]
const MARKER := "framework_kit"

var _field: RefCounted
var _epoch := -1
var _invalidated := false


func _init(world: Node) -> void:
	super(world)


static func mark_new(scout: Dictionary) -> void:
	if Catalog.get_kind(int(scout.get("kind",-1))).id in SUPPORTED and available():
		scout[MARKER] = KIT


static func marked(scout: Dictionary) -> bool:
	return scout.get(MARKER,"") == KIT and Catalog.get_kind(int(scout.get("kind",-1))).id in SUPPORTED


func owns(slot: int) -> bool:
	# Even an incompatible saved mark is never handed back to the legacy
	# executor. The preparation boundary refuses that version explicitly.
	return slot >= 0 and slot < game.encounter.scout_count() and game.encounter.scout(slot).has(MARKER)


## Rebuild only on floor/rollback changes; no independent persistent actor
## state. All committed geometry and ready times belong to EncounterRoster.
func prepare() -> bool:
	var any := false
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot):
			continue
		var scout: Dictionary = game.encounter.scout(slot)
		if scout.has(MARKER) and not marked(scout):
			error = "This fight uses an unsupported botanical kit version; keep its saved expedition."
			return false
		if owns(slot):
			any = true
	if not any:
		release()
		_field = null
		error = ""
		return true
	if not game.multiplayer.is_server() or not available():
		error = "The botanical encounter's required navigation framework is unavailable."
		return false
	if sim != null and not _invalidated and _field == game.battlefield and _epoch == game.participation.epoch():
		return true
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and owns(slot) and not _valid_capture(slot):
			error = "The saved botanical attack is incompatible; keep the saved expedition and use its matching game version."
			return false
	_field = game.battlefield
	_epoch = game.participation.epoch()
	_invalidated = false
	error = ""
	return begin_round(game.participation.seed())


func _valid_capture(slot: int) -> bool:
	var scout: Dictionary = game.encounter.scout(slot)
	if int(scout.windup)<=0:
		return true
	var plan: Dictionary = scout.get("attack",{})
	var capture: Dictionary = plan.get("framework_release",{})
	var source: Dictionary = plan.get(preload("res://enemy_attack.gd").SCOUT_COMMIT,{})
	if (capture.get("ability","")!="orchid_artillery" or int(capture.get("attack",-1))!=0
		or not capture.get("points") is PackedVector2Array or int(source.get("slot",-1))!=slot
		or int(source.get("token",-1))!=game.encounter.token(slot) or int(source.get("epoch",-1))!=game.participation.epoch()):
		return false
	var points: PackedVector2Array = capture.points
	var patches: Array = plan.get("patches",[])
	if points.is_empty() or points.size()>3 or points.size()!=patches.size():
		return false
	for key in ["origin","aim","landing"]:
		if not capture.get(key) is Vector2 or not capture[key].is_finite():
			return false
	for i in points.size():
		if not points[i].is_finite() or not patches[i] is Vector3 or not patches[i].is_equal_approx(Vector3(points[i].x,0,points[i].y)):
			return false
	return true


func invalidate() -> void:
	# Rollback can happen inside a resolved combat callback. Do not free an
	# adapter that is currently on the stack; prevent further host writes.
	_invalidated = true


func can_mutate() -> bool:
	return not _invalidated and game.multiplayer.is_server() and game.participation.active() \
		and _field == game.battlefield and _epoch == game.participation.epoch() and not game.persistence_session.is_blocked()


func persist_locked_releases() -> bool:
	return true


func drives_elite() -> bool:
	return false


func actor_alive(slot: int) -> bool:
	return slot != leader_slot and owns(slot) and marked(game.encounter.scout(slot)) and super(slot)


func _unlocks(_kind: int, _floor_number: int, _evidence: int) -> int:
	# This checkpoint admits base attacks only, not the legacy learned moves.
	return 0


func _host_turn(_slot: int, _delta: float, _now: int) -> bool:
	return false
