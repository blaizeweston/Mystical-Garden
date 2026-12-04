extends RefCounted
## One captured polyline is shared by the warning, advancing contact,
## settled hazard and retracting decoration. It does not move the caster.
const SAMPLES:=12
const EPS:=.0001
const PATTERNS:=["straight","arc","wave"]
const PULSE_MS:=1000

static func points(origin:Vector2,aim:Vector2,pattern:int,length_m:float,flip:bool)->PackedVector2Array:
	var result:=PackedVector2Array()
	if pattern<0 or pattern>=PATTERNS.size() or not origin.is_finite() or not aim.is_finite() or origin.distance_to(aim)<.05:return result
	var forward:=(aim-origin).normalized()
	var side:=Vector2(-forward.y,forward.x)*(-1.0 if flip else 1.0)
	for i in SAMPLES+1:
		var t:=float(i)/SAMPLES
		var offset:=0.0
		if pattern==1:offset=length_m*.36*(1.0-cos(t*PI*.5))
		if pattern==2:offset=length_m*.20*sin(t*TAU)
		result.append(origin+forward*(length_m*t)+side*offset)
	return result

static func length(points_:PackedVector2Array)->float:
	var distance:=0.0
	for i in range(1,points_.size()):distance+=points_[i-1].distance_to(points_[i])
	return distance

static func valid_path(path:PackedVector2Array,origin:Vector2,aim:Vector2,pattern:int,length_m:float,flip:bool)->bool:
	var expected:=points(origin,aim,pattern,length_m,flip)
	if path.size()!=SAMPLES+1 or expected.size()!=path.size():return false
	for i in path.size():
		if not path[i].is_finite() or path[i].distance_to(expected[i])>EPS:return false
	return true

static func fits(path:PackedVector2Array,width:float,test:Callable)->bool:
	for i in range(1,path.size()):
		if not test.call(path[i-1],path[i],width):return false
	return path.size()==SAMPLES+1

## Return the actual sampled polyline between two distances on the path.
static func slice(path:PackedVector2Array,first:float,last:float)->PackedVector2Array:
	var result:=PackedVector2Array()
	if last<first or path.size()<2:return result
	var walked:=0.0
	for i in range(1,path.size()):
		var a:=path[i-1];var b:=path[i];var span:=a.distance_to(b)
		if span<=EPS:continue
		var lo:=maxf(first,walked);var hi:=minf(last,walked+span)
		if hi>=lo:
			var start:=a.lerp(b,clampf((lo-walked)/span,0,1))
			var finish:=a.lerp(b,clampf((hi-walked)/span,0,1))
			if result.is_empty() or result[-1].distance_to(start)>EPS:result.append(start)
			if result[-1].distance_to(finish)>EPS:result.append(finish)
		walked+=span
		if walked>=last:break
	return result

## The sampled front sweeps the newly advanced connected capsule only.
## The settled phase uses the full path, and retraction is non-damaging.
static func contact(path:PackedVector2Array,first:float,last:float,at:Vector2,width:float,clear:Callable)->Vector2:
	var band:=slice(path,first,last)
	var result:=Vector2.INF;var best:=width+EPS
	for i in range(1,band.size()):
		var hit:=Geometry2D.get_closest_point_to_segment(at,band[i-1],band[i])
		if at.distance_to(hit)<=best and clear.call(hit,at):
			best=at.distance_to(hit);result=hit
	return result

static func total_ms(config:Dictionary)->int:
	return int(config.advance_ms)+int(config.settled_ms)+int(config.retract_ms)

static func phase(elapsed:float,config:Dictionary)->int:
	if elapsed<float(config.advance_ms):return 1
	if elapsed<float(config.advance_ms+config.settled_ms):return 2
	if elapsed<float(total_ms(config)):return 3
	return 4

static func visible_length(path:PackedVector2Array,elapsed:float,config:Dictionary)->float:
	var full:=length(path)
	match phase(elapsed,config):
		1:return full*clampf(elapsed/float(config.advance_ms),0,1)
		2:return full
		3:return full*(1.0-clampf((elapsed-float(config.advance_ms+config.settled_ms))/float(config.retract_ms),0,1))
	return 0.0

static func next_front(state:Dictionary,elapsed:float,config:Dictionary)->float:
	return maxf(float(state.front),length(state.path)*clampf(elapsed/float(config.advance_ms),0,1))

static func pulse_due(state:Dictionary,elapsed:float,config:Dictionary)->int:
	if phase(elapsed,config)!=2:return int(state.pulse)
	return maxi(int(state.pulse),floori((elapsed-float(config.advance_ms))/PULSE_MS))

static func begin(path:PackedVector2Array)->Dictionary:
	return {"path":path.duplicate(),"front":0.0,"pulse":0,"contacts":[],"pending":[]}

static func queue(state:Dictionary,life:int,stage:int,point:Vector2)->void:
	if stage==0 and state.contacts.has(life):return
	if state.pending.any(func(row):return int(row.life)==life and int(row.stage)==stage):return
	state.pending.append({"life":life,"stage":stage,"point":point})

static func claim(state:Dictionary)->void:
	if state.pending.is_empty():return
	var row:Dictionary=state.pending.pop_front()
	if row.stage==0:state.contacts.append(int(row.life))

static func valid(state:Dictionary,config:Dictionary)->bool:
	if state.size()!=5 or not state.get("path") is PackedVector2Array or state.path.size()!=SAMPLES+1 or not state.get("front") is float or not is_finite(state.front) or state.front<0 or state.front>length(state.path)+EPS:return false
	if not state.get("pulse") is int or state.pulse<0 or state.pulse>ceili(float(config.settled_ms)/PULSE_MS):return false
	if not state.get("contacts") is Array or not state.get("pending") is Array or state.pending.size()>4 or state.contacts.size()>4*(ceili(float(config.advance_ms)/16.0)+1):return false
	var seen:Dictionary={}
	for life in state.contacts:
		if not life is int or life<0 or seen.has(life):return false
		seen[life]=true
	var queued:Dictionary={}
	for row in state.pending:
		if not row is Dictionary or row.size()!=3 or not row.get("life") is int or row.life<0 or not row.get("stage") is int or row.stage not in [0,1] or not row.get("point") is Vector2 or not row.point.is_finite():return false
		if queued.has(row.life) or (row.stage==0 and seen.has(row.life)):return false
		if row.stage==1 and state.pulse<=0:return false
		var last:=float(state.front) if row.stage==0 else length(state.path)
		if not contact(state.path,0.0,last,row.point,.002,func(_a:Vector2,_b:Vector2):return true).is_finite():return false
		queued[row.life]=true
	return true
