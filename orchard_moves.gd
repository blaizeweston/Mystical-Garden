extends RefCounted
## Orchard-specific rotation, reach and geometry. The host locks aim before warning players.
const LATE_ROTATION := ["root_sweep", "falling_fruit", "orchard_march", "root_cage"]

# The old rotations remain the compatibility path for already suspended
# expeditions. Newly generated Orchards use the following explicit contract.
const VERSION := "walking_grove_v1"
const CAGED_PHASE := 3 # 2 is the historical temporary-cage phase.
const RELEASED_PHASE := 4
const CAGE_RADIUS := 13.8
const CAGE_START_RADIUS := 26.5 # Encloses even the corners of the original approaches.
const CAGE_EDGES := 48 # The authored final floor's exact polygon.
const CAGE_NETWORK_VERSION := 4 # Committed furrow sectors and aimed wall lashes.
const FURROW := "orchard_furrow"
const FURROW_RADIUS := 10.5
const FURROW_SPAN := .92
const FURROW_WINDUP_MS := 1800
const FURROW_RECOVERY_MS := 2200
const WALL_TURN := 1.15 # Maximum deflection from inward, in radians.
const BODY_RADIUS := 2.65
# Reviewed island body radius .74446 at 3.56×; low-spin root reach 1.169.
const MODEL_SCALE := 3.56
const SPIN_RADIUS := 4.20
const FINAL_SWEEP_RADIUS := SPIN_RADIUS # Directional subset of the same root reach.
const WALK_SPEED := 1.35
const WALK_STRIDE := .48 * MODEL_SCALE
const SPIN_WINDUP_MS := 2650 # Frame 65 of the 24fps authored clip.
const SPIN_RECOVERY_MS := 2300
const SPIN_BRAKE_MS := 878 # Frame 86, between contact (65) and clip end (120).
const SLAM_WINDUP_MS := 2542 # Frame 62: underside touches the ground.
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

## Radius in metres, quantized exactly as the existing campaign active-radius
## word. Keep the final plan radius separate from the moving front.
static func closing_radius(plan:Dictionary,now:int)->float:
	var progress:=clampf(float(now-int(plan.began))/maxf(1.0,float(plan.windup)),0.0,1.0)
	return snappedf(lerpf(CAGE_START_RADIUS,CAGE_RADIUS,smoothstep(.10,1.0,progress)),.01)

static func projected_radius(kind:int,phase:int,marked:bool,winding:bool,radius:float)->float:
	# No other walking-grove phase-one attack uses this range of radii.
	return radius if kind==20 and phase==1 and marked and winding and radius>=CAGE_RADIUS-.001 and radius<=CAGE_START_RADIUS+.001 else 0.0

static func inside_closing(at:Vector3,radius:float)->Vector3:
	if radius<=0.0:return at
	var point:=Vector2(at.x,at.z)
	if point.length_squared()<.000001:return at
	# The swept wall is a scaled copy of the final polygon, not an unrelated
	# circular hitbox. Allow clearance for feet and the scaled visible wood.
	var angle_step:=TAU/float(CAGE_EDGES)
	var relative:=fposmod(point.angle(),angle_step)-angle_step*.5
	var clearance:=.34+.44*radius/CAGE_RADIUS
	var limit:float=(radius*cos(angle_step*.5)-clearance)/cos(relative)
	point=point.limit_length(limit)
	return Vector3(point.x,at.y,point.y)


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
