extends Node3D
## One set of local poses for all three bellcap strains. Only the published
## field bit can sustain the live plume. The visible flower owns no timer
## for the field, escort selection or recipient tests.
const Support = preload("res://mob_sim/abilities/sustained_support.gd")
const SCENE = preload("res://assets/enemies/pollenveil_presentation/lace_wake.glb")
const SKIN = preload("res://assets/shaders/pollenveil.gdshader")
const PINNAE = preload("res://assets/enemies/pollenveil_presentation/pinnae.png")
const SIZE := .78
const STRIDE := .74
static var grains: ArrayMesh
var surface := ShaderMaterial.new()
var roots: MeshInstance3D
var flower: MeshInstance3D
var charge := MeshInstance3D.new()
var strain := -1
var opening := 0.
var travel := 0.
var walking := 0.
var use_motes := true

# One shared batch of lightweight grains. Its offsets are evaluated in the
# shader against explicit presentation time, including backwards seeks.
static func _pollen() -> ArrayMesh:
	if grains != null:
		return grains
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		var seed := Vector2(fposmod(i*.618034,1.),fposmod(i*.414214,1.))
		for pole: Vector3 in [Vector3.UP,Vector3.DOWN]:
			for j in 4:
				for point: Vector3 in [pole,Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5),Vector3.RIGHT.rotated(Vector3.UP,(j+1)*PI*.5)]:
					batch.set_uv(seed)
					batch.set_uv2(Vector2(6./16.,0.))
					batch.set_normal(point)
					batch.add_vertex(point)
	grains = batch.commit()
	return grains

func install(parent: Node3D) -> void:
	name = "PollenCrown"
	parent.add_child(self)
	scale = Vector3.ONE * SIZE
	# Local -X is the leading edge in the Blender study. Stage faces +Z.
	rotation.y = PI*.5
	# Give stationary arrivals a three-quarter view until Stage receives travel.
	parent.rotation.y = -PI*.5 + .38
	var source := SCENE.instantiate()
	add_child(source)
	roots = source.get_node("PlantingRoots")
	flower = source.get_node("Corolla")
	charge.name = "PollenCharge"
	charge.mesh = _pollen()
	charge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(charge)
	surface.shader = SKIN
	surface.set_shader_parameter("pinnae",PINNAE)
	for piece: MeshInstance3D in [roots,flower,charge]:
		piece.material_override = surface
		piece.custom_aabb = AABB(Vector3(-1.8,-1.6,-1.8), Vector3(3.6,3.5,3.6))
	set_strain(0)
	sample(0.,0.,0.,0.,false)

func set_strain(value: int) -> void:
	if strain == value or not Support.valid_strain(value):
		return
	strain = value
	surface.set_shader_parameter("strain",value)
	surface.set_shader_parameter("pollen_tint",Color(Support.COLORS[strain]))

func sample(spread: float, stride: float, pace: float, seconds: float, active: bool, windup := 0., hit := false) -> void:
	var walk := (1.-spread)*pace
	var step := fposmod(stride,1.)*4.
	for i in 4:
		var distance := absf(step-i)
		var weight := maxf(0.,1.-minf(distance,4.-distance))
		roots.set_blend_shape_value(i,walk*weight)
	var sway := sin(TAU*seconds*.5)
	var lift := walk*(.83+.16*cos(step*PI))*(1.-windup)
	flower.position = Vector3(.016-.115*lift,1.46+.12*lift,-.022*lift)
	flower.rotation = Vector3(.155+.045*spread+.025*sway,-.035*sway,.12*lift)
	flower.set_blend_shape_value(0,1.-spread)
	flower.set_blend_shape_value(1,.74*sway)
	flower.set_blend_shape_value(2,walk*(.9+.085*sway))
	charge.transform = flower.transform
	charge.visible = use_motes and (active or windup>0.)
	surface.set_shader_parameter("seconds",seconds)
	surface.set_shader_parameter("strength",maxf(float(active),windup))
	surface.set_shader_parameter("flashing",float(hit))

func live(motion: Vector3, delta: float, active: bool, now: int, hit: bool) -> void:
	var distance := Vector2(motion.x,motion.z).length()
	var step_length := maxf(.01,STRIDE*global_basis.x.length())
	if not active:
		travel = fposmod(travel+distance/step_length,1.)
	walking = move_toward(walking,float(not active and distance>.0001),delta*9.)
	opening = move_toward(opening,float(active),delta*2.9)
	sample(smoothstep(0.,1.,opening),travel,walking,now*.001,active,0.,hit)
