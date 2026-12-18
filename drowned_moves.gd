extends RefCounted
## The basin's spatial contract, separate from the historical Drowned lair.
const KIND:=21
const VERSION:="drowned_basin_v1"
const OPENING:=3
const FLOODED:=4
const WHIRLPOOL:=5
const FINAL:=6
const ARENA_RADIUS:=16.5
const WATER_HALF_WIDTH:=4.8
const NARROW_WIDTH:=2.35
const CROSSING_Z:=[-5.4,5.4]
const CROSSING_HALF_WIDTH:=1.32
const CROSSING_HALF_LENGTH:=4.1
const BANK_X:=8.1
const INNER_WATER_RADIUS:=7.2
const BODY_RADIUS:=6.75
const LOBE_RADIUS:=1.9
const LOBES:=[Vector3(-3.7,0,-2.2),Vector3(3.7,0,-2.2),Vector3(3.7,0,2.2),Vector3(-3.7,0,2.2)]
const MINION_KIND:=24
const BREACH_RADIUS:=3.4
const BREACH_WINDUP:=2300
const SWEEP_RADIUS:=6.5
const SWEEP_SPAN:=deg_to_rad(156.0)
const SWEEP_WINDUP:=1900
const RAIN_WINDUP:=1650
const RAIN_RADIUS:=1.85
const LASH_WINDUP:=1600
const LASH_HALF:=1.28
const LASH_RECOIL:=680
const SEEP_WINDUP:=1750
const SEEP_RADIUS:=1.80
const SEEP_LIFE:=2650
const SURGE_WINDUP:=2550
const SURGE_TRAVEL:=800
const SURGE_SHOVE:=1.35
const COLLAPSE_WINDUP:=3950
const VORTEX_DURATION:=1900
const SLAM_WINDUP:=2100
const SLAM_RADIUS:=2.65
const CREST_RADIUS:=11.8
const CREST_DURATION:=1950
# Distance travelled by the undertow runs from the rim towards the colony.
const EBB_WINDUP:=1550
const EBB_TRAVEL:=1650
const EBB_ANGLES:=[deg_to_rad(-48.),0.0,deg_to_rad(48.)]
const EBB_HALF:=deg_to_rad(13.0)
const HATCH_WINDUP:=1300

static func modern(game:Node)->bool:
	return game.tactics.boss_kind==KIND and game.tactics.memory.get("drowned_version","")==VERSION

static func modern_phase(kind:int,phase:int)->bool:
	return kind==KIND and phase in [OPENING,FLOODED,WHIRLPOOL,FINAL]

static func final_basin(phase:int)->bool:return phase in [WHIRLPOOL,FINAL]
static func valid_phase(kind:int,phase:int)->bool:return kind!=KIND or phase in [0,1,2,OPENING,FLOODED,WHIRLPOOL,FINAL]
static func anchored(game:Node,target:int)->bool:return target==-1 and modern(game)
static func body_radius(phase:int)->float:return BODY_RADIUS if phase==FINAL else LOBE_RADIUS

static func crossing(slot:int)->Rect2:
	return Rect2(Vector2(-CROSSING_HALF_LENGTH,CROSSING_Z[slot]-CROSSING_HALF_WIDTH),Vector2(CROSSING_HALF_LENGTH*2.0,CROSSING_HALF_WIDTH*2.0))

static func water_width(z:float)->float:
	var pinch:=smoothstep(1.25,3.2,absf(absf(z)-5.4))
	return lerpf(NARROW_WIDTH,WATER_HALF_WIDTH + .40*sin(z*.67),pinch)

# Stop the whole end of the lash at the rim, including its outside corner.
static func lash_end(origin:Vector3,target:Vector3)->Vector3:
	var axis:=origin.direction_to(target)
	var across:=absf(origin.dot(axis.cross(Vector3.UP)))+LASH_HALF
	var room:=sqrt(ARENA_RADIUS*ARENA_RADIUS-across*across)-origin.dot(axis)
	return origin+axis*minf(room,origin.distance_to(target)+2.4)

static func hatch(slot:int,phase:int)->Vector3:
	if final_basin(phase):return Vector3(cos(TAU*slot/8.0),0,sin(TAU*slot/8.0))*(INNER_WATER_RADIUS+1.0)
	var side:float=-1.0 if slot<4 else 1.0
	var z:float=[-10.0,-2.2,2.2,10.0][posmod(slot,4)]
	return Vector3(side*(water_width(z)+1.12),0,z)

static func minion_limit(party:int)->int:return 2*clampi(party,1,4)

static func lobe(slot:int)->Vector3:return LOBES[posmod(slot,LOBES.size())]
static func pack(at:Vector3)->Array:return [at.x,0,at.z]
