extends RefCounted
## Pure swept annulus and bounded recipient receipts for a two-part impact.
## The center is evaluated once at release; the moving band never fills it
## and may not replay a recipient already claimed by either part.
const Enums=preload("res://mob_sim/definitions/definition_enums.gd")

static func effect_index(tables:RefCounted,row:int)->int:
	for i in tables.row_effect_count[row]:
		var effect:int=tables.row_effect_start[row]+i
		if tables.effect_kind[effect]==Enums.Effect.WAVE:return effect
	return -1

static func begin(inner:float,outer:float)->Dictionary:
	return {"inner":inner,"outer":outer,"front":inner,"contacts":[],"pending":[]}

static func valid(state:Dictionary,inner:float,outer:float)->bool:
	if state.size()!=5 or not state.has_all(["inner","outer","front","contacts","pending"]):return false
	for key in ["inner","outer","front"]:
		if not (state[key] is int or state[key] is float) or not is_finite(float(state[key])):return false
	if not is_equal_approx(float(state.inner),inner) or not is_equal_approx(float(state.outer),outer) or state.front<state.inner or state.front>state.outer:return false
	if not state.contacts is Array or not state.pending is Array:return false
	var seen:Dictionary={}
	for life in state.contacts:
		if not life is int or life<0 or seen.has(life):return false
		seen[life]=true
	for contact in state.pending:
		if not contact is Dictionary or contact.size()!=2 or not contact.get("life") is int or contact.life<0 or not contact.get("heavy") is bool or seen.has(contact.life):return false
		seen[contact.life]=true
	return true

static func next_front(state:Dictionary,fraction:float)->float:
	return maxf(float(state.front),lerpf(float(state.inner),float(state.outer),clampf(fraction,0.0,1.0)))

static func is_new(state:Dictionary,life:int)->bool:
	return not state.contacts.has(life) and not state.pending.any(func(row):return int(row.life)==life)

static func queue(state:Dictionary,life:int,heavy:bool)->void:
	if is_new(state,life):state.pending.append({"life":life,"heavy":heavy})

static func claim(state:Dictionary)->void:
	if state.pending.is_empty():return
	var contact:Dictionary=state.pending.pop_front()
	state.contacts.append(int(contact.life))

static func intersects(state:Dictionary,center:Vector2,point:Vector2,next:float)->bool:
	var distance:=center.distance_to(point)
	# Strict lower bound: center and already swept ground are not a new hit.
	return distance>float(state.inner) and distance>float(state.front) and distance<=next
