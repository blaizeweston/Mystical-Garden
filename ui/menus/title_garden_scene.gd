extends Node3D
## Render-only starting Garden for the title. It owns its lighting and clock.

const Generator := preload("res://assets/terrain_m02/terrain_generator.gd")
const Layout := preload("res://assets/terrain_m02/terrain_feature_layout.gd")
const Enclosure := preload("res://assets/terrain_m02/terrain_enclosure.gd")
const Art := preload("res://assets/terrain_m02/terrain_art_direction.gd")
const Surface := preload("res://assets/terrain_m02/experimental/experiment_terrain_view.gd")
const Garden := preload("res://assets/terrain_m02/garden_expansion.gd")
const Land := preload("res://garden_development_state.gd")
const Canopy := preload("res://garden_canopy.gd")
const Heart := preload("res://assets/terrain_m02/terrain_heart_preview.gd")
const StructureArt := preload("res://assets/structures/structure_art.gd")
const CLEARING := preload("res://assets/terrain_m02/garden_clearing.tres")
const MOTE_COUNT := 28

var _camera: Camera3D
var _ground: ShaderMaterial
var _motes: MultiMesh
var _mote_positions: Array[Vector3] = []


func _ready() -> void:
	_build_garden()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#222b1b")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#a9bb9d")
	world.environment.ambient_light_energy = 0.50
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.0, -37.0, 0.0)
	sun.light_color = Color("#ffddb0")
	sun.light_energy = 1.08
	add_child(sun)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 90.0
	add_child(_camera)
	_camera.make_current()
	_build_motes()


func _build_garden() -> void:
	var cells := Generator.generate(Land.SEED, Land.RADIUS, CLEARING, Surface.Catalog)
	var features := Layout.build(cells, Land.SPACING, Land.RADIUS, Land.SEED, true, true)
	features = Art.placements(Enclosure.build(features, cells, Land.SPACING, Land.SEED, true), 0)
	var garden := Garden.new(cells, features, Land.SPACING, Land.SEED, Land.RADIUS, [], Land.STARTING_MARGIN_M)
	var profile := Art.profile(0)
	var enclosure := garden.enclosure_support()
	var perimeter := PackedFloat32Array()
	var outline := PackedVector2Array()
	for i in enclosure.size():
		var direction := Vector2.from_angle(TAU * float(i) / enclosure.size())
		var radius := Garden.edge_distance(garden.outline, direction)
		outline.append(direction * radius)
		perimeter.append_array([radius, radius, enclosure[i], 0.0])
	var rim := Image.create_from_data(enclosure.size(), 1, false, Image.FORMAT_RGBAF, perimeter.to_byte_array())

	_ground = Surface.material(cells, features, Land.SEED, Land.RADIUS, Land.SPACING)
	_ground.set_shader_parameter("art_mode", 1)
	_ground.set_shader_parameter("garden_frontier", true)
	_ground.set_shader_parameter("garden_perimeter", ImageTexture.create_from_image(rim))
	_ground.set_shader_parameter("garden_reveal", 1.0)
	_ground.set_shader_parameter("scenic_cover", Vector3(0.10, 0.89, 0.01))
	_ground.set_shader_parameter("botanical_ground", profile.ground)
	_ground.set_shader_parameter("botanical_water", profile.water)
	Surface.plane(self, _ground, 43.0)

	var scenery := Surface.Features.new()
	add_child(scenery)
	var visible_features := features.duplicate()
	visible_features.plants = features.plants.filter(func(plant): return Geometry2D.is_point_in_polygon(plant.center, outline))
	visible_features.rocks = features.rocks.filter(func(rock): return Geometry2D.is_point_in_polygon(rock.center, outline))
	scenery.rebuild(visible_features, profile, 0)
	var canopy := Canopy.new()
	add_child(canopy)
	canopy.configure(outline)

	var heart := Heart.new()
	heart.sculpt_only = true
	add_child(heart)
	heart.apply_scar_ambient({}, false)
	heart.set_process(false) # The title never advances to another Heart stage.
	var entrance: Vector2 = garden.landmarks.wilds_entrance.center
	var gate := Node3D.new()
	gate.position = Vector3(entrance.x, 0.0, entrance.y)
	add_child(gate)
	StructureArt.mount(gate, "wilds_gate")


func _build_motes() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
void fragment() {
	float radius = length(UV - vec2(0.5)) * 2.0;
	float glow = 1.0 - smoothstep(0.06, 1.0, radius);
	ALBEDO = mix(vec3(0.91, 0.58, 0.20), vec3(1.0, 0.93, 0.62), glow);
	ALPHA = glow * glow * 0.80;
}
"""
	var glow := ShaderMaterial.new()
	glow.shader = shader
	var quad := QuadMesh.new()
	quad.material = glow
	_motes = MultiMesh.new()
	_motes.transform_format = MultiMesh.TRANSFORM_3D
	_motes.mesh = quad
	_motes.instance_count = MOTE_COUNT
	var scatter := RandomNumberGenerator.new()
	scatter.seed = Land.SEED
	for i in MOTE_COUNT:
		_mote_positions.append(Vector3(scatter.randf_range(-7.5, 10.5),
			scatter.randf_range(0.52, 2.5), scatter.randf_range(-6.0, 7.2)))
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = _motes
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)


func frame(time: float, aspect: float) -> void:
	var width := maxf(19.5, 13.8 * aspect)
	_camera.size = width / aspect
	var focus := Vector3(0.24 + sin(time * 0.23) * 0.42, 0.32, 0.75 + sin(time * 0.18) * 0.35)
	var offset := Vector3(3.4, 13.8, 14.2).rotated(Vector3.UP, sin(time * 0.13) * 0.043)
	_camera.position = focus + offset
	_camera.look_at(focus)
	_ground.set_shader_parameter("scenic_water_clock", time)
	for i in MOTE_COUNT:
		var phase := float(i) * 2.39996
		var hover := Vector3(sin(time * 0.54 + phase) * 0.60,
			sin(time * 0.87 + phase) * 0.26, cos(time * 0.38 + phase) * 0.58)
		var radius := 0.13 + 0.090 * sin(time * 1.24 + phase)
		_motes.set_instance_transform(i, Transform3D(_camera.basis.scaled(Vector3.ONE * radius), _mote_positions[i] + hover))
