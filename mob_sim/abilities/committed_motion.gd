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

static func make_state(release:Release,distance:float,travel_ticks:int,radius:float,brake_ticks:int,damage:float,source:Dictionary)->Dictionary:
	return {"ability":release.ability,"attack":release.attack,"origin":release.origin,"aim":release.aim,"end":release.landing,
		"point":release.origin,"stride":distance/float(travel_ticks),"radius":radius,"brake_ticks":brake_ticks,"brake_left":-1,
		"damage":damage,"contacts":[],"pending":[],"stop_after":false,"source":source.duplicate(true)}

static func remaining(state:Dictionary)->int:
	if int(state.brake_left)>=0:return int(state.brake_left)
	var travel:=0 if bool(state.stop_after) else ceili(Vector2(state.point).distance_to(state.end)/float(state.stride))
	return travel+int(state.brake_ticks)+(1 if not state.pending.is_empty() else 0)
