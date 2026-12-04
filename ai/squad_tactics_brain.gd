extends "res://mob_sim/mob_scripted_brain_reference.gd"
## Hand-written squad tactics, used only to measure what teamwork is worth (ai/coordination_probe.gd). Each is the
## scripted brain's GDScript copy with one squad rule on top, or (with inner set) another brain with its target replaced.
##
## - control: the scripted brain's copy, unchanged. Its fights must equal the native scripted brain's.
## - focus: the squad attacks one player at a time (_update_focus); a mob that does not know that player picks its
##   own target as the scripted brain does.
## - gather: focus, and melee mobs wait behind cover near the target until three quarters of the squad is close (_update_gather).
## - surround: focus, with mobs on the focus circling left and right in turn.
## - inner set (the net): inner decides everything; a mob that chose to approach, search for, block or attack a player it
##   knows goes for the focus instead when it knows the focus too.
##
## The focus is the standing player with the least health among those any living mob knows. The squad keeps it until
## that player is down or no mob knows where they are. So it uses only what the mobs know together.

const TACTICS := ["control", "focus", "gather", "surround"]
## Behaviours whose target the focus replaces when inner decides.
const OFFENSIVE := ["search", "approach", "melee_attack", "ranged_attack", "ability_1", "ability_2", "ability_3", "block_enemy"]
## Gather: a mob counts as close within this many metres of the focus, and waits for the others there.
const GATHER_NEAR := 9.0
## Gather: a waiting mob fights when the focus comes this close.
const GATHER_FIGHT := 3.5
## Gather: the squad goes in with this share of its living mobs close, or after this long.
const GATHER_SHARE := 0.75
const GATHER_LIMIT_TICKS := 360

var tactic := "control"
var inner: RefCounted
## The player the squad attacks, or -1.
var focus := -1
## Counts that show the tactic happened: free decisions on a known player, those on the focus, those where the mob knew
## the focus, and decisions spent waiting to gather.
var counts := {"targeted": 0, "knew_focus": 0, "on_focus": 0, "waited": 0}
var _gathering_since := -1
var _committed := false
var _cover := -1
var _offensive := PackedByteArray()


## Forgets the last fight's focus. The probe calls it as each fight starts.
func start_fight() -> void:
	focus = -1
	_gathering_since = -1
	_committed = false
	for key: String in counts:
		counts[key] = 0


func reset_slot(slot: int) -> void:
	if inner != null:
		inner.reset_slot(slot)


func decide(batch: Batch) -> void:
	_bind_tactics(batch.contract)
	if inner == null and tactic == "control":
		super(batch)
		return
	_update_focus(batch)
	if inner != null:
		inner.decide(batch)
		for index in batch.slots.size():
			_retarget(batch, index, batch.slots[index])
	else:
		if tactic == "gather":
			_update_gather(batch)
		super(batch)
	_count(batch)


func _bind_tactics(contract: Contract) -> void:
	if not _offensive.is_empty():
		return
	_cover = contract.id("take_cover")
	_offensive.resize(contract.behaviour_count)
	_offensive.fill(0)
	for label: String in OFFENSIVE:
		_offensive[contract.id(label)] = 1


func _known(batch: Batch, player: int) -> bool:
	for slot in batch.pool.active:
		if batch.perception.knows(slot, player):
			return true
	return false


func _update_focus(batch: Batch) -> void:
	if focus >= 0 and batch.party.targetable(focus) and _known(batch, focus):
		return
	var previous := focus
	focus = -1
	var least := INF
	for player in batch.contract.players:
		if batch.party.targetable(player) and batch.party.hp[player] < least and _known(batch, player):
			least = batch.party.hp[player]
			focus = player
	if focus != previous:
		_gathering_since = batch.clock.tick
		_committed = false


func _update_gather(batch: Batch) -> void:
	if _committed or focus < 0:
		return
	var near := 0
	for slot in batch.pool.active:
		near += int(_focus_distance(batch, slot) <= GATHER_NEAR)
	_committed = near >= ceili(batch.pool.active.size() * GATHER_SHARE) or batch.clock.tick - _gathering_since >= GATHER_LIMIT_TICKS


func _focus_distance(batch: Batch, slot: int) -> float:
	return batch.pool.distance_to(slot, batch.party.x[focus], batch.party.z[focus])


func _pick_target(batch: Batch, index: int, slot: int) -> int:
	if tactic != "control" and focus >= 0 and batch.allowed(index, Contract.Head.ENEMY_TARGET, focus + 1):
		return focus
	return super(batch, index, slot)


func _manoeuvre(batch: Batch, slot: int, kind: int) -> int:
	if tactic == "surround" and focus >= 0 and batch.perception.knows(slot, focus):
		return _circle_left if slot % 2 == 0 else _circle_right
	return super(batch, slot, kind)


func _decide_slot(batch: Batch, index: int, slot: int) -> void:
	super(batch, index, slot)
	if tactic != "gather" or _committed or focus < 0 or _locked(batch, slot):
		return
	var at := index * Contract.HEAD_COUNT
	if batch.intents[at + Contract.Head.ENEMY_TARGET] != focus + 1 or _offensive[batch.intents[at + Contract.Head.BEHAVIOUR]] == 0:
		return
	# Ranged mobs shoot while they wait, and a mob the focus has reached fights back.
	if batch.species.max_range[batch.pool.species[slot]] > LONG_RANGE:
		return
	var distance := _focus_distance(batch, slot)
	if distance > GATHER_FIGHT and distance <= GATHER_NEAR and _legal(batch, index, _cover):
		batch.write_intent(index, _cover, focus + 1, 0, 0)
		counts.waited += 1


## Points an offensive choice of the inner brain at the focus, leaving everything else it chose.
func _retarget(batch: Batch, index: int, slot: int) -> void:
	var at := index * Contract.HEAD_COUNT
	if focus < 0 or _locked(batch, slot) or _offensive[batch.intents[at + Contract.Head.BEHAVIOUR]] == 0:
		return
	if batch.allowed(index, Contract.Head.ENEMY_TARGET, focus + 1):
		batch.intents[at + Contract.Head.ENEMY_TARGET] = focus + 1


func _locked(batch: Batch, slot: int) -> bool:
	return batch.pool.windup_until[slot] > 0 or batch.clock.tick < batch.pool.hold_until[slot]


func _count(batch: Batch) -> void:
	for index in batch.slots.size():
		var slot := batch.slots[index]
		var at := index * Contract.HEAD_COUNT
		var chosen := batch.intents[at + Contract.Head.ENEMY_TARGET]
		if chosen == 0 or _locked(batch, slot) or _offensive[batch.intents[at + Contract.Head.BEHAVIOUR]] == 0:
			continue
		counts.targeted += 1
		if focus >= 0 and batch.perception.knows(slot, focus):
			counts.knew_focus += 1
			counts.on_focus += int(chosen == focus + 1)
