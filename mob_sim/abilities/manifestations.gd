extends RefCounted
## Exact value-only commitments for two real copies, swaps and links.
const MIN_SITE:=2.40
const MAX_SITE:=4.20
const SPACING:=2.55
const MAX_LINK:=7.0
const EPS:=.08

static func sites(origin:Vector2,aim:Vector2,free:Callable,clear:Callable)->PackedVector2Array:
	var result:=PackedVector2Array()
	var forward:=(aim-origin).normalized()
	if forward.is_zero_approx():forward=Vector2.RIGHT
	for radius in [3.2,4.2,2.4]:
		for i in 16:
			var at:=origin+forward.rotated((i+2)*TAU/16.0)*float(radius)
			if not free.call(at) or not clear.call(origin,at,.45):continue
			var spaced:=true
			for other in result:
				if at.distance_to(other)<SPACING:spaced=false
			if not spaced:continue
			result.append(at)
			if result.size()==2:return result
	return PackedVector2Array()

static func node_valid(value:Variant)->bool:
	return value is Dictionary and value.size()==3 and value.get("slot") is int and value.slot>=0 and value.get("token") is int and value.token>0 and value.get("point") is Vector2 and value.point.is_finite()

static func same(a:Dictionary,b:Dictionary)->bool:
	return a.slot==b.slot and a.token==b.token

static func current(node:Dictionary,nodes:Array)->bool:
	for actual in nodes:
		if same(node,actual) and Vector2(node.point).distance_to(actual.point)<=EPS:return true
	return false

static func links(nodes:Array,width:float,clear:Callable)->Array:
	var result:Array=[]
	for a in nodes:
		var best:Dictionary={};var distance:=INF
		for b in nodes:
			if same(a,b):continue
			var next:float=a.point.distance_to(b.point)
			if next<1.0 or next>MAX_LINK or next>=distance or not clear.call(a.point,b.point,width):continue
			best=b;distance=next
		if best.is_empty():continue
		if result.any(func(e):return (same(e.a,a) and same(e.b,best)) or (same(e.b,a) and same(e.a,best))):continue
		result.append({"a":a.duplicate(),"b":best.duplicate()})
		if result.size()==2:break
	return result

static func valid(record:Variant,mode:String,origin:Vector2)->bool:
	if not record is Dictionary or record.size()!=3 or not record.get("sites") is PackedVector2Array or not record.get("swaps") is Array or not record.get("links") is Array:return false
	var points:PackedVector2Array=record.sites
	if mode=="spell":
		if not record.links.is_empty() or points.size() not in [0,2] or record.swaps.size()>2 or (not points.is_empty() and not record.swaps.is_empty()):return false
		for at in points:
			if not at.is_finite() or at.distance_to(origin)<MIN_SITE-.001 or at.distance_to(origin)>MAX_SITE+.001:return false
		if points.size()==2 and points[0].distance_to(points[1])<SPACING-.001:return false
		var seen:Array=[]
		for node in record.swaps:
			if not node_valid(node) or seen.any(func(other):return same(other,node)):return false
			seen.append(node)
		return true
	if mode!="link" or not points.is_empty() or not record.swaps.is_empty() or record.links.size()<1 or record.links.size()>2:return false
	var seen_links:Array=[]
	for edge in record.links:
		if not edge is Dictionary or edge.size()!=2 or not node_valid(edge.get("a")) or not node_valid(edge.get("b")) or same(edge.a,edge.b):return false
		var length:float=edge.a.point.distance_to(edge.b.point)
		if length<1.0 or length>MAX_LINK+.001 or seen_links.any(func(e):return (same(e.a,edge.a) and same(e.b,edge.b)) or (same(e.a,edge.b) and same(e.b,edge.a))):return false
		seen_links.append(edge)
	return true
