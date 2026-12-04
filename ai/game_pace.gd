extends RefCounted
## How fast framework enemies move, wind up and recover on each floor, in training and in the arena, as the scales a
## training spawn request takes. Wind-ups, recovery and the growth of speed per floor are the game's own
## (combat_director.gd and assets/content/balance.json "combat"). Their speed multiplier and cap are set here: they are
## quicker than the game's current enemies, which keep the values in balance.json. ai/tests/training_checks.gd compares
## these against combat_director.gd on a stand-in game for every floor.
##
## The game's 420 ms floors on wind-up and recovery are not applied here: every catalog wind-up and recovery is
## long enough that the floor scaling never reaches them.

const GameBalance = preload("res://game_balance.gd")

## Melee mobs and chargers reach 70-90% of player speed. The cap in m/s stays under the slowest class.
const SPEED_MULTIPLIER := 1.9
const SPEED_CAP := 4.2


## The factor a species' base speed is multiplied by on this floor: the multiplier and the game's per-floor
## growth, with the cap applied to the scaled speed.
static func speed_scale(base_speed: float, floor_number: int) -> float:
	if base_speed <= 0.0:
		return 1.0
	var growth := minf(0.5, (floor_number - 1) * float(GameBalance.values.combat.speed_per_floor))
	return minf(SPEED_CAP, base_speed * (SPEED_MULTIPLIER + growth)) / base_speed


## Wind-ups shorten by 0.7% a floor, to at most 22% shorter.
static func windup_scale(floor_number: int) -> float:
	return maxf(0.78, 0.98 - (floor_number - 1) * 0.007)


## Recovery shortens by 0.8% a floor, to at most 28% shorter.
static func recovery_scale(floor_number: int) -> float:
	return maxf(0.72, 0.92 - (floor_number - 1) * 0.008)
