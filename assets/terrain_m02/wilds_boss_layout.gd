extends RefCounted
## Authored combat reservations use the same surface, cover and navigation as generated Wilds.
## Boss radii, arrival/exit landmarks and Nest ribs retain their existing gameplay values.
const Shape = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Grid = preload("res://assets/terrain_m02/hex_grid.gd")
const Surface = preload("res://assets/terrain_m02/wilds_play_surface.gd")
const Navigation = preload("res://assets/terrain_m02/wilds_combat_navigation.gd")
const Biomes = preload("res://assets/terrain_m02/wilds_biome.gd")
const Nest = preload("res://boss_nest_layout.gd")
const Orchard = preload("res://orchard_moves.gd")
const Bloom = preload("res://bloom_moves.gd")
const Matriarch = preload("res://matriarch_moves.gd")
const SPACING := 1.75
const GRID_RADIUS := 14
const BOSS_RADII := {20:22.0,21:16.5,22:15.0}
const DEFAULT_RADIUS := 17.5
const ENTRY := Vector2(0,-21)
const EXIT := Vector2(0,22)

## Shared outline for the open boss floor and the orchard's visible, closed-off
## exterior. The latter never replaces the current authoritative cage floor.
static func open_outline(radius:float)->PackedVector2Array:
	var circle:=Shape.boundary(Shape.disk("boss_room","clearing",Vector2.ZERO,radius))
	var approach:=PackedVector2Array([Vector2(-4,-25),Vector2(4,-25),Vector2(4,25),Vector2(-4,25)])
	var merged:=Geometry2D.merge_polygons(circle,approach)
	assert(merged.size()==1,"Boss approach must remain attached to its arena")
	return merged[0]

static func inner_outline(radius:float)->PackedVector2Array:
	var rim:=PackedVector2Array()
	for index in Orchard.CAGE_EDGES:rim.append(Vector2.from_angle(TAU*index/float(Orchard.CAGE_EDGES))*radius)
	return rim

static func build(kind: int, phase: int, seed_value: int, floor_number: int, practice: bool = false) -> Dictionary:
	if preload("res://drowned_moves.gd").modern_phase(kind,phase):
		return preload("res://assets/terrain_m02/drowned_basin_layout.gd").build(phase,seed_value,floor_number)
	var radius: float=BOSS_RADII.get(kind,DEFAULT_RADIUS)
	var caged:=kind==20 and phase==Orchard.CAGED_PHASE
	var rooted_garden:=Bloom.modern_phase(kind,phase)
	var nursery:=Matriarch.modern_phase(kind,Matriarch.view_phase(kind,phase))
	if caged:radius=Orchard.CAGE_RADIUS
	if rooted_garden:radius=Bloom.ARENA_RADIUS
	if nursery:radius=Matriarch.ARENA_RADIUS
	var entry:=Vector2(0,-Matriarch.GATE_DISTANCE) if nursery else Vector2(0,-10.70) if rooted_garden else Vector2(0,-11.85) if caged else ENTRY
	var exit_gate:=Vector2(0,Matriarch.GATE_DISTANCE) if nursery else Vector2(0,10.70) if rooted_garden else Vector2(0,11.85) if caged else EXIT
	var arena: Dictionary
	if practice:
		arena=Shape.shape("arena","playable",PackedVector2Array([Vector2(-29,-28),Vector2(30,-28),Vector2(30,29),Vector2(-29,29)]))
	elif caged or rooted_garden or nursery:
		arena=Shape.shape("arena","playable",inner_outline(radius))
	else:
		arena=Shape.shape("arena","playable",open_outline(radius))
	var ribs: Array=Matriarch.ribs(Matriarch.view_mask(kind,phase)) if nursery else Nest.ribs(phase) if kind==22 else []
	var solids: Array=[]
	for index in ribs.size():
		var rect: Rect2=ribs[index]
		solids.append(Shape.shape("nest_rib_%d"%index,"root_rib",PackedVector2Array([
			rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])))
		# The new ribs block feet and provide melee cover, not ranged sight.
		if nursery:solids.back().cover_role=Shape.LOW_RUBBLE
	var nodes := {"arrival":entry,"exit_gate":exit_gate,"center":Vector2.ZERO,
		"leader":Vector2.ZERO if rooted_garden else Vector2(0,5),"graft":Vector2(-radius*.6,-3),"cache":Vector2(radius*.6,-3)}
	var rooms: Array=["leader"]
	var layout := {"seed":seed_value,"spacing":SPACING,"grid_radius":GRID_RADIUS,
		"masses":[],"rocks":[],"plants":[],"water":[],"crossings":[],"paths":[],"path_joins":[],
		"solid_shapes":solids,"clearings":[Shape.disk("boss_room","clearing",Vector2.ZERO,radius),
			Shape.disk("arrival","clearing",entry,4.0),Shape.disk("exit_gate","clearing",exit_gate if caged or rooted_garden or nursery else Vector2(0,21),4.0)],
		"boundary":border(arena,1 if kind==21 else 2 if kind==22 else 0),
		"trail_network":{"nodes":nodes,"edges":[]},"combat_rooms":rooms,
		"layout_kind":"practice" if practice else "boss_lair"}
	var cells := {}
	for cell in Grid.disk(GRID_RADIUS):cells[cell]=&"soil"
	var surface := Surface.new(cells,layout,SPACING)
	if nursery:
		# Explicit bed attachments and extra open-route anchors. Never place
		# graph rooms on a future row footprint.
		for slot in Matriarch.BED_COUNT:
			var point:=Matriarch.bed(slot)
			nodes["nursery_bed_%d"%slot]=Vector2(point.x,point.z)
		for index in 8:
			var point:=Vector2.from_angle(TAU*index/8.0)*3.65
			nodes["nursery_inner_%d"%index]=point
		# The southern inner bank can now cover the original leader marker.
		# Shift only the obstructed navigation anchor. The live boss has its
		# own position and still strides over ribs.
		if not surface.walkable(nodes.leader,Navigation.RADIUS+.02):
			nodes.leader=Vector2(0,Matriarch.RIB_DISTANCE-Matriarch.RIB_WIDTH-1.2)
		# Connect the actual gaps to the space between the rows and keep
		# both end approaches. No full raster scan on a snap or sink.
		var mask:=Matriarch.view_mask(kind,phase)
		for slot in Matriarch.RIB_COUNT:
			var center:=Matriarch.rib_center(slot)
			var axis:=Matriarch.longitudinal(slot);var normal:=Matriarch.transverse(slot)
			var pattern:=Matriarch.pattern_at(mask,slot)
			if pattern!=0:
				for tooth in Matriarch.TEETH:
					if Matriarch.enabled(pattern,tooth):continue
					var gap:=Matriarch.socket(slot,tooth,pattern)
					for side:float in [-1.,1.]:
						var approach:=gap+normal*side*1.10
						var point:=Vector2(approach.x,approach.z)
						if surface.walkable(point,Navigation.RADIUS+.02):
							nodes["nursery_gap_%d_%d_%s"%[slot,tooth,str(side)]]=point
			for side:float in [-1.0,1.0]:
				for lateral:float in [-5.0,0.0,5.0]:
					var at:=center+normal*side*2.95+axis*lateral
					var point:=Vector2(at.x,at.z)
					if surface.walkable(point,Navigation.RADIUS+.02):
						nodes["nursery_pass_%d_%s_%s"%[slot,str(side),str(lateral)]]=point
	for i in 12:
		var at := Vector2.from_angle(TAU*i/12.0)*radius*.6+Vector2(0,3)
		if surface.walkable(at,Navigation.RADIUS+.15):
			var id := "spawn_%d"%i
			nodes[id]=at
			rooms.append(id)
	var nursery_graph:AStar2D
	var nursery_ids:Dictionary={}
	if nursery and not solids.is_empty():
		nursery_graph=AStar2D.new()
		for id in nodes:
			nursery_ids[id]=nursery_graph.get_available_point_id();nursery_graph.add_point(nursery_ids[id],nodes[id])
		var keys:Array=nodes.keys()
		for i in keys.size():
			for j in range(i+1,keys.size()):
				var a:Vector2=nodes[keys[i]];var b:Vector2=nodes[keys[j]]
				if a.distance_squared_to(b)<=64.0 and surface.clear_line(a,b,Navigation.RADIUS+.02):
					nursery_graph.connect_points(nursery_ids[keys[i]],nursery_ids[keys[j]])
	var grid: AStarGrid2D
	if not solids.is_empty() and not nursery:
		grid=AStarGrid2D.new()
		grid.region=Rect2i(-60,-58,122,118)
		grid.cell_size=Vector2.ONE*.5
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.update()
		for x in range(grid.region.position.x,grid.region.end.x):
			for y in range(grid.region.position.y,grid.region.end.y):
				grid.set_point_solid(Vector2i(x,y),not surface.walkable(Vector2(x,y)*.5,Navigation.RADIUS+.02))
	for id: String in nodes:
		if id=="center":continue
		var start: Vector2=nodes.center
		var finish: Vector2=nodes[id]
		var spine := PackedVector2Array([start,finish])
		if not surface.clear_line(start,finish,Navigation.RADIUS):
			if nursery:
				spine=nursery_graph.get_point_path(nursery_ids.center,nursery_ids[id])
				assert(spine.size()>=2,"The nursery's authored gaps and ends must certify a route")
			else:
				assert(grid!=null,"Only authored solids may obstruct a boss trail")
				var a:=nearest_cell(grid,start)
				var b:=nearest_cell(grid,finish)
				spine=PackedVector2Array([start])
				spine.append_array(grid.get_point_path(a,b))
				spine.append(finish)
		var edge_id := "center_to_"+id
		var widths := PackedFloat32Array()
		widths.resize(spine.size());widths.fill(1.2)
		layout.paths.append(Shape.ribbon(edge_id,"trail",spine,widths))
		layout.trail_network.edges.append({"id":edge_id,"from":"center","to":id,"width":1.2})
	layout["ground_clearings"]=[arena]
	var climate := Biomes.climate(floor_number,Biomes.WINDOWS)
	return {"cells":cells,"substrate":cells.duplicate(),"layout":layout,"climate":climate,
		"landmarks":{"entry":entry,"extraction":entry if caged or rooted_garden or nursery else Vector2(0,-22),"advance":exit_gate,
			"leader":nodes.leader,"graft":nodes.graft,"cache":nodes.cache},"ribs":ribs}

static func nearest_cell(grid: AStarGrid2D, at: Vector2) -> Vector2i:
	var origin := Vector2i((at*2).round())
	for radius in 5:
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				var cell := origin+Vector2i(x,y)
				if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):return cell
	assert(false,"Authored boss landmark has no legal navigation attachment")
	return origin

static func border(arena: Dictionary, family: int) -> Dictionary:
	var inner: PackedVector2Array=arena.outline.duplicate()
	inner.append(inner[0])
	var outer := PackedVector2Array()
	for point in inner:outer.append(point+point.normalized()*3.0)
	var outline := inner.duplicate()
	var reversed := outer.duplicate();reversed.reverse();outline.append_array(reversed)
	var rim := Shape.shape("lair_perimeter","rim",outline)
	rim.merge({"family":family,"inner":inner,"outer":outer,"wet":false,"start":0})
	return {"playable":arena,"rim":[rim],"water":[],"exterior_props":[]}
