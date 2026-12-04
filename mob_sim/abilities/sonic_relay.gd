extends RefCounted
## A real nearby ally can carry an already warned sonic path. The direct
## sector remains independent if that exact ally leaves its marked cell.
const ALIGN:=.55
const CELL:=.45
const MIN_TURN:=.36
const MAX_TURN:=2.35

static func choose(origin:Vector2,target:Vector2,radius:float,extension:float,allow_turn:bool,candidates:Array,clear:Callable)->Dictionary:
	var direction:=(target-origin).normalized()
	if direction.is_zero_approx():return {}
	var best:Dictionary={};var best_score:=-INF
	for ally in candidates:
		var point:Vector2=ally.point
		if not point.is_finite() or int(ally.token)<=0 or not clear.call(origin,point):continue
		var delta:=point-origin
		if delta.length()<.6 or delta.length()>radius:continue
		if allow_turn:
			var next:Vector2=target-point
			var turn:=absf(delta.normalized().angle_to(next.normalized()))
			if next.length()>.25 and next.length()<=extension and turn>=MIN_TURN and turn<=MAX_TURN and clear.call(point,target):
				return {"slot":int(ally.slot),"token":int(ally.token),"point":point,"facing":next.normalized(),"mode":"bend","target":target}
		var along:=delta.dot(direction)
		if along<maxf(.6,radius-extension+.15) or absf(delta.cross(direction))>ALIGN:continue
		if along>best_score:
			best_score=along
			best={"slot":int(ally.slot),"token":int(ally.token),"point":point,"facing":direction,"mode":"straight","target":target}
	return best

static func valid(relay:Dictionary,origin:Vector2,aim:Vector2,radius:float,extension:float)->bool:
	if relay.is_empty():return true
	if relay.size()!=6 or not relay.get("mode") is String or not relay.get("slot") is int or relay.slot<0 or not relay.get("token") is int or relay.token<=0 or not relay.get("point") is Vector2 or not relay.point.is_finite() or not relay.get("facing") is Vector2 or not relay.facing.is_finite() or not is_equal_approx(relay.facing.length(),1.0) or not relay.get("target") is Vector2 or not relay.target.is_finite():return false
	var delta:Vector2=relay.point-origin
	var direction:Vector2=(aim-origin).normalized()
	if delta.length()<.6 or delta.length()>radius+.001:return false
	if relay.mode=="straight":
		return aim.is_equal_approx(relay.target) and relay.facing.is_equal_approx(direction) and delta.dot(direction)>=maxf(.6,radius-extension+.15)-.001 and absf(delta.cross(direction))<=ALIGN+.001
	if relay.mode=="bend":
		var next:Vector2=relay.target-relay.point
		var turn:=absf(delta.normalized().angle_to(relay.facing))
		return aim.is_equal_approx(relay.point) and next.length()>.25 and next.length()<=extension+.001 and next.normalized().is_equal_approx(relay.facing) and turn>=MIN_TURN-.001 and turn<=MAX_TURN+.001
	return false

static func current(relay:Dictionary,origin:Vector2,token:int,position:Vector2,clear:Callable)->bool:
	return not relay.is_empty() and token==int(relay.token) and position.is_finite() and position.distance_to(relay.point)<=CELL and clear.call(origin,position) and clear.call(origin,relay.point)
