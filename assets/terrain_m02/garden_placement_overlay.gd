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
	reserved_mesh.clear_surfaces()
	reserved_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_outline(reserved_mesh, edge, RESERVED, 0.075)
	for feature: Dictionary in reserved_shapes:
		if feature.bounds.intersects(bounds):
			# Unreclaimed forest is already unavailable. Show only the portion
			# of each reservation that intrudes into the usable clearing.
			for polygon: PackedVector2Array in Geometry2D.intersect_polygons(Shape.boundary(feature),edge):
				_outline(reserved_mesh, polygon, RESERVED, 0.05)
	for feature: Dictionary in walking_shapes:
		if feature.bounds.intersects(bounds):
			for polygon: PackedVector2Array in Geometry2D.intersect_polygons(Shape.boundary(feature),edge):
				_outline(reserved_mesh, polygon, WALKING, 0.035)
	reserved_mesh.surface_end()
	show()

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
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		var side := (b-a).normalized().orthogonal() * width * 0.5
		for point: Vector2 in [a-side,b-side,b+side,a-side,b+side,a+side]:
			_point(mesh,point,color)

func _fill(mesh: ImmediateMesh, points: PackedVector2Array, color: Color) -> void:
	for index in Geometry2D.triangulate_polygon(points):
		_point(mesh,points[index],color)
