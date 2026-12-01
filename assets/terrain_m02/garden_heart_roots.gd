extends RefCounted
## The six legacy routing sectors stay stable in saved frontier plans.
## Fitting maps those sectors and their branch junctions onto the visible Heart.

const Shape = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const SOCKETS := [
	[Vector3(-1.69, 0.22, 0.98), Vector3(-2.12, 0.10, 1.55), 0.35],
	[Vector3(1.37, 0.16, 1.28), Vector3(1.78, 0.09, 1.72), 0.34],
	[Vector3(1.83, 0.16, -0.35), Vector3(2.30, 0.10, -0.89), 0.32],
	[Vector3(-1.84, 0.14, -0.40), Vector3(-2.34, 0.02, -0.77), 0.28],
	[Vector3(-1.04, 0.11, -1.89), Vector3(-1.64, 0.04, -2.02), 0.23],
	[Vector3(0.36, 0.12, -1.89), Vector3(0.61, -0.10, -2.57), 0.21],
]

static func plan(path: PackedVector2Array, stage: int, garden, network: Array[Dictionary] = [], structure_link := false, footprints: Array = []) -> Dictionary:
	var aim := path[mini(11, path.size() - 1)].normalized()
	var socket := 0
	var alignment := -INF
	for i in SOCKETS.size():
		var base: Vector3 = SOCKETS[i][0]
		var score := Vector2(base.x, base.z).normalized().dot(aim)
		if score > alignment:
			socket = i
			alignment = score
	var size := 0.77 + stage * 0.112
	var radial := Vector3(size, 1.0, size)
	var socket_origin: Vector3 = SOCKETS[socket][0] * radial
	var handle: Vector3 = SOCKETS[socket][1] * radial
	var start := socket_origin.lerp(handle, 0.30)
	var root_radius: float = SOCKETS[socket][2] * (0.91 + stage * 0.07)
	var junction := mini(path.size() - 3, 10 + stage)
	var meet := Vector3(path[junction].x, -0.04, path[junction].y)
	var arrival := (path[junction + 1] - path[junction]).normalized()
	# Frontier roots duck beneath access reservations. Links to buildings stay visible
	# over walkable ground and pass underground at the water's edge.
	var exclusions: Array = garden.layout.water if structure_link else garden.root_exclusions + garden.occupied + garden.layout.water + garden.construction_clearance
	if structure_link:
		meet.y = 0.10
	var points: Array[Vector3] = [start]
	for i in range(1, 13):
		var t := i / 12.0
		var at := start.bezier_interpolate(handle, meet - Vector3(arrival.x, 0, arrival.y) * 0.72, meet, t)
		points.append(_bury(at, exclusions, root_radius * lerpf(1.20, 0.64, t), footprints))
	for i in range(junction + 1, path.size()):
		var t := float(i) / (path.size() - 1)
		var depth := -0.045 + 0.15 * sin(i * 0.71) - 0.24 * pow(maxf(0, sin(i * 0.32)), 5)
		var point := Vector3(path[i].x, depth if t < 0.97 else -0.03, path[i].y)
		if structure_link:
			point.y = lerpf(0.12 + 0.06 * sin(i * 0.71), 0.015, smoothstep(0.82, 1.0, t))
			point = _bury(point, exclusions, root_radius, footprints)
		points.append(point)
	var flow_start := start.length()
	var connection := _connection(points, socket, network)
	if not connection.is_empty():
		var parent: Dictionary = network[connection.parent]
		socket = parent.socket
		var inherited: Array[Vector3] = parent.main
		var index: int = connection.index
		var resume: int = connection.resume
		flow_start = parent.get("flow_start",0.0) + _arc_length(inherited,index)
		var from := inherited[index]
		var to := points[resume]
		var heading := (inherited[index] - inherited[index - 1]).normalized()
		var arrival_tangent := (points[resume + 1] - to).normalized()
		var lead := clampf(from.distance_to(to) * 0.34, 0.20, 0.95)
		var taper := pow(1.0 - float(index) / (inherited.size() - 1), 0.86)
		root_radius = clampf(parent.radius * taper * 0.78, 0.055, root_radius * 0.74)
		var splice: Array[Vector3] = [from]
		var steps := maxi(9, ceili(from.distance_to(to) / 0.25))
		for sample in range(1, steps):
			var at := from.bezier_interpolate(from + heading * lead, to - arrival_tangent * lead, to, float(sample) / steps)
			splice.append(_bury(at, exclusions, root_radius, footprints))
		splice.append_array(points.slice(resume))
		points = splice
		junction = 3
	var branches: Array = []
	for i in range(junction + 6, points.size() - 5, 8):
		var origin := points[i]
		var tangent := (points[i + 1] - origin).normalized()
		var side := Vector3(-tangent.z, 0, tangent.x) * (-1.0 if i % 3 == 0 else 1.0)
		var branch: Array[Vector3] = [origin]
		for j in range(1, 7):
			var t := j / 6.0
			var at := origin + tangent * (0.86 * t) + side * (t * t * (0.68 + stage * 0.11))
			at.y = lerpf(origin.y, -0.15, t) + 0.12 * sin(t * PI)
			branch.append(_bury(at, exclusions, 0.16, footprints))
		var fork: Array[Vector3] = [branch[3]]
		for j in range(1, 5):
			var at := branch[3] + tangent * (0.21 * j) + side * (0.10 * j)
			at.y -= 0.034 * j
			fork.append(_bury(at, exclusions, 0.12, footprints))
		branches.append({"points": branch, "join": i, "flow_start": flow_start + _arc_length(points,i), "radius": root_radius * 0.33})
		branches.append({"points": fork, "join": i + 4, "flow_start": flow_start + _arc_length(points,i) + _arc_length(branch,3), "radius": root_radius * 0.15})
	return {"socket": socket, "main": points, "branches": branches, "radius": root_radius,
		"connection": connection, "flow_start": flow_start}

const MAIN_REVEAL := 0.89 # Last fraction is reserved for the fine twigs.
const CONTACTS = preload("res://assets/heart/root_sockets.json")
const BARK_ATLAS = preload("res://assets/heart/root_bark.png")

# Horizontal clearance around the living Heart in metres. The first six sculpts
# share a clearing. The two broadest trunks have wider basal roots of their own.
const SOIL_RADII := [2.2, 2.2, 2.2, 2.2, 2.2, 2.2, 3.0, 4.1]
const ROOT_WIDTH_GAINS := [0.,.08,.18,.32,.50,.76,.90,1.0]

static func soil_radius(stage: int) -> float:
	return SOIL_RADII[clampi(stage, 0, SOIL_RADII.size() - 1)]

static func _under_soil(point: Vector3, radius: float) -> Vector3:
	var distance := Vector2(point.x, point.z).length()
	# A height ceiling retains deeper water, footprint and access crossings.
	# It also catches a path that bends back toward the tree.
	var rise := smoothstep(radius - .30, radius + .85, distance)
	var ceiling := lerpf(-.62, .18, rise)
	# Round off the shoulder at soil level before releasing the original route.
	ceiling += .52 * smoothstep(radius + .80, radius + 1.15, distance)
	point.y = minf(point.y, ceiling)
	return point

static func bark_stage(material: ShaderMaterial, stage: int) -> void:
	material.set_shader_parameter("soil_radius", soil_radius(stage))
	material.set_shader_parameter("bark_atlas",BARK_ATLAS)
	material.set_shader_parameter("bark_normals",preload("res://assets/heart/root_bark_normal.png"))
	material.set_shader_parameter("trunk_grain",preload("res://assets/structures/trunk-grain.png"))
	material.set_shader_parameter("bark_stage",clampi(stage,0,CONTACTS.data.size()-1))

static func attached(saved: Dictionary, stage: int, parents: Array[Dictionary] = []) -> Dictionary:
	var result := saved.duplicate()
	result.visual_stage = clampi(stage,0,ROOT_WIDTH_GAINS.size()-1)
	var contact: Dictionary = CONTACTS.data[clampi(stage,0,CONTACTS.data.size()-1)][saved.socket]
	var xyz: Array = contact.start
	var axis: Array = contact.axis
	var start := Vector3(xyz[0],xyz[1],xyz[2])
	var heading := Vector3(axis[0],axis[1],axis[2])
	var radius := soil_radius(stage)
	var original: Array[Vector3] = saved.main
	var junction: Dictionary = saved.get("connection",{})
	result.bark_u = contact.bark_u
	result.flow_start = start.length()
	result.bark_distance = 0.
	result.buttress = junction.is_empty()
	var fit := junction.is_empty()
	if not junction.is_empty():
		# Retain the saved route if a historical junction has no usable parent.
		var parent_id: int = junction.get("parent",-1) if junction.get("parent") is int else -1
		var index: int = junction.get("index",-1) if junction.get("index") is int else -1
		if parent_id >= 0 and parent_id < parents.size() and index >= 1 and index < parents[parent_id].main.size():
			var parent: Dictionary = parents[parent_id]
			var stem: Array[Vector3] = parent.main
			start = stem[index]
			heading = (stem[index]-stem[index-1]).normalized()
			var distance := _arc_length(stem,index)
			result.flow_start = parent.flow_start + distance
			result.bark_distance = parent.get("bark_distance",0.) + distance
			result.bark_u = parent.bark_u
			fit = not start.is_equal_approx(original[0])
		else:
			result.flow_start = saved.get("flow_start",0.)
	var points: Array[Vector3] = original.duplicate()
	# Ease the emerging limb back onto its saved route beyond the buttress.
	if fit:
		var end := mini(9,points.size()-1)
		while end<points.size()-1 and (points[end]-start).dot(heading)<0.25:
			end+=1
		var reach := minf(start.distance_to(points[end])*.4,.85)
		var arrival := (original[end]-original[end-1]).normalized()
		for i in end:
			points[i]=start.bezier_interpolate(start+heading*reach,points[end]-arrival*reach,points[end],float(i)/end)
	var routed: Array[Vector3] = points.duplicate()
	for i in points.size():
		points[i] = _under_soil(points[i], radius)
	result.main=points
	# Secondary roots and their forks keep their own shape at the moved join.
	result.branches=[]
	for source: Dictionary in saved.branches:
		var branch:=source.duplicate()
		var join:=clampi(int(source.join),0,points.size()-1)
		var base:=join if original[join].is_equal_approx(source.points[0]) else maxi(0,join-4)
		var displacement:=routed[base]-original[base]
		var limb: Array[Vector3]=source.points.duplicate()
		for i in limb.size():
			limb[i] = _under_soil(limb[i] + displacement, radius)
		branch.points=limb
		branch.flow_start=result.flow_start+_arc_length(points,base)+(float(source.get("flow_start",_arc_length(original,base)))-float(saved.get("flow_start",0.))-_arc_length(original,base))
		result.branches.append(branch)
	return result

static func _arc_length(path: Array[Vector3], end: int) -> float:
	var distance := 0.0
	for i in range(1,end+1): distance += path[i-1].distance_to(path[i])
	return distance

static func _connection(incoming: Array[Vector3], socket: int, network: Array[Dictionary]) -> Dictionary:
	var result := {}
	var best := -INF
	var aim := Vector2(incoming[-1].x, incoming[-1].z).normalized()
	var search_bounds := Rect2(Vector2(incoming[5].x, incoming[5].z), Vector2.ZERO)
	for resume in range(6, incoming.size() - 2):
		search_bounds = search_bounds.expand(Vector2(incoming[resume].x, incoming[resume].z))
	search_bounds = search_bounds.grow(2.66)
	for parent_index in network.size():
		var root := network[parent_index]
		var path: Array[Vector3] = root.main
		for i in range(2, path.size() - 1):
			var at := path[i]
			var along := Vector2(at.x, at.z)
			if not search_bounds.has_point(along) or along.dot(aim) < 1.35:
				continue
			var segment := Vector2(at.x - path[i - 1].x, at.z - path[i - 1].z).normalized()
			var along_score := along.length() * 0.19
			for resume in range(5, incoming.size() - 2):
				var to := incoming[resume]
				var forward := Vector2(to.x, to.z) - along
				var distance_sq := forward.length_squared()
				# Join near the point where routes diverge, keeping only the new branch.
				if distance_sq < 0.48 * 0.48 or distance_sq > 2.65 * 2.65:
					continue
				if forward.dot(aim) < 0.15:
					continue
				var distance := sqrt(distance_sq)
				if forward.dot(segment) > 0.94 * distance and i < path.size() - 4:
					continue
				var score := resume * 0.24 + along_score - absf(distance - 1.25)
				if score > best:
					best = score
					result = {"parent": parent_index, "index": i, "resume": resume}
	if not result.is_empty():
		return result
	# The same buttress is already represented. Branch near its base even
	# when the two routes peel away too quickly to share a longer run.
	for parent_index in network.size():
		var root := network[parent_index]
		if root.socket == socket:
			return {"parent": parent_index, "index": 2, "resume": 6}
	return {}

static func _bury(at: Vector3, exclusions: Array, width: float, footprints: Array) -> Vector3:
	var ground := Vector2(at.x, at.z)
	var separation := width + 0.68
	for feature: Dictionary in exclusions:
		if (feature.bounds as Rect2).grow(width + 0.68).has_point(ground):
			separation = minf(separation, Shape.signed_distance(feature, ground))
	var blend := smoothstep(width * 0.75, width + 0.61, separation)
	# Let wood reach the visible edge before sinking into a bed or station.
	for footprint: Dictionary in footprints:
		if (footprint.bounds as Rect2).has_point(ground):
			var inside := Shape.signed_distance(footprint, ground)
			blend = minf(blend, smoothstep(-0.38, -0.06, inside))
	at.y = lerpf(minf(at.y, -width * 1.43), at.y, blend)
	return at

static func mesh(root_plan: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	append_root(tool, root_plan)
	return tool.commit()

## The growth shader reads longitudinal bark UVs and per-vertex reveal progress.
static func append_root(tool: SurfaceTool, root_plan: Dictionary, first_vertex := 0) -> int:
	var main: Array[Vector3] = root_plan.main
	var bark_u: float = root_plan.get("bark_u",0.)
	var bark_distance: float = root_plan.get("bark_distance",0.)
	var span := maxf(.001,_arc_length(main,main.size()-1))
	var age: int = root_plan.get("visual_stage",-1)
	var next := _sweep(tool, main, root_plan.radius, 0.0, MAIN_REVEAL, 15, first_vertex, root_plan.get("flow_start",0.0),bark_u,bark_distance,root_plan.get("buttress",false),age)
	for branch: Dictionary in root_plan.branches:
		var join := clampi(branch.join,0,main.size()-1)
		var start := MAIN_REVEAL * _arc_length(main,join) / span
		next = _sweep(tool, branch.points, branch.radius, start, minf(start + 0.095, 1.0), 8, next, branch.get("flow_start",0.0),bark_u,bark_distance+branch.get("flow_start",0.)-root_plan.get("flow_start",0.),false,age)
	return next

static func _sweep(tool: SurfaceTool, path: Array[Vector3], width: float, from: float, to: float, sides: int, first_vertex: int, flow_start: float, bark_u: float, bark_distance: float, buttress := false, age := -1) -> int:
	var length := 0.0
	var span := maxf(.001,_arc_length(path,path.size()-1))
	var stride := sides + 1 # The bark UV wraps at this seam.
	for i in path.size():
		if i > 0:
			length += path[i].distance_to(path[i - 1])
		var t := float(i) / (path.size() - 1)
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var side := tangent.cross(Vector3.UP).normalized()
		var up := side.cross(tangent).normalized()
		var taper := width * maxf(0.025, pow(1.0 - t, 0.86))
		if age >= 0:
			var reach := soil_radius(age)
			var distance := Vector2(path[i].x,path[i].z).length()
			var reveal := lerpf(from,to,length/span)
			var weight := (1.-smoothstep(reach+1.,reach+7.,distance))*(1.-smoothstep(.48,.82,reveal))
			weight *= smoothstep(-.38,-.03,path[i].y)
			taper *= 1.+ROOT_WIDTH_GAINS[age]*weight
		# The end ring stays inside the bark. Its shoulders emerge gradually.
		if buttress: taper *= lerpf(.18,1.,smoothstep(0.,width*1.8,length))
		for j in stride:
			var around := float(j) / sides
			var angle := TAU * (j % sides) / sides
			var rib := 1.0 + 0.14 * cos(angle * 5.0 + t * 8.0) + 0.06 * sin(angle * 7.0 - t * 5.0)
			var radial := side * cos(angle) + up * sin(angle) * 0.76
			var shade := 0.26 + 0.17 * sin(around * TAU * 5.0 + length * 0.9)
			var pigment := Color("#382923").lerp(Color("#77543e"), shade).srgb_to_linear()
			pigment.a = lerpf(from, to, length/span)
			tool.set_color(pigment)
			tool.set_uv(Vector2(around, bark_distance+length))
			tool.set_uv2(Vector2(flow_start+length,bark_u))
			var surface_normal:=radial.normalized()
			var around_tangent:=(-side*sin(angle)+up*cos(angle)*.76).slide(surface_normal).normalized()
			tool.set_tangent(Plane(around_tangent,-1.))
			tool.set_normal(surface_normal)
			tool.add_vertex(path[i] + radial * taper * rib)
			if i > 0 and j < sides:
				var prev := first_vertex + (i - 1) * stride + j
				tool.add_index(prev)
				tool.add_index(prev + 1)
				tool.add_index(prev + stride + 1)
				tool.add_index(prev)
				tool.add_index(prev + stride + 1)
				tool.add_index(prev + stride)
	return first_vertex + path.size() * stride
