extends RefCounted
## The nursery's authored spatial contract. Phases 0–2 retain the historical Nest.
const KIND:=22
const SAPLING_KIND:=24 # Existing encounter-only Stalkling identity, with a nursery presentation tag.
const VERSION:="hollow_nursery_v1"
const OPENING:=3
const MIDDLE:=4
const FINAL:=5
const ARENA_RADIUS:=17.5
const GATE_DISTANCE:=15.7
const BODY_RADIUS:=1.28
const BED_COUNT:=8
const BED_RADIUS:=12.1
const BED_SIZE:=1.45
const RIB_COUNT:=4
const RIB_DISTANCE:=6.8
const RIB_LENGTH:=8.0
const RIB_WIDTH:=1.85 # Half width of snapped strip.
const RIB_THICKNESS:=.46
const RIB_GAP:=2.20
const RIB_WINDUP_MS:=2050
const RIB_LIFE_MS:=12500
const RIB_SINK_MS:=650
const RAKE_RADIUS:=6.80
const RAKE_SPAN:=deg_to_rad(164.0)
const RAKE_WINDUP_MS:=1900
const RAKE_RECOVERY_MS:=2450
const HATCH_MS:=1850
const SCREAM_MS:=2700
const BROOD_PER_PARTICIPANT:=2

static func modern(game:Node)->bool:
	return game.tactics.boss_kind==KIND and game.tactics.memory.get("matriarch_version","")==VERSION

static func modern_phase(kind:int,phase:int)->bool:
	return kind==KIND and phase in [OPENING,MIDDLE,FINAL]

# Compact existing phase word, not another network payload or authoritative phase.
static func view_word(phase:int,mask:int)->int:return phase+maxi(0,mask)*8
static func view_phase(kind:int,word:int)->int:return posmod(word,8) if kind==KIND and word>=OPENING else word
static func view_mask(kind:int,word:int)->int:return word>>3 if modern_phase(kind,view_phase(kind,word)) else 0
static func valid_word(kind:int,word:int)->bool:
	if kind!=KIND:return true
	if word<OPENING:return word>=0
	var mask:=view_mask(kind,word)
	return modern_phase(kind,view_phase(kind,word)) and mask>=0 and mask<16 and count_bits(mask)<=2

static func count_bits(mask:int)->int:
	var count:=0
	for i in RIB_COUNT:count+=int((mask&(1<<i))!=0)
	return count

static func brood_limit(party:int)->int:return BROOD_PER_PARTICIPANT*clampi(party,1,4)
static func active_beds(phase:int)->Array[int]:
	if phase==FINAL:return [0,1,2,3,4,5,6,7]
	if phase==MIDDLE:return [0,2,4,6]
	return [0,4]
static func bed(slot:int)->Vector3:
	var a:=float(slot)*TAU/BED_COUNT+PI/8.0
	return Vector3(sin(a),0,cos(a))*BED_RADIUS
static func hatch(slot:int,side:int)->Vector3:
	var at:=bed(slot)
	return at+at.normalized().cross(Vector3.UP)*float(side)*.73
static func rib_center(slot:int)->Vector3:
	return [Vector3(0,0,-RIB_DISTANCE),Vector3(RIB_DISTANCE,0,0),Vector3(0,0,RIB_DISTANCE),Vector3(-RIB_DISTANCE,0,0)][slot]
static func longitudinal(slot:int)->Vector3:
	return Vector3.RIGHT if slot%2==0 else Vector3.BACK
static func transverse(slot:int)->Vector3:return longitudinal(slot).cross(Vector3.UP)

static func rect(center:Vector3,long_size:float,short_size:float,slot:int)->Rect2:
	var size:=Vector2(long_size,short_size) if slot%2==0 else Vector2(short_size,long_size)
	return Rect2(Vector2(center.x,center.z)-size*.5,size)

static func strip(slot:int)->Rect2:return rect(rib_center(slot),RIB_LENGTH,RIB_WIDTH*2.0+RIB_THICKNESS,slot)

static func rows(slot:int)->Array[Rect2]:
	var result:Array[Rect2]=[]
	var center:=rib_center(slot);var direction:=longitudinal(slot);var normal:=transverse(slot)
	var length:=(RIB_LENGTH-RIB_GAP)*.5
	for side:float in [-1.0,1.0]:
		for end:float in [-1.0,1.0]:
			var at:=center+normal*(RIB_WIDTH*side)+direction*(end*(RIB_GAP+length)*.5)
			result.append(rect(at,length,RIB_THICKNESS,slot))
	return result

static func ribs(mask:int)->Array[Rect2]:
	var result:Array[Rect2]=[]
	for slot in RIB_COUNT:
		if mask&(1<<slot):result.append_array(rows(slot))
	return result

static func blocked(mask:int,at:Vector3,clearance:float)->bool:
	var point:=Vector2(at.x,at.z)
	for row in ribs(mask):
		if row.grow(clearance).has_point(point):return true
	return false

static func in_strip(slot:int,at:Vector3)->bool:
	return strip(slot).has_point(Vector2(at.x,at.z))

static func rake(origin:Vector3,face:Vector3)->Dictionary:
	return {"from":origin,"face":face,"radius":RAKE_RADIUS,"inner":0.0,"span":RAKE_SPAN}

static func pack(at:Vector3)->Array:return [at.x,0,at.z]
