extends RefCounted
## The single gameplay floor authority. Every map uses modern continuous terrain queries.

const Authored = preload("res://assets/terrain_m02/wilds_boss_layout.gd")
const CoverShape = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const CombatClock = preload("res://combat_clock.gd")
const Orchard = preload("res://orchard_moves.gd")
const REGION := Rect2i(-29,-28,59,57)
const CLEARANCE := 0.34
const SIGNATURE := "modern-terrain-4-water-banks"

const Terrain = preload("res://assets/terrain_m02/wilds_preview_generation.gd")
const Surface = preload("res://assets/terrain_m02/wilds_play_surface.gd")
const Navigation = preload("res://assets/terrain_m02/wilds_combat_navigation.gd")
const Catalog = preload("res://assets/terrain_m02/terrain_catalog.tres")
const SPACING := 1.75
const RADIUS := 14
const REPATH_MS := 70
const CACHE_CHANCE := 0.20

var configured_key := Vector3i(-1,-1,-1)
var boss_kind := -1
var boss_phase := 0
var orchard_cage_radius := 0.0 # Temporary movement boundary; zero outside the committed sweep.
var barriers: Array = [] # Authored Nest rib rectangles, also used by its phase presentation.
var matriarch_mask:=0
var matriarch_stride_surface:Surface
var spawn_points: Array[Vector3] = []
var routes := {}
var entry := Vector3.ZERO
var extraction := Vector3.ZERO
var advance := Vector3.ZERO
var leader := Vector3.ZERO
var graft := Vector3.ZERO
var cache := Vector3.ZERO

var generated := {}
var ground: Surface
var navigation_graph: Navigation
var retry_at := 0
var query_peak_usec := 0
var query_failures := 0
var _seed_cache_present := false

func _init(initialize_practice:bool=true) -> void:
	# A replacement authored field is immediately configured; skip allocating
	# and certifying an unused practice floor in a mid-fight terrain change.
	if not initialize_practice:return
	# Unconfigured combat fixtures and the Arena's open-map option share this
	# authored modern surface; no legacy collision or generator is retained.
	generated=Authored.build(-1,0,0,1,true)
	var initialized := _configure_floor(0,1,0)
	assert(initialized,"The authored practice floor must configure")
	configured_key=Vector3i(-1,-1,-1)

func configure(site: int, encounter: int, map_seed: int = 0, boss: int = -1, phase: int = 0) -> void:
	ground=null;navigation_graph=null;generated={}
	orchard_cage_radius=0.0
	matriarch_mask=0;matriarch_stride_surface=null
	_seed_cache_present=false
	var normal_floor := map_seed!=0 and boss<0
	var rolls := ("wilds_seed_rewards/%d"%map_seed).sha256_buffer()
	if normal_floor:
		var floor_number := site*6+clampi(encounter,1,6)
		generated=Terrain.build(map_seed,floor_number,RADIUS,SPACING,Catalog,Terrain.Biomes.WINDOWS,true,true,true,true,true)
		if generated.is_empty() or not _configure_floor(site,encounter,map_seed):
			# The same modern pipeline supplies an explicit safe clearing if bounded
			# route attempts fail. Never switch back to the retired terrain engine.
			generated=Authored.build(-1,0,map_seed,floor_number)
			generated.layout.layout_kind="safe_clearing"
			var initialized := _configure_floor(site,encounter,map_seed)
			assert(initialized,"The authored safe clearing must configure")
		if float(rolls.decode_u32(0))/4294967296.0<CACHE_CHANCE:
			var random := RandomNumberGenerator.new();random.seed=rolls.decode_u32(8)
			_seed_cache_present=_place_seed_cache(generated.layout,random)
	else:
		generated=Authored.build(boss,phase,map_seed,site*6+clampi(encounter,1,6),map_seed==0 and boss<0)
		var initialized := _configure_floor(site,encounter,map_seed)
		assert(initialized,"The authored encounter floor must configure")
	const Matriarch=preload("res://matriarch_moves.gd")
	boss_kind=boss;boss_phase=Matriarch.view_phase(boss,phase)
	barriers=generated.get("ribs",[]).duplicate()
	if Matriarch.modern_phase(boss,boss_phase):
		matriarch_mask=Matriarch.view_mask(boss,phase)
		var base:Dictionary=generated.layout.duplicate()
		base.solid_shapes=[]
		matriarch_stride_surface=Surface.new(generated.cells,base,SPACING)

## The tall rooted boss crosses its own temporary rib rows at normal speed.
## Everyone else continues to use the same ordinary walk and nav queries.
func nursery_stride(from:Vector3,to:Vector3,distance:float)->Vector3:
	assert(matriarch_stride_surface!=null)
	return world(matriarch_stride_surface.travel(planar(from),planar(from.move_toward(to,distance)),CLEARANCE))


func has_seed_cache() -> bool:
	return _seed_cache_present

const Flora = preload("res://wild_flora_generation.gd")

func generate_flora(global_floor: int, starter_species: int = -1, exclusions: Array = [], chance := Flora.SPAWN_CHANCE, reserved_root := Vector3.INF) -> Dictionary:
	if global_floor < 1 or configured_key.z == 0 or configured_key.x < 0 or boss_kind >= 0:
		return {}
	var random := Flora.floor_random(configured_key, global_floor)
	var species := starter_species
	if species == -1:
		var roll := random.randf()
		if chance < 1.0 and roll >= chance:
			return {}
		species = Flora.roll_species(global_floor, configured_key.x, random)
	elif global_floor > 2 or species not in [0, 1]:
		return {}
	if species < 0:
		return {}
	var reserved := exclusions.duplicate()
	reserved.append_array(spawn_points)
	reserved.append(leader)
	var place := _flora_position(random, reserved, reserved_root)
	if not place.is_finite() and starter_species >= 0:
		place = _starter_flora_position(reserved)
	return {"species": species, "position": place} if place.is_finite() else {}

static func root_random(key: Vector3i, depth: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = ("returning-root/v1/%d/%d/%d/%d" % [key.x,key.y,key.z,depth]).sha256_text().left(15).hex_to_int()
	return random

func generate_returning_root(depth: int, tendrils: bool, exclusions: Array, plant: Vector3) -> Vector3:
	const RootFlora = preload("res://wild_flora.gd")
	if depth < 1 or configured_key.z == 0 or configured_key.x < 0 or boss_kind >= 0: return Vector3.INF
	var random := root_random(configured_key,depth)
	if random.randf() >= (RootFlora.TENDRILS_CHANCE if tendrils else RootFlora.ROOT_CHANCE): return Vector3.INF
	var reserved := exclusions.duplicate()
	reserved.append_array(spawn_points)
	reserved.append(leader)
	return _flora_position(random,reserved,plant)

# Try room margins (including side branches) and trail shoulders. Each site must
# have a walkable connection to an already-certified anchor on the arrival graph.
func _flora_position(random: RandomNumberGenerator, reserved: Array, plant := Vector3.INF) -> Vector3:
	var layout: Dictionary = generated.layout
	var candidates := PackedVector4Array() # anchor x/z followed by proposed x/z
	for room: String in navigation_graph.room_points:
		if not navigation_graph.room_reachable("arrival", room):
			continue
		var anchor: Vector2 = layout.trail_network.nodes[room]
		for direction in 8:
			var point := anchor + Vector2.from_angle(TAU * direction / 8.0) * 2.65
			candidates.append(Vector4(anchor.x, anchor.y, point.x, point.y))
	for edge: Dictionary in layout.trail_network.edges:
		if edge.get("bridge", false) or not navigation_graph.certified.has(edge.id) \
				or not navigation_graph.room_reachable("arrival", edge.from):
			continue
		var spine: PackedVector2Array = navigation_graph.edge_points[edge.id]
		for i in range(1, spine.size()):
			var anchor := spine[i - 1].lerp(spine[i], 0.5)
			var shoulder := spine[i - 1].direction_to(spine[i]).orthogonal() * 1.35
			for side: Vector2 in [anchor + shoulder, anchor - shoulder]:
				candidates.append(Vector4(anchor.x, anchor.y, side.x, side.y))
	var first := random.randi_range(0, maxi(0, candidates.size() - 1))
	for offset in candidates.size():
		var site := candidates[(first + offset) % candidates.size()]
		var point := Vector2(site.z, site.w)
		if plant.is_finite() and world(point).distance_to(plant) <= 3.15: continue
		if _flora_site_clear(Vector2(site.x, site.y), point, reserved):
			return world(point)
	return Vector3.INF

# Small side clearings can have every usual planting spot reserved. Only an
# introductory specimen searches the surrounding ground along certified trails.
func _starter_flora_position(reserved: Array) -> Vector3:
	for edge: Dictionary in generated.layout.trail_network.edges:
		if not navigation_graph.certified.has(edge.id) or not navigation_graph.room_reachable("arrival", edge.from):
			continue
		for anchor: Vector2 in navigation_graph.edge_points[edge.id]:
			for radius in [0.0, 0.85, 1.7, 2.55, 3.4, 4.25, 5.1]:
				var directions := 1 if radius == 0.0 else 16
				for angle in directions:
					var point := anchor + Vector2.from_angle(TAU * angle / directions) * float(radius)
					if _flora_site_clear(anchor, point, reserved):
						return world(point)
	return Vector3.INF

func _flora_site_clear(anchor: Vector2, point: Vector2, reserved: Array) -> bool:
	var place := world(point)
	if place.distance_squared_to(entry) < 25.0 or place.distance_squared_to(extraction) < 25.0 \
			or place.distance_squared_to(advance) < 25.0:
		return false
	# Keep interaction disks disjoint (flora 1.55 m, shrine up to 1.65 m).
	if place.distance_to(graft) < 3.25 or (has_seed_cache() and place.distance_to(cache) < 3.25):
		return false
	if reserved.any(func(blocked: Vector3) -> bool: return place.distance_squared_to(blocked) < 4.0):
		return false
	if CoverShape.in_any(ground.water, point, Navigation.RADIUS) or CoverShape.in_any(generated.layout.rocks, point, 0.6):
		return false
	if generated.layout.plants.any(func(plant: Dictionary) -> bool:
			return point.distance_to(plant.center) < 0.55 + float(plant.get("clearance", 0.0))):
		return false
	return navigation_graph.traversable(anchor, point)

func _configure_floor(site: int, encounter: int, map_seed: int) -> bool:
	var layout: Dictionary = generated.layout
	if generated.has("navigation"):
		navigation_graph = generated["navigation"]
		generated.erase("navigation")
		ground = navigation_graph.surface
	else:
		ground = Surface.new(generated.cells, layout, SPACING)
		navigation_graph = Navigation.new(ground)
	var nodes: Dictionary = layout.trail_network.nodes
	if not navigation_graph.room_reachable("arrival", "exit_gate"):
		return false
	var rooms: Array = layout.combat_rooms
	if rooms.is_empty():
		return false
	spawn_points.clear()
	for room: String in rooms:
		if not navigation_graph.room_reachable("arrival", room):
			return false
		spawn_points.append(world(nodes[room]))
	entry = world(nodes.arrival)
	extraction = entry
	advance = world(nodes.exit_gate)
	leader = spawn_points[0]
	graft = advance
	# Place utility interactions in clear reachable space beside existing rooms.
	var rooms_by_distance := spawn_points.duplicate()
	rooms_by_distance.sort_custom(func(a: Vector3, b: Vector3): return a.distance_squared_to(advance) < b.distance_squared_to(advance))
	for place: Vector3 in rooms_by_distance:
		if place.distance_to(advance) > 2.1:
			graft = place
			break
	if graft == advance:
		return false
	configured_key = Vector3i(site, encounter, map_seed)
	boss_kind = -1
	boss_phase = 0
	barriers.clear()
	routes.clear()
	retry_at = 0
	query_peak_usec = 0
	query_failures = 0
	if generated.has("landmarks"):
		var authored: Dictionary=generated.landmarks
		entry=world(authored.entry);extraction=world(authored.extraction)
		advance=world(authored.advance);leader=world(authored.leader)
		graft=world(authored.graft);cache=world(authored.cache)
		spawn_points.clear()
		for id: String in rooms:
			if id.begins_with("spawn_"):spawn_points.append(world(nodes[id]))
	return true

func _place_seed_cache(layout: Dictionary, random: RandomNumberGenerator) -> bool:
	var candidates := PackedVector2Array()
	for room: Dictionary in layout.clearings:
		if room.get("kind","") == "optional" and navigation_graph.room_reachable("arrival", room.id) and _cache_site_clear(world(room.center)):
			candidates.append(room.center)
	if candidates.is_empty():
		for index in layout.paths.size():
			var edge: Dictionary = layout.trail_network.edges[index]
			if edge.get("bridge", false) or not navigation_graph.certified.has(edge.id) \
					or not navigation_graph.room_reachable("arrival", edge.from):
				continue
			var spine: PackedVector2Array = layout.paths[index].spine
			for point_index in range(2, spine.size() - 2, 6):
				var center := spine[point_index]
				var shoulder := (spine[point_index + 1] - spine[point_index - 1]).normalized().orthogonal() * 1.15
				for point: Vector2 in [center + shoulder, center - shoulder]:
					if _cache_site_clear(world(point)) and ground.travel(center, point).is_equal_approx(point):
						candidates.append(point)
	if candidates.is_empty():
		return false
	cache = world(candidates[random.randi_range(0, candidates.size() - 1)])
	return true

func _cache_site_clear(point: Vector3) -> bool:
	if point.distance_squared_to(entry) < 25.0 or point.distance_squared_to(advance) < 25.0 \
			or point.distance_squared_to(graft) < 9.0 or occupied(point, Navigation.RADIUS):
		return false
	return ground == null or not ground.Shape.in_any(ground.water, planar(point), Navigation.RADIUS)

func floor_distance(position: Vector3) -> float:
	return -ground.Shape.signed_distance(ground.arena,planar(position))

func inside_floor(position: Vector3, clearance: float = 0.0) -> bool:
	return floor_distance(position)>clearance

func occupied(position: Vector3, clearance: float = 0.0) -> bool:
	return not ground.walkable(planar(position),clearance)

func can_spawn(position: Vector3) -> bool:
	var point := planar(position)
	if not ground.walkable(point,Navigation.RADIUS):return false
	for id: String in navigation_graph.room_points:
		var room: Vector2=navigation_graph.graph.get_point_position(navigation_graph.room_points[id])
		if room.distance_to(point)<=Navigation.ATTACH_DISTANCE and navigation_graph.traversable(room,point):return true
	return false

func clear_line(from: Vector3, to: Vector3, clearance: float = 0.0) -> bool:
	return ground.clear_line(planar(from),planar(to),clearance)

func projectile_block_fraction(from: Vector3, to: Vector3, radius: float) -> float:
	return ground.projectile_block_fraction(planar(from),planar(to),radius)

func projectile_clear(from: Vector3, to: Vector3, radius: float = 0.0) -> bool:
	return projectile_block_fraction(from,to,radius)==INF

func projectile_endpoint(from: Vector3, to: Vector3, radius: float) -> Vector3:
	var fraction := projectile_block_fraction(from,to,radius)
	return to if fraction==INF else from.lerp(to,fraction)

func combat_sight(from: Vector3, to: Vector3) -> bool:
	return ground.combat_sight(planar(from),planar(to))

func clamp_orchard_cage(at:Vector3)->Vector3:
	return Orchard.inside_closing(at,orchard_cage_radius)

func slide(from: Vector3, to: Vector3) -> Vector3:
	return clamp_orchard_cage(world(ground.slide(planar(from),planar(to-from))))

func dash(from: Vector3, to: Vector3) -> Vector3:
	return clamp_orchard_cage(world(ground.travel(planar(from),planar(to))))

func connected() -> bool:
	return navigation_graph.room_reachable("arrival","exit_gate")

func navigate(from: Vector3, to: Vector3, distance: float, route_id: int = 0) -> Vector3:
	var origin := planar(from)
	var target := planar(to)
	var step := origin.move_toward(target, distance)
	if origin.distance_squared_to(target) <= 9.0 and navigation_graph.traversable(origin, target):
		routes.erase(route_id)
		return world(step)
	var now := CombatClock.now()
	var route: Dictionary = routes.get(route_id, {})
	if (route.is_empty() or (route.target as Vector2).distance_squared_to(target) > 2.25 or route.get("stalled", false)) and now >= retry_at and now >= int(route.get("after", 0)):
		retry_at = now + REPATH_MS
		var goal := _pursuit_goal(origin, target)
		var before := Time.get_ticks_usec()
		var points := navigation_graph.route(origin, goal) if goal.is_finite() else PackedVector2Array()
		query_peak_usec = maxi(query_peak_usec, Time.get_ticks_usec() - before)
		query_failures += int(points.is_empty())
		route = {"target": target, "points": points, "index": 0, "after": now + (500 if points.is_empty() else 200)}
		routes[route_id] = route
	if route.is_empty() or route.points.is_empty():
		return world(ground.travel(origin, step, Navigation.RADIUS))
	while route.index < route.points.size() and origin.distance_squared_to(route.points[route.index]) < 0.008:
		route.index += 1
	if route.index >= route.points.size():
		route.stalled = true
		return from
	var moved := ground.travel(origin, origin.move_toward(route.points[route.index], distance), Navigation.RADIUS)
	route.stalled = moved.is_equal_approx(origin)
	return world(moved)

func _pursuit_goal(origin: Vector2, target: Vector2) -> Vector2:
	if ground.walkable(target, Navigation.RADIUS):
		return target
	var direction := (origin - target).normalized()
	for radius in [0.8, 1.45]:
		for angle in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
			var near: Vector2 = target + direction.rotated(angle) * radius
			if ground.walkable(near, Navigation.RADIUS) and ground.clear_line(near, target):
				return near
	return Vector2.INF

static func planar(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)

static func world(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, at.y)

static func intersects(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var top_right := Vector2(rect.end.x, rect.position.y)
	var bottom_left := Vector2(rect.position.x, rect.end.y)
	return (
		Geometry2D.segment_intersects_segment(a, b, rect.position, top_right) != null
		or Geometry2D.segment_intersects_segment(a, b, top_right, rect.end) != null
		or Geometry2D.segment_intersects_segment(a, b, rect.end, bottom_left) != null
		or Geometry2D.segment_intersects_segment(a, b, bottom_left, rect.position) != null
	)
