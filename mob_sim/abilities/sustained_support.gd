extends RefCounted
## The shared value-only membership rule for an escort-dependent, non-damaging
## field. No timer grants, HP effects, navigation or persistent state.
const Catalog=preload("res://enemy_catalog.gd")
const Balance=preload("res://game_balance.gd")
enum Strain { MOVEMENT, RECOVERY, SLOW }
const STRAIN_COUNT:=3
const RECOVERY_SCALE:=.82
const LABELS:=["Movement pollen","Recovery pollen","Slowing pollen"]
const COLORS:=["#95e0a1","#f2c473","#b5b6ff"]

static func valid_strain(value:Variant)->bool:
	return value is int and value>=0 and value<STRAIN_COUNT

static func strain_for(token:int)->int:return posmod(token-1,STRAIN_COUNT)

static func covers(field:Dictionary,point:Vector2,clear:Callable)->bool:
	var radius:=float(field.radius)+.001
	return Vector2(field.point).distance_squared_to(point)<=radius*radius and (Vector2(field.point).is_equal_approx(point) or clear.call(field.point,point))

## Every eligible living fighter can activate the field. When none is in
## range, prefer the brain's valid ally intent; otherwise seek the nearest.
## An empty escort set leaves the flower unrooted, with no invented attack.
static func project(sources:Array,fighters:Array,clear:Callable,enabled:=true)->Dictionary:
	var fields:Array=[]
	var goals:Dictionary={}
	for source:Dictionary in sources:
		var nearest:=Vector2.INF
		var nearest_distance:=INF
		var preferred:=Vector2.INF
		var active:=false
		for fighter:Dictionary in fighters:
			var point:Vector2=fighter.point
			var distance:=Vector2(source.point).distance_squared_to(point)
			if distance<nearest_distance:
				nearest_distance=distance;nearest=point
			if fighter.key==source.get("preferred",-999):preferred=point
			if enabled and covers(source,point,clear):active=true
		if active:fields.append(source)
		goals[source.key]=preferred if preferred.is_finite() else nearest
	return {"fields":fields,"goals":goals}

static func contains(fields:Array,point:Vector2,strain:int,clear:Callable)->bool:
	for field:Dictionary in fields:
		if int(field.strain)==strain and covers(field,point,clear):return true
	return false

static func coverage_mask(fields:Array,point:Vector2,clear:Callable)->int:
	var mask:=0
	for field:Dictionary in fields:
		var bit:=1<<int(field.strain)
		if mask&bit==0 and covers(field,point,clear):mask|=bit
	return mask

static func movement_scale(fields:Array,point:Vector2,clear:Callable)->float:
	return Catalog.HASTE_SPEED_SCALE if contains(fields,point,Strain.MOVEMENT,clear) else 1.0

static func recovery_scale(fields:Array,point:Vector2,clear:Callable)->float:
	return RECOVERY_SCALE if contains(fields,point,Strain.RECOVERY,clear) else 1.0

static func player_scale(fields:Array,point:Vector2,clear:Callable)->float:
	return float(Balance.values.combat.player_slow_movement_scale) if contains(fields,point,Strain.SLOW,clear) else 1.0
