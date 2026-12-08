extends Node3D
## Local build-only geometry. All positions come from the construction owner.

const Shape = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Build = preload("res://assets/terrain_m02/garden_construction.gd")
const RESERVED := Color("#ffbb65cc")
const WALKING := Color("#b9e4f4b8")
const VALID := Color("#73f3ad")
const INVALID := Color("#ff6f73")
const HEIGHT := 0.12
var reservations := MeshInstance3D.new()
var cursor := MeshInstance3D.new()
var reserved_mesh := ImmediateMesh.new()
var cursor_mesh := ImmediateMesh.new()
var material := StandardMaterial3D.new()
var last_issue := {}
var candidate_outline := PackedVector2Array()
var reserved_shapes: Array = []
var walking_shapes: Array = []

func _ready() -> void:
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true # Keep footprint edges visible beneath tall foliage.
	for node in [reservations, cursor]:
		add_child(node)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reservations.mesh = reserved_mesh
	cursor.mesh = cursor_mesh
	hide()

func begin(model: Build, moving: int) -> void:
	reserved_shapes = model.placement_reservations(moving)
	walking_shapes = model.walking_reservations(moving)
	var edge := model.forest.visible_outline
	var bounds: Rect2 = Shape.shape("garden", "edge", edge).bounds.grow(0.5)
	var clearing := _clearing_outline(edge, bounds)
	reserved_mesh.clear_surfaces()
	reserved_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for border in clearing:
		_outline(reserved_mesh, border, RESERVED, 0.075)
	for feature: Dictionary in reserved_shapes:
		if feature.kind != "thicket" and feature.bounds.intersects(bounds):
			for border in clearing:
				for polygon in Geometry2D.intersect_polygons(Shape.boundary(feature), border):
					_outline(reserved_mesh, polygon, RESERVED, 0.05)
	for feature: Dictionary in walking_shapes:
		if feature.bounds.intersects(bounds):
			for border in clearing:
				for polygon in Geometry2D.intersect_polygons(Shape.boundary(feature), border):
					_outline(reserved_mesh, polygon, WALKING, 0.035)
	reserved_mesh.surface_end()
	show()

func _clearing_outline(edge: PackedVector2Array, bounds: Rect2) -> Array[PackedVector2Array]:
	# Mark a continuous setback at the deepest thicket clearance. The cursor
	# still evaluates each actual blocker, including along the forest edge.
	var setback := 0.0
	for feature: Dictionary in reserved_shapes:
		if feature.kind == "thicket" and feature.bounds.intersects(bounds):
			var distance := Shape.polygon_distance(edge, feature.center)
			setback = maxf(setback, feature.radius + Build.MARGIN - distance)
	var border := Geometry2D.offset_polygon(edge, -setback, Geometry2D.JOIN_ROUND)
	return [edge] if border.is_empty() else border

func preview(model: Build, kind: String, at: Vector2, yaw: float, issue: Dictionary) -> void:
	last_issue = issue
	candidate_outline = Shape.boundary(model.footprint(kind, at, yaw))
	var color := VALID if issue.is_empty() else INVALID
	cursor_mesh.clear_surfaces()
	cursor_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_fill(cursor_mesh, candidate_outline, Color(color, 0.17))
	_outline(cursor_mesh, candidate_outline, color, 0.075)
	_outline(cursor_mesh, Shape.boundary(model.walking_footprint(kind, at, yaw)), WALKING, 0.04)
	var door := model._door_position({"kind":kind,"at":at,"yaw":yaw})
	_outline(cursor_mesh, Shape.boundary(Shape.disk("door","approach",door,Build.WALK_RADIUS)), color, 0.05)
	var blocker: Dictionary = issue.get("blocker", {})
	if not blocker.is_empty():
		var border := Shape.boundary(blocker)
		var padding: float = issue.get("padding",0.0)
		var expanded: Array[PackedVector2Array] = []
		if padding > 0.0:
			expanded = Geometry2D.offset_polygon(border, padding)
		if expanded.is_empty():
			expanded.append(border)
		for points: PackedVector2Array in expanded:
			_outline(cursor_mesh, points, INVALID, 0.10)
	cursor_mesh.surface_end()

func finish() -> void:
	hide()
	reserved_mesh.clear_surfaces()
	cursor_mesh.clear_surfaces()
	reserved_shapes.clear()
	walking_shapes.clear()
	candidate_outline.clear()
	last_issue = {}

func _point(mesh: ImmediateMesh, point: Vector2, color: Color) -> void:
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(Vector3(point.x,HEIGHT,point.y))

func _outline(mesh: ImmediateMesh, points: PackedVector2Array, color: Color, width: float) -> void:
	var loop := _stroke_path(points, width)
	var count := loop.size()
	if count < 3:
		return
	var offsets := PackedVector2Array()
	for i in count:
		var point := loop[i]
		var incoming := (point - loop[(i + count - 1) % count]).normalized().orthogonal()
		var outgoing := (loop[(i + 1) % count] - point).normalized().orthogonal()
		var bisector := (incoming + outgoing).normalized()
		offsets.append(bisector / maxf(bisector.dot(outgoing), 0.5) if not bisector.is_zero_approx() else outgoing)
	var half_core := 0.35 * width
	var half_fringe := 0.78 * width
	var lanes := [-half_fringe, -half_core, half_core, half_fringe]
	var transparent := Color(color, 0.0)
	var tints := [transparent, color, color, transparent]
	for i in count:
		var next := (i + 1) % count
		for lane in 3:
			var low: float = lanes[lane]
			var high: float = lanes[lane + 1]
			var tint_low: Color = tints[lane]
			var tint_high: Color = tints[lane + 1]
			var a := loop[i] + offsets[i] * low
			var b := loop[next] + offsets[next] * low
			var c := loop[next] + offsets[next] * high
			var d := loop[i] + offsets[i] * high
			_point(mesh, a, tint_low)
			_point(mesh, b, tint_low)
			_point(mesh, c, tint_high)
			_point(mesh, a, tint_low)
			_point(mesh, c, tint_high)
			_point(mesh, d, tint_high)

func _stroke_path(points: PackedVector2Array, width: float) -> PackedVector2Array:
	# Round within the width of the stroke. Placement and blocker queries
	# still receive the original polygons from the construction owner.
	var clean := PackedVector2Array()
	for point in points:
		if clean.is_empty() or not clean[-1].is_equal_approx(point):
			clean.append(point)
	if clean.size() > 1 and clean[0].is_equal_approx(clean[-1]):
		clean.remove_at(clean.size() - 1)
	var rounded := PackedVector2Array()
	var count := clean.size()
	if count < 3:
		return rounded
	for i in count:
		var point := clean[i]
		var incoming := point - clean[(i + count - 1) % count]
		var outgoing := clean[(i + 1) % count] - point
		if incoming.normalized().dot(outgoing.normalized()) > 0.985:
			rounded.append(point)
			continue
		var trim := minf(width * 0.55, minf(incoming.length(), outgoing.length()) * 0.22)
		var start := point - incoming.normalized() * trim
		var end := point + outgoing.normalized() * trim
		for sample in 5:
			var t := sample / 4.0
			rounded.append(start.lerp(point, t).lerp(point.lerp(end, t), t))
	return rounded

func _fill(mesh: ImmediateMesh, points: PackedVector2Array, color: Color) -> void:
	for index in Geometry2D.triangulate_polygon(points):
		_point(mesh,points[index],color)
