extends RefCounted
## Build fixture positions on the existing accepted escape route, not a
## substitute route or a fabricated controller decision.
const Clock=preload("res://combat_clock.gd")

static func lane(game:Node,carrier:Dictionary) -> Dictionary:
	var state:Dictionary=carrier.get("escape",{})
	if state.is_empty():return {}
	var at:Vector3=carrier.pos
	var path:PackedVector3Array=state.path
	var index:int=state.step
	while index<path.size()-1 and at.distance_to(path[index])<=.04:index+=1
	var leg:Vector3=path[index]-at
	leg.y=0
	if leg.length()<.1:return {}
	var forward:=leg.normalized()
	for distance in [.70,.55,.40]:
		var point:Vector3=at+forward*minf(distance,leg.length()*.8)
		if not game.battlefield.occupied(point,.35) and game.battlefield.clear_line(at,point):
			return {"from":at,"forward":forward,"point":point}
	return {}

static func lock_rake(carrier:Dictionary,step:Callable) -> bool:
	for _i in 300:
		if int(carrier.windup)>Clock.now():
			return carrier.get("attack",{}).get("framework_release",{}).get("ability","")=="graft_thief_slash"
		step.call()
	return false
