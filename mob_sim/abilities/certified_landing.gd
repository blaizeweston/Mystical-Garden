extends RefCounted
## A discrete committed landing may have an animated travel tell. It is not
## a damaging lane and may never land short or retarget after commitment.
const EPS:=.05
const Release=preload("res://mob_sim/mob_release.gd")

static func valid(origin:Vector2,aim:Vector2,landing:Vector2,actual:Vector2,allowed:bool,clear:Callable)->bool:
	return allowed and origin.is_finite() and aim.is_finite() and landing.is_finite() and actual.is_finite() \
		and origin.distance_to(actual)<EPS and landing.distance_to(aim)<EPS and landing.distance_to(origin)>=.1 \
		and bool(clear.call(actual,landing))

## The eight-lobe shape is authored once. A stationary ring uses a fixed
## axis because facing does not determine the recipients of this self action.
static func ring_fits(tables:RefCounted,row:int,at:Vector2,world:RefCounted,clear:Callable)->bool:
	var ring:=Release.new()
	ring.row=row;ring.origin=at;ring.landing=at;ring.aim=at+Vector2.RIGHT
	ring.build(tables,world,0.0,false,false)
	if ring.points.size()!=int(tables.row_area_count[row]):return false
	for point in ring.points:
		if not bool(clear.call(at,point,float(tables.row_spot_radius[row]))):return false
	return true

## Prefer the intended mark. If its grounded ring would be obstructed,
## test nearby points within the same admitted reach, before warning.
static func choose(origin:Vector2,aim:Vector2,min_reach:float,max_reach:float,clear:Callable)->Vector2:
	var initial:=origin.distance_to(aim)
	if initial>=min_reach-EPS and initial<=max_reach+EPS and bool(clear.call(origin,aim)):return aim
	for radius in [.45,.9,1.2]:
		for i in 8:
			var point:=aim+Vector2.from_angle(i*TAU/8.0)*float(radius)
			var distance:=origin.distance_to(point)
			if distance>=min_reach and distance<=max_reach and bool(clear.call(origin,point)):return point
	return Vector2.INF

static func grounded(stationary:bool,step:int,until:int,tick:int)->bool:
	return stationary and (step==1 or tick<until)
