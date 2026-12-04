extends SceneTree
## Proves the native simulation code matches its GDScript references on identical state, every tick:
## - native/mob_sense.c perception and ally slots against MobPerception's *_reference functions, with
##   senses off, which must match exactly;
## - native/mob_decide.c masks and scripted brain against MobRules.build_masks_reference and
##   mob_scripted_brain_reference.gd, which must match exactly;
## - native/mob_exec.c movement speeds against MobLocomotion.speeds_reference, which must match exactly;
## - native/mob_exec.c executors against mob_executors_reference.gd, run in a dry mode that records
##   instead of acting. Modes, targets and attack starts must match exactly. Offsets may differ only in
##   the last bits, because Godot's and the native library's sine and cosine round differently.

const Abilities = preload("res://mob_sim/mob_abilities.gd")
const Arena = preload("res://mob_sim/tests/mob_sim_arena.gd")
const Events = preload("res://mob_sim/mob_events.gd")
const Locomotion = preload("res://mob_sim/mob_locomotion.gd")
const NavWorld = preload("res://mob_sim/mob_nav_world.gd")
const Reference = preload("res://mob_sim/mob_executors_reference.gd")
const ReferenceBrain = preload("res://mob_sim/mob_scripted_brain_reference.gd")
const Species = preload("res://mob_sim/mob_species.gd")

const CASES := [[11, 20], [2222, 100], [987654, 60]]
const TICKS := 2400
const TOLERANCE := 0.0001
## Command fields that are discrete and must match exactly.
const EXACT_FIELDS := [Locomotion.AT_ACTIVE, Locomotion.AT_TARGET, Locomotion.AT_MODE]


## Runs MobAbilities.begin's checks without changing the simulation, and records each start.
class DryAbilities extends Abilities:
	var started := PackedInt32Array()
	var attackers := PackedInt32Array()

	func begin(slot: int, attack: int, player: int, tick: int) -> bool:
		if tick < pool.stun_until[slot] or not party.targetable(player) or not rules.attack_ready(slot, attack, tick):
			return false
		if not in_reach(slot, attack, player) or attackers[player] >= rules.max_attackers:
			return false
		var at := pool.species[slot] * Species.ATTACKS + attack
		if species.attack_sight[at] != 0 and locomotion.world.sight_clear(pool.xz[slot * 2], pool.xz[slot * 2 + 1],
				party.x[player], party.z[player], 0.0) == 0:
			return false
		if is_motion(species.attack_row[at]) and not _lock_motion_path(preview(slot,attack,player),tick):return false
		if is_runner(species.attack_row[at]) and not lock_runner(preview(slot,attack,player)):return false
		if is_relay(species.attack_row[at]) and not lock_relay(preview(slot,attack,player)):return false
		if is_manifest(species.attack_row[at]) and not lock_manifest(preview(slot,attack,player)):return false
		attackers[player] += 1
		started.append(slot)
		locomotion.hold(slot)
		return true


var failures := 0
var checks := 0


func _initialize() -> void:
	if not NavWorld.ensure_loaded():
		print("FAIL native extension did not load")
		quit(2)
		return
	var totals := {"ticks": 0, "starts": 0, "offsets": 0, "largest": 0.0, "decisions": 0, "routes": 0, "roams": 0}
	for entry in CASES:
		compare(int(entry[0]), int(entry[1]), totals)
	check(totals.starts > 0, "the compared encounters started %d attacks" % totals.starts)
	check(totals.decisions > 0, "the compared encounters made %d decisions" % totals.decisions)
	check(totals.routes > 0, "the compared encounters exercised %d approach steps and orders" % totals.routes)
	check(totals.roams > 0, "the compared encounters exercised roaming %d times" % totals.roams)
	print("PARITY ", JSON.stringify(totals))
	print("PASSED: %d checks, %d failures" % [checks, failures] if failures == 0 else "FAILED: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)


func compare(seed_value: int, mobs: int, totals: Dictionary) -> void:
	var arena := Arena.new(seed_value, mobs)
	var sim = arena.sim
	# Handlers can refuse attacks the dry reference would start; they have their own checks.
	sim.abilities.port = null
	var shadow := Locomotion.new(sim.pool, sim.party, sim.contract)
	shadow.world = sim.locomotion.world
	var dry := DryAbilities.new(sim.pool, sim.party, sim.species, sim.rules, sim.events, shadow)
	var reference := Reference.new(sim.contract, sim.pool, sim.party, sim.species, sim.perception, dry, shadow)
	var reference_brain := ReferenceBrain.new()
	var problem := ""
	for tick in TICKS:
		arena.before_tick()
		sim.clock.advance()
		var now: int = sim.clock.tick
		problem = _perceive_both(sim, now)
		if not problem.is_empty():
			problem = "tick %d: %s" % [tick, problem]
			break
		sim.abilities.refresh_support(now)
		problem = _decide_both(sim, reference_brain, now, totals)
		_inject_routes(sim, now, totals)
		_inject_roams(sim, now, totals)
		if not problem.is_empty():
			problem = "tick %d: %s" % [tick, problem]
			break
		shadow.commands = sim.locomotion.commands.duplicate()
		shadow.targets = sim.locomotion.targets.duplicate()
		shadow._tick = sim.locomotion.last_step_tick()
		dry.attackers = sim.party.attackers.duplicate()
		dry.started.clear()
		reference.run(now)
		var cursor: int = sim.events.head
		sim.executors.run(now)
		var native_started := PackedInt32Array()
		for event in sim.events.read_since(cursor):
			if event.kind == Events.Kind.WINDUP:
				native_started.append(int(event.slot))
		problem = _difference(sim.locomotion.commands, shadow.commands, sim.locomotion.targets, shadow.targets, totals)
		if problem.is_empty() and native_started != dry.started:
			problem = "attack starts: native %s, reference %s" % [native_started, dry.started]
		if not problem.is_empty():
			problem = "tick %d: %s" % [tick, problem]
			break
		totals.starts += native_started.size()
		totals.ticks += 1
		sim.abilities.tick_windups(now)
		sim.tick_status(now)
		# The automatic threshold event is not a policy choice. Run the
		# same shared post-executor phase used by a normal simulation tick.
		var pressure_origins:Dictionary=sim.abilities.pressure_origins(now)
		var expected_speeds: PackedFloat32Array = sim.locomotion.commands.duplicate()
		var saved: PackedFloat32Array = sim.locomotion.commands
		sim.locomotion.commands = expected_speeds
		sim.locomotion.speeds_reference(now)
		sim.locomotion.commands = saved
		sim.locomotion.step(now)
		sim.abilities.constrain_motions()
		sim.abilities.constrain_support()
		sim.abilities.sample_pressure_steps(pressure_origins,now)
		if sim.locomotion.commands != expected_speeds:
			problem = "tick %d: movement speeds differ" % tick
			break
		arena.after_tick()
	check(problem.is_empty(), "seed %d, %d mobs: native and reference executors agree for %d ticks%s" % [seed_value, mobs, TICKS,
		"" if problem.is_empty() else " (%s)" % problem])


## Mirrors MobSim._decide, comparing native and reference masks and intents before committing.
func _decide_both(sim, reference_brain, now: int, totals: Dictionary) -> String:
	var awake := PackedInt32Array()
	var asleep := PackedInt32Array()
	for slot in sim.pool.active:
		if now < sim.pool.next_decision[slot]:
			continue
		sim.pool.mark_decided(slot, now)
		sim.actions.settle(slot, now)
		if now - sim.pool.last_sensed[slot] >= sim.sleep_ticks:
			asleep.append(slot)
		else:
			awake.append(slot)
	var ally_problem := _allies_both(sim, awake, now)
	if not ally_problem.is_empty():
		return ally_problem
	for pair in [[sim._awake_batch, awake, sim.brain], [sim._asleep_batch, asleep, sim.idle_brain]]:
		var batch = pair[0]
		if pair[1].is_empty():
			continue
		batch.prepare(pair[1])
		sim.rules.build_masks_reference(batch, now)
		var expected_masks: PackedByteArray = batch.masks.duplicate()
		sim.rules.build_masks(batch, now)
		if batch.masks != expected_masks:
			return "masks differ for slots %s" % [batch.slots]
		batch.intents.fill(0)
		reference_brain.decide(batch)
		var expected_intents: PackedByteArray = batch.intents.duplicate()
		pair[2].decide(batch)
		if batch.intents != expected_intents:
			return "scripted intents differ for slots %s: native %s, reference %s" % [batch.slots, batch.intents, expected_intents]
		sim.rules.commit(batch, now)
		totals.decisions += batch.slots.size()
	return ""


const SENSED_FIELDS := ["visible", "seen_x", "seen_z", "seen_tick"]


func _perceive_both(sim, now: int) -> String:
	var before := _snapshot(sim)
	sim.perception.update_reference(now)
	var expected := _snapshot(sim)
	_restore(sim, before)
	sim.perception.update(now)
	var actual := _snapshot(sim)
	for key in expected:
		if expected[key] != actual[key]:
			return "perception %s differs" % key
	return ""


func _allies_both(sim, slots: PackedInt32Array, now: int) -> String:
	var perception = sim.perception
	var before := [perception.allies.duplicate(), perception.ally_generation.duplicate(), perception.ally_away_since.duplicate()]
	perception.refresh_allies_reference(slots, now)
	var expected := [perception.allies.duplicate(), perception.ally_generation.duplicate(), perception.ally_away_since.duplicate()]
	perception.allies = before[0]
	perception.ally_generation = before[1]
	perception.ally_away_since = before[2]
	perception.refresh_allies(slots, now)
	if [perception.allies, perception.ally_generation, perception.ally_away_since] != expected:
		return "ally slots differ"
	return ""


func _snapshot(sim) -> Dictionary:
	var result := {"engaged": sim.pool.engaged.duplicate(), "last_sensed": sim.pool.last_sensed.duplicate()}
	for key in SENSED_FIELDS:
		result[key] = sim.perception.get(key).duplicate()
	return result


func _restore(sim, state: Dictionary) -> void:
	sim.pool.engaged = state.engaged.duplicate()
	sim.pool.last_sensed = state.last_sensed.duplicate()
	for key in SENSED_FIELDS:
		sim.perception.set(key, state[key].duplicate())


## The scripted brain never roams, so a share of mobs is switched to roaming now and then, deterministically,
## for both executor versions to compare. Both read the same pool.
func _inject_roams(sim, now: int, totals: Dictionary) -> void:
	if now % 60 != 0:
		return
	var roam: int = sim.contract.id("roam")
	for slot in sim.pool.active:
		if (slot + now / 60) % 4 == 0 and sim.pool.windup_until[slot] == 0:
			sim.pool.behaviour[slot] = roam
			sim.pool.behaviour_since[slot] = now
			totals.roams += 1


## Gives a few mobs approach steps and shepherd orders, deterministically, so both executor versions
## walk those branches. Both read the same pool, so the injection itself cannot cause a difference.
func _inject_routes(sim, now: int, totals: Dictionary) -> void:
	if now % 40 != 0:
		return
	for slot in sim.pool.active:
		var x: float = sim.pool.xz[slot * 2]
		var z: float = sim.pool.xz[slot * 2 + 1]
		match (slot + now / 40) % 7:
			0:
				sim.pool.approach_until[slot] = now + 20
				sim.pool.approach_x[slot] = x + 1.3
				sim.pool.approach_z[slot] = z - 0.7
				totals.routes += 1
			1:
				sim.pool.command_player[slot] = slot % sim.contract.players
				sim.pool.command_until[slot] = now + 90
				sim.pool.command_via[slot] = int(slot % 2 == 0)
				sim.pool.command_via_x[slot] = x - 1.1
				sim.pool.command_via_z[slot] = z + 1.6
				totals.routes += 1


func _difference(native: PackedFloat32Array, reference: PackedFloat32Array, native_targets: PackedFloat32Array,
		reference_targets: PackedFloat32Array, totals: Dictionary) -> String:
	if native.size() != reference.size() or native_targets.size() != reference_targets.size():
		return "array sizes differ"
	for index in native.size():
		var gap := absf(native[index] - reference[index])
		if gap == 0.0:
			continue
		var field := index % Locomotion.STRIDE
		if EXACT_FIELDS.has(field) or gap > TOLERANCE:
			return "slot %d field %d: native %s, reference %s" % [index / Locomotion.STRIDE, field, native[index], reference[index]]
		totals.offsets += 1
		totals.largest = maxf(totals.largest, gap)
	for index in native_targets.size():
		if absf(native_targets[index] - reference_targets[index]) > TOLERANCE:
			return "goal target %d: native %s, reference %s" % [index, native_targets[index], reference_targets[index]]
	return ""
