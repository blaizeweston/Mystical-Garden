extends "res://enemy_framework_bridge.gd"
## The training arena configures its own brain and perception on the shared
## host bridge. Ordinary Wilds never imports this script or training assets.

const Config = preload("res://neural_arena/arena_config.gd")
const ArenaLight = preload("res://neural_arena/arena_light.gd")
const NeuralBrain = preload("res://ai/mob_neural_brain.gd")
const Schema = preload("res://ai/mob_schema.gd")
const Pace = preload("res://ai/game_pace.gd")

var config: Config
var light: ArenaLight
var _pace_cache: Dictionary = {}


func _init(world: Node, settings: Config) -> void:
	super(world, settings.intelligence)
	config = settings


func _configure_brain(seed_value: int) -> bool:
	if config.brain != Config.SCRIPTED_BRAIN:
		var schema := Schema.new()
		var brain := NeuralBrain.new(schema, FileAccess.get_file_as_bytes(config.brain), sim.locomotion.world, sim.events, capacity, seed_value)
		if not brain.error.is_empty():
			error = brain.error
			return false
		sim.brain = brain
	return true


func _configure_perception() -> void:
	light = ArenaLight.new(config.darkness, capacity, sim.contract.players)
	light.attach(sim)


func _publish_perception(next: int) -> void:
	light.update(sim, next)


func player_sees(peer: int, slot: int) -> bool:
	return light == null or light.sees(_party_slot(peer), slot)


## Keep the trained pace local to the Neural Arena. The ordinary bridge
## still owns its game's speed and applies the same Frost, mutation and
## elite factors. The ratio implements origin's training pace without
## changing the Wilds or Developer Testing Arena's authoritative values.
func _speed(scout: Dictionary, now: int) -> float:
	var kind := int(scout.kind)
	var floor_number: int = game.participation.floor()
	var key := Vector2i(kind, floor_number)
	if not _pace_cache.has(key):
		var base := float(game.Enemies.get_kind(kind).speed)
		var ordinary: float = game.Director.speed(game, base)
		_pace_cache[key] = base * Pace.speed_scale(base, floor_number) / ordinary if base > 0.0 and ordinary > 0.0 else 1.0
	return super(scout, now) * float(_pace_cache[key])


## Retain the arena's existing experiment-specific defences unchanged.
func _apply_defences(slot: int, health: float) -> float:
	var pool := sim.pool
	var tick := sim.clock.tick
	if tick < pool.dodge_until[slot]:
		sim.damage_mob(slot, pool.hp[slot] - health, _hitters[slot])
		game.encounter.set_hp(game_slot(slot), ceili(pool.hp[slot]))
		return pool.hp[slot]
	if sim.actions.channeling(slot, tick):
		var extra := minf((pool.hp[slot] - health) * (sim.status.channel_damage_taken[pool.species[slot]] - 1.0), health - 1.0)
		if extra >= 1.0:
			health -= game.encounter.apply_damage(game_slot(slot), int(extra), actor_token(slot))
	return health


func _admit_movement(_slot: int, _from: Vector3, to: Vector3) -> Vector3:
	return to
