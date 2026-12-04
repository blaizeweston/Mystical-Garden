extends RefCounted
## Authored, certified routes. Every water and crossing polygon is consumed by
## the ordinary Surface, Navigation and terrain renderer; no decorative collision.
const Rules=preload("res://drowned_moves.gd")
const Shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Grid=preload("res://assets/terrain_m02/hex_grid.gd")
const Biomes=preload("res://assets/terrain_m02/wilds_biome.gd")
const SPACING:=1.75
const GRID_RADIUS:=14

static func rectangle(id:String,kind:String,rect:Rect2)->Dictionary:
	return Shape.shape(id,kind,PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]))

static func circle(radius:float)->PackedVector2Array:
	var points:=PackedVector2Array()
	for i in 64:points.append(Vector2.from_angle(i*TAU/64.0)*radius)
	return points

static func shore(side:float)->PackedVector2Array:
	var points:=PackedVector2Array()
	for i in 45:
		var z:=lerpf(-Rules.ARENA_RADIUS-1.0,Rules.ARENA_RADIUS+1.0,float(i)/44.0)
		points.append(Vector2(side*Rules.water_width(z),z))
	return points

static func build(phase:int,seed_value:int,floor_number:int)->Dictionary:
	var arena:=Shape.shape("basin","playable",circle(Rules.ARENA_RADIUS))
	var water:Array=[]
	var decks:Array=[]
	if Rules.final_basin(phase):
		# The circular query is analytical; the same radius has a 64-point
		# rendering contour (sub-centimetre chord error).
		var lake:=Shape.disk("collapsed_basin","water",Vector2.ZERO,Rules.INNER_WATER_RADIUS)
		lake.outline=circle(Rules.INNER_WATER_RADIUS);water.append(lake)
	else:
		var channel_outline:=shore(-1.0);var right:=shore(1.0);right.reverse();channel_outline.append_array(right)
		# The channel reaches the outer wall: the two bank routes are linked
		# only by the authored causeways, not an invisible grassy shortcut.
		for part in Geometry2D.intersect_polygons(arena.outline,channel_outline):
			water.append(Shape.shape("channel","water",part))
		for slot in 2:
			if slot==0 and phase==Rules.FLOODED:continue
			decks.append(rectangle("basin_crossing_%d"%slot,"crossing",Rules.crossing(slot)))
	var entry:=Vector2(-Rules.BANK_X-1.0 if Rules.final_basin(phase) else -3.15,Rules.CROSSING_Z[0])
	# Permanent interaction anchors stay on outer dry banks throughout.
	# Only the arrival position moves away from the newly collapsed lake.
	var exit_bank:=Vector2(-Rules.BANK_X-1.0,Rules.CROSSING_Z[0])
	var finish:=Vector2(Rules.BANK_X+1.0,Rules.CROSSING_Z[1])
	var nodes:Dictionary={"arrival":entry,"exit_gate":finish,"leader":Vector2(-Rules.BANK_X-1.0,0),"graft":Vector2(Rules.BANK_X+1.0,0),"cache":Vector2(Rules.BANK_X+1.0,-5.4)}
	var rooms:Array=["leader","graft","cache"]
	var links:Array=[]
	if not Rules.final_basin(phase):nodes["extraction"]=exit_bank;rooms.append("extraction")
	if Rules.final_basin(phase):
		for slot in 16:
			var id:="spawn_%d"%slot
			nodes[id]=Vector2.from_angle(slot*TAU/16.0)*9.5
			rooms.append(id)
			links.append([id,"spawn_%d"%((slot+1)%16)])
		for slot in 8:
			var id:="outer_%d"%slot;nodes[id]=Vector2.from_angle(slot*TAU/8.0)*13.6;rooms.append(id)
			links.append([id,"spawn_%d"%(slot*2)])
		for id in ["arrival","exit_gate","leader","graft","cache"]:
			var point:Vector2=nodes[id];var nearest:=posmod(roundi(fposmod(point.angle(),TAU)*16.0/TAU),16)
			links.append([id,"spawn_%d"%nearest])
	else:
		for side:float in [-1.0,1.0]:
			for index in 5:
				var id:="spawn_%d_%d"%[int(side),index]
				nodes[id]=Vector2(side*Rules.BANK_X,[-10.0,-5.4,0.0,5.4,10.0][index])
				rooms.append(id)
				if index>0:links.append(["spawn_%d_%d"%[int(side),index-1],id])
			for index in 3:
				var id:="outer_%d_%d"%[int(side),index];nodes[id]=Vector2(side*12.25,[-8.0,0.0,8.0][index]);rooms.append(id)
				links.append([id,"spawn_%d_%d"%[int(side),index*2]])
		links.append_array([["arrival","spawn_-1_1"],["extraction","spawn_-1_1"],["exit_gate","spawn_1_3"],["leader","spawn_-1_2"],["graft","spawn_1_2"],["cache","spawn_1_1"],["spawn_-1_3","spawn_1_3"]])
		if phase==Rules.OPENING:links.append(["spawn_-1_1","spawn_1_1"])
	# The existing perimeter renderer uses sectional rims. Local bounds also
	# avoid testing the entire 128-segment ring for every walking sample.
	var rims:Array=[]
	for section in 8:
		var inner:=PackedVector2Array();var outer:=PackedVector2Array()
		for j in range(section*8,section*8+9):
			var point:Vector2=arena.outline[j%64]
			inner.append(point);outer.append(point+point.normalized()*3.0)
		var rim_outline:=inner.duplicate();var reversed:=outer.duplicate();reversed.reverse();rim_outline.append_array(reversed)
		var rim:=Shape.shape("basin_perimeter_%d"%section,"rim",rim_outline)
		rim.merge({"family":1,"inner":inner,"outer":outer,"wet":false,"start":section*8});rims.append(rim)
	var layout:Dictionary={"seed":seed_value,"spacing":SPACING,"grid_radius":GRID_RADIUS,"masses":[],"rocks":[],"plants":[],"water":water,"crossings":decks,"paths":[],"path_joins":[],"solid_shapes":[],"clearings":[],"ground_clearings":[arena],"boundary":{"playable":arena,"rim":rims,"water":water,"exterior_props":[]},"trail_network":{"nodes":nodes,"edges":[]},"combat_rooms":rooms,"layout_kind":"drowned_basin","drowned_phase":phase}
	var cells:Dictionary={}
	for cell in Grid.disk(GRID_RADIUS):cells[cell]=&"soil"
	# Explicit bank/causeway links replace the duplicate all-pairs travel
	# search. Navigation certifies each edge via the same ordinary surface.
	for index in links.size():
		var link:Array=links[index];var edge_id:="basin_%d"%index
		layout.paths.append(Shape.ribbon(edge_id,"trail",PackedVector2Array([nodes[link[0]],nodes[link[1]]]),PackedFloat32Array([.82,.82])))
		layout.trail_network.edges.append({"id":edge_id,"from":link[0],"to":link[1],"width":.82})
	return {"cells":cells,"substrate":cells.duplicate(),"layout":layout,"climate":Biomes.climate(floor_number,Biomes.WINDOWS),"landmarks":{"entry":entry,"extraction":exit_bank,"advance":finish,"leader":nodes.leader,"graft":nodes.graft,"cache":nodes.cache},"ribs":[]}
