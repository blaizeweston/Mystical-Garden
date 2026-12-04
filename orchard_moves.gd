extends RefCounted
## Orchard-specific rotation, reach and geometry. The host locks aim before warning players.
const LATE_ROTATION := ["root_sweep", "falling_fruit", "orchard_march", "root_cage"]

# The old rotations remain the compatibility path for already suspended
# expeditions. Newly generated Orchards use the following explicit contract.
const VERSION := "walking_grove_v1"
const CAGED_PHASE := 3 # 2 is the historical temporary-cage phase.
const RELEASED_PHASE := 4
const CAGE_RADIUS := 13.8
const BODY_RADIUS := 2.65
const WALL_RADIUS := 11.65
const WALL_HURT_RADIUS := .72
const WALL_REACH := 5.1
const WALL_SPAN := 1.65
const WALL_WINDUP_MS := 1300
const WALL_RECOVERY_MS := 3200
const SWEEP_RADIUS := 9.1
const SWEEP_INNER := 2.55
const OPENING_SWEEP_SPAN := 3.05
const MIDDLE_SWEEP_SPAN := 3.45
const FINAL_SWEEP_SPAN := 2.05
const DRAG_STEP := 3.6
const DRAG_MS := 2650
const CAGE_MIN_MS := 3600
const ROCK_RADIUS := 1.9
const ROCK_DELAY_MS := 1900
const ROCK_DAMAGE_SCALE := .68
const HEAVY_WAVE := {"inner": 2.8,"outer": 23.5,"duration": 2600,"scale": 1.0}
const SMALL_WAVE := {"inner": 2.5,"outer": 11.8,"duration": 1300,"scale": .45}
const FINISHER_DELAY_MS := 7400
const SMALL_DELAYS_MS := [0, 2400, 4800]

static func modern(game:Node)->bool:
	return game.tactics.boss_kind==20 and game.tactics.memory.get("orchard_version","")==VERSION

static func anchored(game:Node,target:int)->bool:
	if target==-1:return modern(game) and game.tactics.boss_phase==CAGED_PHASE
	return target>=0 and game.encounter.scout(target).has("orchard_wall")

static func sweep_span(phase:int)->float:
	return FINAL_SWEEP_SPAN if phase==CAGED_PHASE else MIDDLE_SWEEP_SPAN if phase==1 else OPENING_SWEEP_SPAN

static func wave_spec(profile:String)->Dictionary:
	match profile:
		"heavy","finisher":return HEAVY_WAVE
		"small":return SMALL_WAVE
	return {}

static func ring_point(index:int,count:int,seed_value:int,radius:float=WALL_RADIUS)->Vector3:
	# Keep the placement repeatable and off the north/south gate axes.
	var angle:=TAU*(float(index)+.5)/float(count)+float(posmod(seed_value,13)-6)*.013
	return Vector3(sin(angle),0,cos(angle))*radius

static func inside_final(at:Vector3,clearance:float=.65)->Vector3:
	return Vector3(at.x,0,at.z).limit_length(CAGE_RADIUS-clearance)


static func next_move(opening: Array, phase: int, casts: int, phase_start: int) -> String:
	if phase <= 0:
		return opening[casts % opening.size()]
	return LATE_ROTATION[(casts - phase_start) % LATE_ROTATION.size()]


static func reach(mode: String, phase: int) -> float:
	match mode:
		"root_sweep": return 8.1 + phase * .65
		"orchard_march": return 11.5 + phase * .5
		"root_cage": return 12.5
		"falling_fruit": return 15.0 + phase
	return 0.0


static func inside_cage(center: Vector3, axis: Vector3, at: Vector3, outer: float, inner: float, gap: float, buffer: float = 0.0) -> bool:
	var offset := at - center
	var distance := offset.length()
	if distance > outer + buffer:
		return false
	if distance <= inner + buffer:
		return true
	var clear_angle := maxf(0.0, gap - buffer / distance)
	return absf(axis.dot(offset / distance)) < cos(clear_angle)


static func cage_exits(plan: Dictionary, at: Vector3) -> Array[Vector3]:
	var axis: Vector3 = (plan.to - plan.from).normalized()
	var offset: Vector3 = at - plan.from
	var projection := absf(axis.dot(offset))
	var distances := [maxf(float(plan.inner) + .62, projection), float(plan.inner) + .62]
	var exits: Array[Vector3] = []
	for distance in distances:
		exits.append(plan.from + axis * distance)
		exits.append(plan.from - axis * distance)
	return exits
