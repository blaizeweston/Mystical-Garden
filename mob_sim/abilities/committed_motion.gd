extends RefCounted
## Shared value-only committed ground motion. The simulation and live port
## supply their established terrain and contact admission, never a new aim.
const Release = preload("res://mob_sim/mob_release.gd")
const MIN_PATH := .25
const EPSILON := .002

static func endpoint(origin:Vector2,aim:Vector2,distance:float,travel:Callable)->Vector2:
	var facing:=(aim-origin).normalized()
	return origin if facing.is_zero_approx() else travel.call(origin,origin+facing*distance)

static func valid_path(origin:Vector2,aim:Vector2,finish:Vector2,distance:float)->bool:
	if not origin.is_finite() or not aim.is_finite() or not finish.is_finite():return false
	var path:=finish-origin
	return path.length()>=MIN_PATH and path.length()<=distance+EPSILON and path.normalized().dot((aim-origin).normalized())>.9999

## The warning's capsule is the union of these accepted step disks. Return
## the nearest point for real sight and directional guard resolution.
static func contact(from:Vector2,to:Vector2,point:Vector2,radius:float,clear:Callable)->Vector2:
	var nearest:=Geometry2D.get_closest_point_to_segment(point,from,to)
	if point.distance_to(nearest)>radius:return Vector2.INF
	return nearest if point.is_equal_approx(nearest) or clear.call(nearest,point) else Vector2.INF

static func make_state(release:Release,distance:float,travel_ticks:int,radius:float,brake_ticks:int,damage:float,source:Dictionary,front_depth:=0.0,trail_slow:=1.0)->Dictionary:
	var result:={"ability":release.ability,"attack":release.attack,"origin":release.origin,"aim":release.aim,"end":release.landing,
		"point":release.origin,"stride":distance/float(travel_ticks),"radius":radius,"brake_ticks":brake_ticks,"brake_left":-1,
		"damage":damage,"contacts":[],"pending":[],"stop_after":false,"source":source.duplicate(true)}
	if front_depth>0.0:
		result.front_depth=front_depth+Release.CONTACT_PADDING
		result.trail_slow=trail_slow
		result.trail_cancelled=false
	return result


## The leading contact is a shallow swept band across the locked heading.
## Its lateral half-width includes the same existing player contact padding
## as the round roll. A player entering the body behind is not a new hit.
static func motion_contact(state:Dictionary,from:Vector2,to:Vector2,point:Vector2,clear:Callable)->Vector2:
	var depth:=float(state.get("front_depth",0.0))
	if depth<=0.0:return contact(from,to,point,state.radius,clear)
	var forward:Vector2=(state.aim-state.origin).normalized()
	return Release.front_contact(from,to,forward,point,float(state.radius),depth,clear)


## Value-only trailing geometry from actual accepted travel, not the warning
## or untraveled lane. During genuine stationary recovery the rear gathers
## toward the settled front. No field exists before launch or after cleanup.
static func trail_geometry(state:Dictionary)->Dictionary:
	if not state.has("front_depth") or bool(state.get("trail_cancelled",true)):return {}
	var from:Vector2=state.origin
	var point:Vector2=state.point
	var forward:Vector2=(state.aim-from).normalized()
	if int(state.brake_left)>=0:
		from=from.lerp(point,1.0-clampf(float(state.brake_left)/maxi(1,int(state.brake_ticks)),0.0,1.0))
	var to:=point-forward*float(state.front_depth)
	if (to-from).dot(forward)<=EPSILON:return {}
	return {"from":from,"to":to,"width":float(state.radius),"slow":float(state.trail_slow)}


static func trail_scale(state:Dictionary,point:Vector2,clear:Callable)->float:
	var body:=trail_geometry(state)
	if body.is_empty():return 1.0
	var from:Vector2=body.from
	var to:Vector2=body.to
	var span:=to-from
	var forward:=span.normalized()
	var along:float=(point-from).dot(forward)
	if along<0.0 or along>span.length():return 1.0
	var nearest:=from+forward*along
	if nearest.distance_to(point)>float(body.width) or (not nearest.is_equal_approx(point) and not clear.call(nearest,point)):return 1.0
	return float(body.slow)


## No unsupported stretched region across a knockback or other admitted
## displacement. The ordinary committed action still enters its recovery.
static func cancel_trail(state:Dictionary)->void:
	if state.has("front_depth"):state.trail_cancelled=true

static func remaining(state:Dictionary)->int:
	if int(state.brake_left)>=0:return int(state.brake_left)
	var travel:=0 if bool(state.stop_after) else ceili(Vector2(state.point).distance_to(state.end)/float(state.stride))
	return travel+int(state.brake_ticks)+(1 if not state.pending.is_empty() else 0)
