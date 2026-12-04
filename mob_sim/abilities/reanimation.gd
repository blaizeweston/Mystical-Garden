extends RefCounted
## The shared rite snapshots a genuine defeated combat life, not a target
## that can be chosen again after the warning. Health cost and restored HP
## are evaluated from maximum health only; the source must survive payment.
const EPS:=.08

static func cost(maximum:float,config:Dictionary)->int:
	return maxi(1,ceili(maximum*float(config.cost_fraction)))

static func restored(maximum:float,config:Dictionary)->int:
	return maxi(1,roundi(maximum*float(config.restore_fraction)))

static func capture(origin:Vector2,node:Dictionary,maximum:float,config:Dictionary)->Dictionary:
	return {"slot":node.slot,"token":node.token,"point":node.point,"origin":origin,
		"max_hp":float(node.max_hp),"cost":cost(maximum,config),"restored":restored(float(node.max_hp),config)}

static func valid(record:Variant,origin:Vector2,maximum:float,config:Dictionary)->bool:
	if not record is Dictionary or record.size()!=7:return false
	return (record.get("slot") is int and record.slot>=0 and record.get("token") is int and record.token>0
		and record.get("origin") is Vector2 and record.origin==origin and origin.is_finite()
		and record.get("point") is Vector2 and record.point.is_finite() and record.point.distance_to(origin)<=float(config.reach)+EPS
		and (record.get("max_hp") is float or record.get("max_hp") is int) and is_finite(float(record.max_hp)) and record.max_hp>0
		and record.get("cost") is int and record.cost==cost(maximum,config)
		and record.get("restored") is int and record.restored==restored(float(record.max_hp),config))

static func matches(node:Dictionary,record:Dictionary)->bool:
	return node.slot==record.slot and node.token==record.token and Vector2(node.point).distance_to(record.point)<EPS and is_equal_approx(float(node.max_hp),float(record.max_hp))
