extends Node3D
## A rest-space bake carries the root fan through the original Blender poses.
## Gameplay supplies every active limit. The private exhibit uses the same sampler.
const SCENE := preload("res://assets/enemies/mouldmass_presentation/rootglass.glb")
const GEL := preload("res://assets/shaders/mouldmass.gdshader")
const AMBER := preload("res://assets/enemies/mouldmass_presentation/rootglass.png")
const ROCK := preload("res://assets/terrain_m02/revised/models/rock_a_Image_0.png")
# Local +Z leads. Measured extrema of the fully extended morph in the GLB.
const REAR := -1.11247
const FRONT := 3.69172
const LEFT := -1.62702
const RIGHT := 1.44928
var body: MeshInstance3D
var stone: MeshInstance3D
var surface := ShaderMaterial.new()
var weights := Vector4.ZERO
static var stone_skin: StandardMaterial3D

func install(model: Node3D) -> void:
	name = "MatBody"
	model.add_child(self)
	var imported := SCENE.instantiate()
	add_child(imported)
	body = imported.find_children("*", "MeshInstance3D", true, false)[0]
	for i in 4:
		assert(body.mesh.get_blend_shape_name(i) == ["Fold","Buckle","Gather","Rush"][i])
	surface.shader = GEL
	surface.set_shader_parameter("amber", AMBER)
	body.material_override = surface
	# A receding stone cap and spreading rim coexist only during the wake.
	stone = MeshInstance3D.new()
	stone.name = "DormantRock"
	stone.mesh = body.mesh
	if stone_skin == null:
		stone_skin = StandardMaterial3D.new()
		stone_skin.albedo_texture = ROCK
		stone_skin.uv1_scale = Vector3(.32,.33,1.)
		stone_skin.uv1_offset = Vector3(.085,.33,0.)
		stone_skin.albedo_color = Color(.63,.6,.54)
		stone_skin.roughness = .92
	stone.material_override = stone_skin
	model.add_child(stone)
	stone.set_blend_shape_value(0, 1.)
	sample(1., 0., 0.)

func _pose(next: Vector4) -> void:
	for i in 4:
		if weights[i] != next[i]:
			body.set_blend_shape_value(i, next[i])
	weights = next

func sample(awake: float, gather: float, time: float, movement := 0., hit := false,
		width := 0., length := 0., ahead := 0., contact := 0.) -> void:
	visible = awake > .01
	stone.visible = awake < .99
	if stone.visible:
		var shrink := smoothstep(.32,1.,awake)
		stone.scale = Vector3(.78,.85,.78) * (1. - .96 * shrink)
	else:
		stone.scale = Vector3.ONE
	if not visible:
		position = Vector3.ZERO
		scale = Vector3.ONE
		_pose(Vector4(1.,0.,0.,0.))
		return
	surface.set_shader_parameter("clock", time)
	surface.set_shader_parameter("flashing", float(hit))
	surface.set_shader_parameter("flow", .25 + movement)
	surface.set_shader_parameter("front_start", 5.)
	if length > .001 and width > .001:
		# Span only the actually occupied strip. During recovery the back
		# catches up to the stationary owner and the contact highlight is gone.
		var reach := 1. if contact > 0. else smoothstep(.64,1.85,length)
		if reach > 0.:
			_pose(Vector4(0.,0.,0.,reach))
			var sx := 2. * width / (RIGHT - LEFT)
			var sz := length / (FRONT - REAR)
			scale = Vector3.ONE.lerp(Vector3(sx,.97,sz),reach)
			position = Vector3(-.5 * (LEFT + RIGHT) * sx,.018,ahead - FRONT * sz) * reach
			if contact > 0.:
				surface.set_shader_parameter("front_start", FRONT - contact / sz)
			return
	var folded := 1. - smoothstep(.12,.51,awake)
	var opening := 1. - smoothstep(.51,1.,awake)
	_pose(Vector4(folded,opening-folded,gather,0.))
	scale = Vector3(1. + gather*.24,1.,1.)
	position = Vector3(0.,.014,0.)

func live_pose(cue: Dictionary, origin: Vector3, awake: float, winding: bool, brace: float,
		time: float, movement: float, hit: bool, parent_scale: float) -> void:
	var model := get_parent() as Node3D
	model.position = Vector3.ZERO
	model.rotation.x = 0.
	model.rotation.z = 0.
	var has_edge := cue.has("mould_head")
	if has_edge or cue.has("mould_tail"):
		var start: Vector3 = cue.get("mould_tail",cue.get("mould_back",origin))
		var finish: Vector3 = cue.get("mould_head",origin)
		var axis := finish - start
		axis.y = 0.
		if axis.length_squared() > .000001:
			model.rotation.y = atan2(axis.x,axis.z)
			# Actor growth never widens a committed path.
			model.scale = model.scale.lerp(Vector3.ONE / parent_scale, 1. if has_edge else smoothstep(.64,1.85,axis.length()))
			var contact := finish.distance_to(cue.mould_back) if has_edge else 0.
			sample(1.,0.,time,0.,hit,cue.mould_width,axis.length(),contact*.5,contact)
			return
	if winding and cue.has("target"):
		var aim:Vector3 = cue.target - origin
		if aim.length_squared() > .00001:
			model.rotation.y = atan2(aim.x,aim.z)
	sample(awake,brace if winding else 0.,time,movement,hit)
