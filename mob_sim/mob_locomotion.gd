extends RefCounted
## The only code that moves mobs. Executors request movement here and the native core performs it.

const Clock = preload("res://mob_sim/mob_clock.gd")
const Contract = preload("res://mob_sim/mob_contract.gd")
const NavWorld = preload("res://mob_sim/mob_nav_world.gd")
const Party = preload("res://mob_sim/mob_party.gd")
const Pool = preload("res://mob_sim/mob_pool.gd")
const Species = preload("res://mob_sim/mob_species.gd")

const STRIDE := 7
const AT_ACTIVE := 0
const AT_SPEED := 1
const AT_STOP := 2
const AT_TARGET := 3
const AT_MODE := 4
const AT_OFFSET_X := 5
const AT_OFFSET_Z := 6
const AGENT_ROW := 10
const CLEAR_BODY := 0.46
const GOAL_CELL := 2.0
const Catalog = preload("res://enemy_catalog.gd")

var world: RefCounted
var pool: Pool
var party: Party
var players := 0
var goal_count := 0
var commands := PackedFloat32Array()
var targets := PackedFloat32Array()
var _goal_key := PackedInt64Array()
var _goal_used := PackedInt32Array()
var _tick := 0
## Per species, 1 for flyers. MobSim sets it from the species table.
var species_layer := PackedByteArray()
## Per slot, the layer the core moves the mob on.
var layers := PackedByteArray()


func _init(mob_pool: Pool, mob_party: Party, contract: Contract) -> void:
	pool = mob_pool
	party = mob_party
	players = contract.players
	goal_count = int(contract.rules.goal_fields)
	world = NavWorld.create(pool.capacity, players + goal_count)
	commands.resize(pool.capacity * STRIDE)
	commands.fill(0.0)
	targets.resize((players + goal_count) * 2)
	targets.fill(0.0)
	_goal_key.resize(goal_count)
	_goal_key.fill(-1)
	_goal_used.resize(goal_count)
	_goal_used.fill(-1)
	layers.resize(pool.capacity)
	layers.fill(0)


## Prepares the map. Every slot starts empty.
func bake(field: RefCounted) -> int:
	if world == null:
		return ERR_UNAVAILABLE
	var status: int = NavWorld.bake(world, field)
	if status != OK:
		return status
	# NavWorld.bake also bakes the air layer, which moves flyers and carries every mob's sight across water
	# and low obstacles. Route fields are lazy: solved only while a mob uses them, and only as far as needed.
	world.set_lazy_fields(1)
	layers.fill(0)
	world.set_layers(layers)
	var rows := PackedFloat32Array()
	rows.resize(pool.capacity * AGENT_ROW)
	rows.fill(0.0)
	status = world.load_agents(rows)
	return status if status != OK else world.set_targets(targets)


func place(slot: int) -> void:
	_set_layer(slot, species_layer[pool.species[slot]] if pool.species[slot] < species_layer.size() else 0)
	world.place_agents(PackedFloat32Array([slot, pool.xz[slot * 2], pool.xz[slot * 2 + 1], Species.BODY_RADIUS, 1.0]))
	commands[slot * STRIDE + AT_ACTIVE] = 1.0
	hold(slot)


func flies(slot: int) -> bool:
	return layers[slot] != 0


func _set_layer(slot: int, layer: int) -> void:
	if layers[slot] != layer:
		layers[slot] = layer
		world.set_layers(layers)


func remove(slot: int) -> void:
	world.place_agents(PackedFloat32Array([slot, pool.xz[slot * 2], pool.xz[slot * 2 + 1], Species.BODY_RADIUS, 0.0]))
	commands[slot * STRIDE + AT_ACTIVE] = 0.0


func hold(slot: int) -> void:
	commands[slot * STRIDE + AT_MODE] = NavWorld.Mode.HOLD


## The tick of the last step. Goal fields are stamped with it.
func last_step_tick() -> int:
	return _tick


func is_holding(slot: int) -> bool:
	return commands[slot * STRIDE + AT_MODE] == NavWorld.Mode.HOLD


## An accepted follow-up's seek target needs room for its own stopping
## tolerance: 98% of a short reach plus the normal .2 m stop can otherwise
## strand the creature permanently just outside legal contact distance.
func fit_player_seek(slot:int,reach:float)->void:
	var at:=slot*STRIDE
	if commands[at+AT_MODE]!=NavWorld.Mode.SEEK or commands[at+AT_TARGET]<0 or commands[at+AT_TARGET]>=players:return
	var offset:=Vector2(commands[at+AT_OFFSET_X],commands[at+AT_OFFSET_Z])
	var limit:=maxf(0.0,reach-commands[at+AT_STOP]-.04)
	if offset.length()>limit:
		offset=offset.limit_length(limit)
		commands[at+AT_OFFSET_X]=offset.x;commands[at+AT_OFFSET_Z]=offset.y


func seek_player(slot: int, player: int, offset: Vector2, stop: float) -> void:
	var at := slot * STRIDE
	commands[at + AT_STOP] = stop
	commands[at + AT_TARGET] = player
	commands[at + AT_MODE] = NavWorld.Mode.SEEK
	commands[at + AT_OFFSET_X] = offset.x
	commands[at + AT_OFFSET_Z] = offset.y


func flee_from(slot: int, player: int) -> void:
	var at := slot * STRIDE
	commands[at + AT_TARGET] = player
	commands[at + AT_MODE] = NavWorld.Mode.FLEE


## Walks straight to a point without checking the way, for moves a handler has already checked.
func walk_straight(slot: int, x: float, z: float, stop: float) -> void:
	var at := slot * STRIDE
	commands[at + AT_STOP] = stop
	commands[at + AT_MODE] = NavWorld.Mode.DIRECT
	commands[at + AT_OFFSET_X] = x
	commands[at + AT_OFFSET_Z] = z


## Walks straight when the way is clear and otherwise shares a route field with nearby goals.
func go_to(slot: int, x: float, z: float, stop: float) -> void:
	var at := slot * STRIDE
	commands[at + AT_STOP] = stop
	if world.line_clear(pool.xz[slot * 2], pool.xz[slot * 2 + 1], x, z, CLEAR_BODY) != 0:
		commands[at + AT_MODE] = NavWorld.Mode.DIRECT
		commands[at + AT_OFFSET_X] = x
		commands[at + AT_OFFSET_Z] = z
		return
	var field := _goal_field(x, z)
	commands[at + AT_TARGET] = field
	commands[at + AT_MODE] = NavWorld.Mode.SEEK
	commands[at + AT_OFFSET_X] = x - targets[field * 2]
	commands[at + AT_OFFSET_Z] = z - targets[field * 2 + 1]


## Moves a mob along a straight line for dashes and pulls, stopping at the first wall.
func displace(slot: int, x: float, z: float) -> void:
	world.displace_agents(PackedFloat32Array([slot, x, z]))
	pool.xz = world.positions()


func snap(slot:int,point:Vector2)->void:
	world.place_agents(PackedFloat32Array([slot,point.x,point.y,Species.BODY_RADIUS,1.0]))
	pool.xz[slot*2]=point.x
	pool.xz[slot*2+1]=point.y


func step(tick: int) -> void:
	_tick = tick
	var speeds:=effective_speeds(tick)
	var timed: PackedFloat32Array = world.exec_speeds([PackedInt32Array([tick]), pool.active, speeds, pool.windup_until,
		pool.stun_until, pool.root_until, pool.slow_until, pool.slow_scale, pool.haste_until, commands])
	if timed.size() == commands.size():
		commands = timed
	else:
		push_error("The native speed pass refused this tick's input.")
		speeds_reference(tick)
	for player in players:
		targets[player * 2] = party.x[player]
		targets[player * 2 + 1] = party.z[player]
	world.set_targets(targets)
	world.command_agents(commands)
	world.tick(Clock.DT)
	pool.xz = world.positions()


## The speed pass in GDScript. native/mob_exec.c me_speeds matches it; the parity test compares both.
func speeds_reference(tick: int) -> void:
	var speeds:=effective_speeds(tick)
	for slot in pool.active:
		commands[slot * STRIDE + AT_SPEED] = speeds[slot] * _speed_scale(slot, tick)

func effective_speeds(tick:int)->PackedFloat32Array:
	var speeds:=pool.speed
	var copied:=false
	for slot in pool.active:
		if pool.opening_pending[slot]!=0 or not pool.screens[slot].is_empty() or (pool.support_move[slot]>1.0 and tick>=pool.haste_until[slot]):
			# Packed arrays are shared by assignment. This projection must
			# never multiply the authoritative base speed on successive ticks.
			if not copied:
				speeds=pool.speed.duplicate()
				copied=true
			speeds[slot]=0.0 if pool.opening_pending[slot]!=0 or not pool.screens[slot].is_empty() else pool.speed[slot]*pool.support_move[slot]
	return speeds


func _speed_scale(slot: int, tick: int) -> float:
	if pool.windup_until[slot] > 0 or tick < pool.stun_until[slot] or tick < pool.root_until[slot]:
		return 0.0
	var scale := pool.slow_scale[slot] if tick < pool.slow_until[slot] else 1.0
	return scale * Catalog.HASTE_SPEED_SCALE if tick<pool.haste_until[slot] else scale


func _goal_field(x: float, z: float) -> int:
	var cell := Vector2i(floori(x / GOAL_CELL), floori(z / GOAL_CELL))
	var key := (cell.x + 32768) * 65536 + (cell.y + 32768)
	var oldest := 0
	for index in goal_count:
		if _goal_key[index] == key:
			_goal_used[index] = _tick
			return players + index
		if _goal_used[index] < _goal_used[oldest]:
			oldest = index
	_goal_key[oldest] = key
	_goal_used[oldest] = _tick
	var field := players + oldest
	targets[field * 2] = (cell.x + 0.5) * GOAL_CELL
	targets[field * 2 + 1] = (cell.y + 0.5) * GOAL_CELL
	return field
