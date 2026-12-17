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
const RIB_COUNT:=4 # Candidate sites around the nursery.
const RIB_DISTANCE:=6.8
const RIB_LENGTH:=8.0
const RIB_WIDTH:=1.85 # Distance from each hinge to the meeting line.
const RIB_THICKNESS:=.46
const LEGACY_GAP:=2.20 # Only unpatterned commitments from old saves.
const RIB_WINDUP_MS:=2050
const RIB_LIFE_MS:=12500
const RIB_SINK_MS:=650
const RAKE_RADIUS:=6.80
const RAKE_SPAN:=deg_to_rad(164.0)
const RAKE_WINDUP_MS:=1200
const OLD_RAKE_MS:=1900
const LANCE:="matriarch_lance"
const CRUSH:="matriarch_crush"
const LANCE_MS:=1380
const LANCE_REACH:=11.5
const LANCE_HALF:=.98
const CRUSH_MS:=1450
const CRUSH_RADIUS:=3.85
const TEETH:=12
const BASE_HALF:=.34
const TIP_HALF:=.09
const SECTIONS:=12
const PATTERNS:=42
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
	if not modern_phase(kind,view_phase(kind,word)) or mask<0 or mask>>28 or count_bits(mask)>2:return false
	for slot in RIB_COUNT:
		var pattern:=pattern_at(mask,slot)
		if pattern>PATTERNS or (pattern!=0 and not mask&(1<<slot)):return false
	return true

# Four occupancy bits plus one six-bit pattern per site fit the signed phase
# word. A zero pattern preserves historical terrain with continuous bases.
static func pattern_at(mask:int,slot:int)->int:return (mask>>(4+slot*6))&63
static func raised_mask(slot:int,pattern:int)->int:return (1<<slot)|(pattern<<(4+slot*6))

static func chosen_pattern(floor_seed:int,serial:int,slot:int)->int:
	# Sample once per commitment without consuming the map or combat RNG.
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([floor_seed,serial,slot])
	return rng.randi_range(1,PATTERNS)

static func enabled(pattern:int,tooth:int)->bool:
	if pattern==0:return true
	var column:=tooth%6
	if pattern<=36:
		@warning_ignore("integer_division")
		var missing: int=(pattern-1)%6 if tooth<6 else (pattern-1)/6
		return column!=missing
	# The sparser patterns cut two aligned openings on opposite banks.
	var opening:=pattern-37
	return column!=opening and column!=(opening+2)%6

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

static func rows(slot:int)->Array[Rect2]:
	var result:Array[Rect2]=[]
	for side:float in [-1.,1.]:
		var at:=rib_center(slot)+transverse(slot)*RIB_WIDTH*side
		result.append(rect(at,RIB_LENGTH,RIB_THICKNESS,slot))
	return result

static func legacy_rows(slot:int)->Array[Rect2]:
	var result:Array[Rect2]=[]
	var center:=rib_center(slot);var direction:=longitudinal(slot);var normal:=transverse(slot)
	var length:=(RIB_LENGTH-LEGACY_GAP)*.5
	for side:float in [-1.0,1.0]:
		for end:float in [-1.0,1.0]:
			var at:=center+normal*(RIB_WIDTH*side)+direction*(end*(LEGACY_GAP+length)*.5)
			result.append(rect(at,length,RIB_THICKNESS,slot))
	return result

# Six hinges per bank, committed once and reconstructed from the same
# pattern by damage, warnings, raised terrain and guest presentation.
static func socket(slot:int,tooth:int,pattern:int)->Vector3:
	var column:=tooth%6
	var offset:float
	if pattern==0:
		offset=lerpf(LEGACY_GAP*.5+BASE_HALF,RIB_LENGTH*.5-BASE_HALF,float(column%3)*.5)
		if column<3:offset=-offset
	else:
		# Even layouts put a column on the centerline, alternating flanks.
		# Others slide both banks together by a fraction of one pitch so
		# the space between tapered tips cannot become a fixed safe lane.
		var pitch:=(RIB_LENGTH*.5-BASE_HALF)/3.
		var center:=2. if pattern%4==0 else 3.
		if pattern%2==1:
			# Stride five permutes the offsets independently of the six omissions.
			center=2.+float((pattern*5)%PATTERNS)/PATTERNS
		offset=(column-center)*pitch
	return rib_center(slot)+longitudinal(slot)*offset-inward(slot,tooth)*RIB_WIDTH

static func inward(slot:int,tooth:int)->Vector3:return transverse(slot)*(1. if tooth<6 else -1.)
# Interpolate the actual straight edges between successive mesh rings.
static func half_width(t:float)->float:
	var section:=minf(t*SECTIONS,SECTIONS-1.)
	var a:=floorf(section)/SECTIONS
	var b:=a+1./SECTIONS
	return lerpf(BASE_HALF,TIP_HALF,lerpf(a*a,b*b,(t-a)*SECTIONS))
static func along(t:float)->float:return lerpf(-RIB_THICKNESS*.5,RIB_WIDTH,t)

static func bases(slot:int,pattern:int)->Array[Rect2]:
	if pattern==0:return legacy_rows(slot)
	var result:Array[Rect2]=[]
	for tooth in TEETH:
		if enabled(pattern,tooth):result.append(rect(socket(slot,tooth,pattern),BASE_HALF*2.,RIB_THICKNESS,slot))
	return result

static func ribs(mask:int)->Array[Rect2]:
	var result:Array[Rect2]=[]
	for slot in RIB_COUNT:
		if mask&(1<<slot):result.append_array(bases(slot,pattern_at(mask,slot)))
	return result

static func blocked(mask:int,at:Vector3,clearance:float)->bool:
	var point:=Vector2(at.x,at.z)
	for row in ribs(mask):
		if row.grow(clearance).has_point(point):return true
	return false

static func rib_hit(slot:int,pattern:int,at:Vector3,margin:=0.0)->bool:
	var low:=along(0.);var high:=along(1.)
	for tooth in TEETH:
		if not enabled(pattern,tooth):continue
		var offset:=at-socket(slot,tooth,pattern)
		var depth:=offset.dot(inward(slot,tooth))
		if depth<low-margin-.00001 or depth>high+margin+.00001:continue
		var t:=clampf((depth-margin-low)/(high-low),0.,1.)
		if absf(offset.dot(longitudinal(slot)))<=half_width(t)+margin+.00001:return true
	return false

static func rake(origin:Vector3,face:Vector3)->Dictionary:
	return {"from":origin,"face":face,"radius":RAKE_RADIUS,"inner":0.0,"span":RAKE_SPAN}

static func pack(at:Vector3)->Array:return [at.x,0,at.z]
