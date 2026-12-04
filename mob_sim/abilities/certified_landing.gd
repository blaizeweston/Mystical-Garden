extends RefCounted
## A discrete committed landing may have an animated travel tell. It is not
## a damaging lane and may never land short or retarget after commitment.
const EPS:=.05

static func valid(origin:Vector2,aim:Vector2,landing:Vector2,actual:Vector2,allowed:bool,clear:Callable)->bool:
	return allowed and origin.is_finite() and aim.is_finite() and landing.is_finite() and actual.is_finite() \
		and origin.distance_to(actual)<EPS and landing.distance_to(aim)<EPS and landing.distance_to(origin)>=.1 \
		and bool(clear.call(actual,landing))
