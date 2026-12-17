extends RefCounted
## Authored geometry for the stationary scripted Bloom. Stored phases 0..2
## belong to its historical memory fight; 3..5 identify this arena regime.
const KIND:=23
const GUARDIAN_KIND:=1 # Existing Nightbloom body identity, encounter-only tag.
const VERSION:="root_garden_v1"
const OPENING:=3
const MIDDLE:=4
const FINAL:=5
const ARENA_RADIUS:=12.4
const ANCHOR_RADIUS:=8.0
const ANCHOR_COUNT:=6
const BODY_RADIUS:=2.15
const GUARDIAN_RADIUS:=.83
const GUARDIAN_HP_RATIO:=.065
const ENHANCED_HP_SCALE:=1.25
const REGROW_MS:=9500
const REGROW_BUD_MS:=1800
const RESTORE_MS:=3200
const RINGS:=[0.0,4.2,7.0,9.65,12.4]
const RING_BEAT_MS:=1350
const PETAL_STEP:=TAU/ANCHOR_COUNT
const RESTORE_FRACTION:=.44
const RING_SCALE:=.92
const LANE_WINDUP_MS:=1000
const LANE_WIDTH:=1.50
const LANE_MEET:=.50
const EXTENDED_WIDTH:=2.05
const EXTENDED_MEET:=.34
const TIP_WIDTH:=.23
const REPEAT_WIDTH:=.88
const REPEAT_DELAY_MS:=1100
const REPEAT_WARNING_MS:=800
const REPEAT_SCALE:=.48
const IMPACT_VISUAL_MS:=260

# Suspended commitments keep their exact tells. Only newly scheduled casts
# use the faster cadence, even when resuming a pre-change encounter.
const CADENCE:=2
const OLD_TIMING:={"beat":1750,"lane":1800,"repeat_delay":1800,"warning":1350}
const TIMING:={"beat":RING_BEAT_MS,"lane":LANE_WINDUP_MS,"repeat_delay":REPEAT_DELAY_MS,"warning":REPEAT_WARNING_MS}

static func timing(record:Dictionary)->Dictionary:
	match record.get("cadence",1):
		1:return OLD_TIMING
		CADENCE:return TIMING
		_:return {}

static func modern(game:Node)->bool:
	return game.tactics.boss_kind==KIND and game.tactics.memory.get("bloom_version","")==VERSION

static func modern_phase(kind:int,phase:int)->bool:
	return kind==KIND and phase in [OPENING,MIDDLE,FINAL]

static func anchored(game:Node,target:int)->bool:
	return modern(game) if target==-1 else target>=0 and game.encounter.scout(target).has("bloom_guardian")

static func anchor(index:int)->Vector3:
	# Thirty-degree offset keeps the entrance and exit clear.
	var angle:float=float(index)*TAU/ANCHOR_COUNT+PI/6.0
	return Vector3(sin(angle),0,cos(angle))*ANCHOR_RADIUS

static func pattern(phase:int,beat:int)->Array[int]:
	var first:=posmod(beat,ANCHOR_COUNT)
	if phase==FINAL:return [first,posmod(first+2,ANCHOR_COUNT),posmod(first+4,ANCHOR_COUNT)]
	if phase==MIDDLE:return [first,posmod(first+3,ANCHOR_COUNT)]
	return [first]

static func lane(slot:int,enhancement:String="ordinary")->Dictionary:
	# A longer inward guardian cone meets the shorter central cone closer
	# to the Bloom, widening the real threatened footprint on that side.
	var meet:=EXTENDED_MEET if enhancement=="extended" else LANE_MEET
	var width:=EXTENDED_WIDTH if enhancement=="extended" else REPEAT_WIDTH if enhancement=="repeat_hit" else LANE_WIDTH
	return {"from":Vector3.ZERO,"to":anchor(slot),"meet":meet,"width":width,"tip":TIP_WIDTH}

static func contains_lane(shape:Dictionary,at:Vector3)->bool:
	var from:Vector3=shape.from
	var to:Vector3=shape.to
	var axis:=to-from
	var length:=axis.length()
	if length<=.001:return false
	var direction:=axis/length
	var offset:=Vector3(at.x-from.x,0,at.z-from.z)
	var along:=offset.dot(direction)/length
	if along<0.0 or along>1.0:return false
	var meet:float=shape.meet
	var fraction:=along/meet if along<=meet else (1.0-along)/(1.0-meet)
	var width:=lerpf(float(shape.tip),float(shape.width),fraction)
	return absf(offset.dot(direction.cross(Vector3.UP)))<=width

static func contains_ring(inner:float,outer:float,at:Vector3)->bool:
	var distance:=Vector2(at.x,at.z).length()
	# Half-open partition: a shared boundary belongs to the inner band;
	# the degenerate first annulus also admits the central stem.
	return (distance>inner or is_zero_approx(inner)) and distance<=outer

# Two complementary sets of six petals. Exactly one set owns each seam.
static func contains_petal(axis:float,half:int,at:Vector3)->bool:
	if not contains_ring(0.,ARENA_RADIUS,at):return false
	var angle:=atan2(at.z,at.x) if not at.is_zero_approx() else 0.
	return (cos((angle-axis)*ANCHOR_COUNT)>=0.)==(half==0)

static func pack(at:Vector3)->Array:
	return [at.x,0,at.z]

static func shape_from_hint(hint:Dictionary)->Dictionary:
	return {"from":Vector3(hint.from[0],0,hint.from[2]),"to":Vector3(hint.to[0],0,hint.to[2]),"meet":hint.meet,"width":hint.width,"tip":hint.tip}
