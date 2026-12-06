extends RefCounted
## A planted, directional projectile screen. This is a value on the existing
## enemy generation, not a second damageable entity or damage pool.

const OFFSET := .70
const HALF_WIDTH := 1.35
const THICKNESS := .11
const BREAK_FRACTION := .35
const RECOVERY_MS := 1450
const SOURCE_DRIFT_LIMIT := .05
const Geometry = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")

static func begin(direction:Vector2, maximum:float) -> Dictionary:
	if direction.length_squared()<.0001 or maximum<=0.0:return {}
	var capacity:=maxf(1.0,ceilf(maximum*BREAK_FRACTION))
	return {"direction":direction.normalized(),"capacity":capacity,"remaining":capacity}

static func valid(state:Dictionary, maximum:float) -> bool:
	if state.is_empty():return true
	if not is_finite(maximum) or maximum<=0.0:return false
	if state.size()!=3 or not state.get("direction") is Vector2:return false
	var direction:Vector2=state.direction
	if not direction.is_finite() or not is_equal_approx(direction.length(),1.0):return false
	for key in ["capacity","remaining"]:
		if not (state.get(key) is float or state.get(key) is int) or not is_finite(float(state[key])):return false
	return is_equal_approx(float(state.capacity),maxf(1.0,ceilf(maximum*BREAK_FRACTION))) and state.remaining>0.0 and state.remaining<=state.capacity

static func source_aligned(locked:Vector2,current:Vector2)->bool:
	return locked.distance_to(current)<=SOURCE_DRIFT_LIMIT

## Consume only actually applied HP loss. The screen never reduces damage.
static func consume(state:Dictionary, applied:float) -> Dictionary:
	if state.is_empty() or applied<=0.0:return state
	var remaining:=float(state.remaining)-applied
	return {} if remaining<=0.0 else {"direction":state.direction,"capacity":state.capacity,"remaining":remaining}

static func endpoints(position:Vector2,direction:Vector2)->PackedVector2Array:
	var center:=position+direction*OFFSET
	var side:=Vector2(-direction.y,direction.x)*HALF_WIDTH
	return PackedVector2Array([center-side,center+side])

static func entry(state:Dictionary,position:Vector2,from:Vector2,to:Vector2,radius:float)->float:
	if state.is_empty():return INF
	var ends:=endpoints(position,state.direction)
	return Geometry.edge_entry(from,to,ends[0],ends[1],THICKNESS+maxf(0.0,radius))

static func xz(point:Vector3)->Vector2:
	return Vector2(point.x,point.z)

## Dynamic screen contacts are merged into the ordinary swept projectile
## order; static world cover is clipped by that projectile's existing owner.
static func world_contacts(game:Node,from:Vector3,to:Vector3,radius:float)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for slot in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(slot):continue
		var actor:Dictionary=game.encounter.combat_body(slot)
		var state:Dictionary=actor.get("framework_screen",{})
		if state.is_empty():continue
		var fraction:=entry(state,xz(actor.pos),xz(from),xz(to),radius)
		if fraction==INF:continue
		var point:=from.lerp(to,fraction)
		if game.battlefield.projectile_clear(from,point,radius):result.append({"target":slot,"fraction":fraction,"point":point,"screen":true})
	result.sort_custom(func(a,b):return a.fraction<b.fraction or (a.fraction==b.fraction and a.target<b.target))
	return result

static func current(game:Node,target:int)->bool:
	return target>=-1 and game.encounter.alive(target) and not game.encounter.combat_body(target).get("framework_screen",{}).is_empty()

## Targeted sight (not floor exploration or static terrain) is obstructed
## through the curtain, but the fern itself remains a legitimate target.
static func obscures(game:Node,from:Vector3,to:Vector3,target:int)->bool:
	for contact in world_contacts(game,from,to,0.0):
		if contact.target!=target:return true
	return false


## Existing low-frequency warning projection carries only the locked facing
## and actual active fact. The local model unfolds its own fronds.
static func hints(game:Node)->Array:
	var result:Array=[]
	for slot in range(-1,game.encounter.scout_count()):
		if not current(game,slot):continue
		var actor:Dictionary=game.encounter.combat_body(slot)
		var direction:Vector2=actor.framework_screen.direction
		var at:Vector3=actor.pos
		result.append({"id":-4800-slot,"role":"mantle_screen_pose","actor":slot,"pose":"mantle_screen","from":[at.x,0,at.z],"to":[at.x+direction.x,0,at.z+direction.y],"radius":0.0,"width":0.0,"remaining":0.0})
	return result
