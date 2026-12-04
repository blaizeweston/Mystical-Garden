extends RefCounted
## Shared per-life health receipts and accepted-travel cadence. Only the
## owning executor admits actual patch geometry and damage.
const MAX_STEP:=.75

static func reached(thresholds:PackedFloat32Array,old:int,hp:float,maximum:float)->int:
	if maximum<=0 or hp<=0:return old
	var count:=0
	for threshold in thresholds:
		if hp/maximum<=threshold:count+=1
	return maxi(old,count)

static func fresh()->Dictionary:
	return {"reached":0,"spent":0,"distance":0.0}

static func valid(config:Dictionary,state:Variant)->bool:
	if not state is Dictionary or state.size()!=3:return false
	if not state.get("reached") is int or not state.get("spent") is int or not state.get("distance") is float:return false
	return state.spent>=0 and state.spent<=state.reached and state.reached<=config.thresholds.size() and is_finite(state.distance) and state.distance>=0 and state.distance<float(config.spacing)

## Travel samples from the admitted ordinary movement segment only. A
## discontinuous reposition is never the distance of a heavy step.
static func advance(from:Vector2,to:Vector2,carry:float,spacing:float)->Dictionary:
	var distance:=from.distance_to(to)
	var points:=PackedVector2Array()
	if not is_finite(distance) or distance<=.00001 or distance>MAX_STEP:return {"distance":carry,"points":points}
	var due:=spacing-carry
	while due<=distance:
		points.append(from.lerp(to,due/distance));due+=spacing
	return {"distance":fposmod(carry+distance,spacing),"points":points}
