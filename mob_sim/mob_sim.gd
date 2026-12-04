extends RefCounted
## Runs one mob encounter in a fixed order. The host supplies the map, the party and incoming damage.

const Abilities = preload("res://mob_sim/mob_abilities.gd")
const Batch = preload("res://mob_sim/mob_decision_batch.gd")
const Brain = preload("res://mob_sim/mob_brain.gd")
const Clock = preload("res://mob_sim/mob_clock.gd")
const Contract = preload("res://mob_sim/mob_contract.gd")
const Events = preload("res://mob_sim/mob_events.gd")
const Executors = preload("res://mob_sim/mob_executors.gd")
const ReferenceExecutors = preload("res://mob_sim/mob_executors_reference.gd")
const Locomotion = preload("res://mob_sim/mob_locomotion.gd")
const Party = preload("res://mob_sim/mob_party.gd")
const Perception = preload("res://mob_sim/mob_perception.gd")
const Pool = preload("res://mob_sim/mob_pool.gd")
const Rules = preload("res://mob_sim/mob_rules.gd")
const Command = preload("res://mob_sim/mob_command.gd")
const ScriptedBrain = preload("res://mob_sim/mob_scripted_brain.gd")
const ReferenceScriptedBrain = preload("res://mob_sim/mob_scripted_brain_reference.gd")
const Species = preload("res://mob_sim/mob_species.gd")
const SystemTimers = preload("res://mob_sim/perf/system_timers.gd")
const StatusSystem = preload("res://mob_sim/mob_status.gd")
const SimHandlerPort = preload("res://mob_sim/abilities/sim_handler_port.gd")
const Actions = preload("res://mob_sim/mob_actions.gd")
const Fields = preload("res://mob_sim/mob_fields.gd")
const Screen = preload("res://mob_sim/abilities/directional_screen.gd")

enum Status { STUN, ROOT, SLOW, HASTE }

var contract: Contract
var clock: Clock
var species: Species
var party: Party
var pool: Pool
var events: Events
var locomotion: Locomotion
var perception: Perception
var rules: Rules
## The fight's commander (contract rules.commander).
var command: Command
var abilities: Abilities
## Native executors, or the GDScript reference after use_reference_executors().
var executors: RefCounted
## Damage over time, dodge windows, channeling and armour.
var status: StatusSystem
## Mana, channeling and dodging.
var actions: Actions
## Hazards mobs leave for players and fields players leave for mobs.
var fields: Fields
## Per-system timing. Set timers.enabled to measure; results never depend on it.
var timers := SystemTimers.new()
## Decides for mobs that are awake.
var brain: Brain
## Decides for mobs that have sensed nobody for a while, so they skip the costlier brain.
var idle_brain: Brain
var sleep_ticks := 0
var _awake_batch: Batch
var _asleep_batch: Batch


func _init(slots: int, awake_brain: Brain = null) -> void:
	contract = Contract.new()
	clock = Clock.new()
	species = Species.new()
	party = Party.new(contract.players)
	pool = Pool.new(slots, contract.attacks)
	pool.prompt_gap = int(contract.rules.decision_ticks_smart)
	events = Events.new()
	locomotion = Locomotion.new(pool, party, contract)
	locomotion.species_layer = species.layer
	perception = Perception.new(pool, party, species, contract, locomotion.world)
	rules = Rules.new(contract, pool, party, species, perception, events)
	actions = Actions.new(contract, pool, party, species, perception, locomotion)
	rules.actions = actions
	command = Command.new(pool, bool(contract.rules.get("commander", false)))
	rules.command = command
	status = StatusSystem.new(pool, species.count)
	fields = Fields.new(pool, species)
	abilities = Abilities.new(pool, party, species, rules, events, locomotion)
	abilities.port = SimHandlerPort.new(self)
	abilities.fields = fields
	executors = Executors.new(contract, pool, party, species, perception, abilities, locomotion)
	brain = awake_brain if awake_brain != null else ScriptedBrain.new()
	idle_brain = ScriptedBrain.new()
	sleep_ticks = Clock.from_ms(float(contract.rules.sleep_after_ms))
	_awake_batch = Batch.new(contract, clock, pool, party, species, perception)
	_asleep_batch = Batch.new(contract, clock, pool, party, species, perception)
	_awake_batch.world = locomotion.world
	_asleep_batch.world = locomotion.world
	_awake_batch.fields = fields
	_asleep_batch.fields = fields
	if locomotion.world == null or rules.configure_native(locomotion.world) != OK:
		push_error("The native decision helpers could not be configured.")


## Turns darkness on or off. On, mobs need light, darkvision, hearing or smell to sense players, and may
## hide; ambient is the light level everywhere before light sources. The host sets perception.lights.
func set_darkness(enabled: bool, ambient: float = 1.0) -> void:
	perception.ambient = ambient if enabled else 1.0
	perception.set_senses(enabled)
	rules.set_darkness(enabled)
	if locomotion.world != null and rules.configure_native(locomotion.world) != OK:
		push_error("The native decision helpers could not be reconfigured for darkness.")


## Swaps in the GDScript executors. Only the parity test uses this.
func use_reference_executors() -> void:
	var replacement := ReferenceExecutors.new(contract, pool, party, species, perception, abilities, locomotion)
	replacement.abilities = executors.abilities
	executors = replacement


func configure(field: RefCounted) -> int:
	return locomotion.bake(field)


func spawn(request: Pool.Spawn) -> int:
	return spawn_at(pool.first_free(), request)


## Adds a mob to one chosen slot. Returns -1 if the slot is taken or the request is refused.
func spawn_at(chosen: int, request: Pool.Spawn) -> int:
	if species.tables!=null and request.species>=0 and request.species<species.count and species.tables.species_sustained_support[request.species]!=0 and request.support_strain!=-1 and not locomotion.world.has_method("exec_run_with_support"):
		return -1
	if species.tables!=null and request.species>=0 and request.species<species.count and species.tables.species_dormant_wake_ms[request.species]>0 and request.dormant!=0 and not locomotion.world.has_method("exec_run_with_support"):
		return -1
	var smart := int(contract.rules.decision_ticks_smart)
	var dim := int(contract.rules.decision_ticks_dim)
	var interval := roundi(lerpf(dim, smart, clampf(request.intelligence, 0.0, 1.0)))
	request.mutations |= species.unlock_bits(request.species, request.floor_number, request.evidence) if request.species >= 0 and request.species < species.count else 0
	var slot := pool.spawn_at(chosen, request, species, clock.tick, interval)
	if slot < 0:
		return -1
	perception.reset_slot(slot)
	locomotion.place(slot)
	brain.reset_slot(slot)
	idle_brain.reset_slot(slot)
	events.push(Events.Kind.SPAWN, clock.tick, slot, pool.generation[slot], request.species, 0, request.at.x, request.at.y)
	return slot


## Applies damage. Returns the health actually removed. Dodges, armour and channeling scale it unless
## scaled is false, which a host uses when its own combat rules already resolved the amount.
func damage_mob(slot: int, amount: float, source_player: int = -1, scaled: bool = true) -> float:
	if slot < 0 or slot >= pool.capacity or pool.alive[slot] == 0 or amount <= 0.0:
		return 0.0
	pool.prompt_decision(slot, clock.tick)
	pool.hurt_at[slot] = clock.tick
	if scaled:
		amount = status.scale_damage(slot, amount, clock.tick)
	if amount <= 0.0:
		events.push(Events.Kind.DODGED, clock.tick, slot, pool.generation[slot], source_player, 0, pool.xz[slot * 2], pool.xz[slot * 2 + 1])
		return 0.0
	var removed := minf(amount, pool.hp[slot])
	pool.hp[slot] -= removed
	if not pool.pressure[slot].is_empty():
		var config:Dictionary=species.tables.species_health_pressure[pool.species[slot]]
		pool.pressure[slot].reached=preload("res://mob_sim/abilities/health_pressure.gd").reached(config.thresholds,pool.pressure[slot].reached,pool.hp[slot],pool.max_hp[slot])
	if not pool.screens[slot].is_empty():
		pool.screens[slot]=Screen.consume(pool.screens[slot],removed)
		if pool.screens[slot].is_empty():
			abilities.interrupt(slot,Clock.from_ms(Screen.RECOVERY_MS),clock.tick)
			pool.ready_at[slot]=maxi(pool.ready_at[slot],clock.tick+Clock.from_ms(Screen.RECOVERY_MS))
			pool.prompt_decision(slot,clock.tick)
	pool.engaged[slot] = 1
	pool.last_sensed[slot] = clock.tick
	if source_player >= 0 and source_player < contract.players and party.present[source_player] != 0:
		var at := slot * contract.players + source_player
		perception.seen_x[at] = party.x[source_player]
		perception.seen_z[at] = party.z[source_player]
		perception.seen_tick[at] = clock.tick
	events.push(Events.Kind.DAMAGE_TAKEN, clock.tick, slot, pool.generation[slot], source_player, 0,
		pool.xz[slot * 2], pool.xz[slot * 2 + 1], removed)
	if pool.hp[slot] <= 0.0:
		_kill(slot, source_player)
	return removed


## The projectile consumer supplies one already admitted swept leg, including
## its own static cover clipping. This query is pure and preserves generation.
func screen_contacts(from:Vector2,to:Vector2,radius:float)->Array[Dictionary]:
	var contacts:Array[Dictionary]=[]
	for slot in pool.active:
		if pool.alive[slot]==0 or pool.screens[slot].is_empty():continue
		var fraction:=Screen.entry(pool.screens[slot],Vector2(pool.xz[slot*2],pool.xz[slot*2+1]),from,to,radius)
		if fraction!=INF:contacts.append({"slot":slot,"generation":pool.generation[slot],"fraction":fraction})
	contacts.sort_custom(func(a,b):return a.fraction<b.fraction or (a.fraction==b.fraction and a.slot<b.slot))
	return contacts


## Records damage the host resolved against a player, credited to the mob that released the attack.
func record_hit(slot: int, generation: int, player: int, amount: float) -> void:
	events.push(Events.Kind.DAMAGE_DEALT, clock.tick, slot, generation, player, 0, party.x[player], party.z[player], amount)


## Adds damage over time. Stacks add their damage per second; the longest duration wins.
func apply_dot(slot: int, per_second: float, ticks: int, source_player: int = -1) -> void:
	status.apply_dot(slot, per_second, ticks, source_player, clock.tick)


## Makes a mob ignore hits for a few ticks.
func start_dodge(slot: int, ticks: int) -> void:
	if slot >= 0 and slot < pool.capacity and pool.alive[slot] != 0:
		pool.dodge_until[slot] = clock.tick + ticks


## Marks a mob as channeling, so it takes its species' channel damage multiplier until the channel ends.
func start_channel(slot: int, ticks: int) -> void:
	if slot >= 0 and slot < pool.capacity and pool.alive[slot] != 0:
		pool.channel_until[slot] = clock.tick + ticks


func stop_channel(slot: int) -> void:
	if slot >= 0 and slot < pool.capacity:
		pool.channel_until[slot] = 0


func apply_status(slot: int, kind: Status, ticks: int, scale: float = 1.0) -> void:
	if slot < 0 or slot >= pool.capacity or pool.alive[slot] == 0:
		return
	var until := clock.tick + ticks
	match kind:
		Status.STUN:
			pool.stun_until[slot] = maxi(pool.stun_until[slot], until)
		Status.ROOT:
			# The certified stationary landing kit honours direct roots on
			# either layer. Other flyers retain the historical rule.
			if species.layer[pool.species[slot]] == 0 or species.tables.species_stationary_followup[pool.species[slot]]!=0:
				pool.root_until[slot] = maxi(pool.root_until[slot], until)
		Status.SLOW:
			pool.slow_until[slot] = maxi(pool.slow_until[slot], until)
			pool.slow_scale[slot] = clampf(scale, 0.0, 1.0)
		Status.HASTE:
			pool.haste_until[slot] = maxi(pool.haste_until[slot], until)


## Advances the encounter by one fixed step.
func tick() -> void:
	clock.advance()
	var now := clock.tick
	if timers.enabled:
		_timed_tick(now)
		return
	command.refresh()
	perception.update(now)
	abilities.refresh_support(now)
	_decide(now)
	executors.run(now)
	abilities.tick_windups(now)
	tick_status(now)
	abilities.fit_certified_motion(now)
	var pressure_origins:=abilities.pressure_origins(now)
	locomotion.step(now)
	abilities.constrain_motions()
	abilities.constrain_support()
	abilities.sample_pressure_steps(pressure_origins,now)


## Applies the damage over time and the player fields due this tick. Damage goes through damage_mob, so
## armour, dodges and deaths apply.
func tick_status(now: int) -> void:
	if not status.burning.is_empty():
		for entry in status.due(now):
			damage_mob(int(entry[0]), float(entry[1]), int(entry[2]) if int(entry[2]) != Pool.NO_PLAYER else -1)
	if fields.count() == 0 or now % Fields.APPLY_TICKS != 0:
		return
	fields.prune(now)
	for touch in fields.due(now):
		var slot: int = touch[0]
		if float(touch[3]) < 1.0:
			apply_status(slot, Status.SLOW, Fields.HOLD_TICKS, float(touch[3]))
		if bool(touch[4]):
			apply_status(slot, Status.ROOT, Fields.HOLD_TICKS)
		if float(touch[1]) > 0.0:
			damage_mob(slot, float(touch[1]), int(touch[2]))


## Places a field a player made, which the simulation applies to the mobs inside it: damage per second,
## a slow (a speed scale below 1) and a root. Ground fields do not touch flyers. For training scenarios;
## a host that applies its own fields publishes them through fields.publish instead.
func add_player_field(at: Vector2, radius: float, duration_ms: int, player := -1, per_second := 0.0, slow_scale := 1.0,
		roots := false, ground := true, delay_ms := 0) -> int:
	var starts := clock.tick + Clock.from_ms(float(delay_ms))
	return fields.add(Fields.Owner.PLAYERS, at, radius, starts, starts + Clock.from_ms(float(duration_ms)), ground, player,
		per_second, slow_scale, roots)


## The same steps as tick(), charged to each system. Kept separate so untimed ticks pay nothing.
func _timed_tick(now: int) -> void:
	timers.begin_tick()
	command.refresh()
	perception.update(now)
	abilities.refresh_support(now)
	timers.lap(SystemTimers.System.PERCEPTION)
	_decide(now)
	timers.lap(SystemTimers.System.DECISION)
	executors.run(now)
	timers.lap(SystemTimers.System.EXECUTORS)
	abilities.tick_windups(now)
	timers.lap(SystemTimers.System.ABILITIES)
	tick_status(now)
	timers.lap(SystemTimers.System.STATUS)
	abilities.fit_certified_motion(now)
	var pressure_origins:=abilities.pressure_origins(now)
	locomotion.step(now)
	abilities.constrain_motions()
	abilities.constrain_support()
	abilities.sample_pressure_steps(pressure_origins,now)
	timers.lap(SystemTimers.System.MOVEMENT)
	timers.end_tick()


func state_hash() -> int:
	return hash([clock.tick, pool.state_hash()])


func _kill(slot: int, source_player: int) -> void:
	if abilities.resolve_hits and abilities.port!=null and species.manifest_kit(pool.species[slot]) and pool.copy_parent[slot]<0:
		abilities.port.manifest_clear(slot)
	abilities.cancel(slot)
	status.clear_slot(slot)
	events.push(Events.Kind.DEATH, clock.tick, slot, pool.generation[slot], source_player, 0, pool.xz[slot * 2], pool.xz[slot * 2 + 1])
	locomotion.remove(slot)
	pool.despawn(slot,true)


func _decide(now: int) -> void:
	var awake := PackedInt32Array()
	var asleep := PackedInt32Array()
	for slot in pool.active:
		if now < pool.next_decision[slot]:
			continue
		pool.mark_decided(slot, now)
		actions.settle(slot, now)
		if now - pool.last_sensed[slot] >= sleep_ticks:
			asleep.append(slot)
		else:
			awake.append(slot)
	perception.refresh_allies(awake, now)
	_run_brain(_awake_batch, awake, brain, now)
	_run_brain(_asleep_batch, asleep, idle_brain, now)


func _run_brain(batch: Batch, due: PackedInt32Array, chosen: Brain, now: int) -> void:
	if due.is_empty():
		return
	batch.prepare(due)
	rules.build_masks(batch, now)
	chosen.decide(batch)
	rules.commit(batch, now)
