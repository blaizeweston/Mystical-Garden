extends Node3D
## Ivory Rift. The shell opens on either real warning. Only a witnessed
## transition into recovery plays a lash. A restored recovery is exposed
## without synthesizing a second strike.
const SCENE = preload("res://assets/enemies/coilpod_presentation/ivory_rift.glb")
const SKIN = preload("res://assets/shaders/coilpod.gdshader")
const Definitions = preload("res://mob_sim/definitions/definition_loader.gd")
enum Key { SEALED, SPLIT, UPPER_COIL, UPPER_LEAD, UPPER_HIT, UPPER_CROSS, UPPER_RETURN,
	EXPOSED, MIDDLE_COIL, MIDDLE_LEAD, MIDDLE_HIT, MIDDLE_CROSS, MIDDLE_RETURN }
const NOMINAL := Vector2(2.4,1.35) # Dimensions of the authored poses, in metres and radians.
var surface := ShaderMaterial.new()
var body: MeshInstance3D
var left := Definitions.shared().ability("hollowback_stomp")
var right := Definitions.shared().ability("hollowback_right_lash")
var held_heading := 0.
var pending := false
var middle := false
var released := -1
var fit := Vector2.ONE
var stride := 0.

func install(parent: Node3D) -> void:
	name = "IvoryRift"
	parent.add_child(self)
	var source := SCENE.instantiate()
	add_child(source)
	body = source.get_node("CoilpodBody")
	surface.shader = SKIN
	body.material_override = surface
	body.custom_aabb = AABB(Vector3(-2.6,-.2,-1.4),Vector3(5.2,2.8,5.))

func _between(a: int, b: int, t: float) -> void:
	for i in body.get_blend_shape_count():
		body.set_blend_shape_value(i,(1.-t if i+1==a else 0.)+(t if i+1==b else 0.))

func sample(second: bool, draw: float, age: float, time: float, walking := 0., flash := false) -> void:
	var first := Key.MIDDLE_COIL if second else Key.UPPER_COIL
	var strike := 0.
	if age >= 0.:
		# Follow through, pull the tip back first, then hold the vulnerable kernel.
		if age < .045:
			_between(first+1,first+2,age/.045)
		elif age < .125:
			_between(first+2,first+3,(age-.045)/.08)
		elif age < .26:
			_between(first+3,first+4,smoothstep(.125,.26,age))
		else:
			_between(first+4,Key.EXPOSED,smoothstep(.26,.55,age))
		strike = 1.-smoothstep(.125,.26,age)
	elif draw > 0.:
		if draw < .55:
			_between(Key.SEALED,Key.SPLIT,.66+.34*smoothstep(0.,.50,draw))
		elif draw < .92:
			_between(Key.SPLIT,first,smoothstep(.55,.92,draw))
		else:
			# Let the curl start unwinding just before contact. The tip
			# only reaches the warning edge on the actual release.
			strike = .64*smoothstep(.92,1.,draw)
			_between(first,first+1,strike)
	else:
		_between(Key.SEALED,Key.SEALED,0.)
	surface.set_shader_parameter("seconds",time)
	surface.set_shader_parameter("walking",walking)
	surface.set_shader_parameter("stride",stride)
	surface.set_shader_parameter("sector_fit",fit)
	surface.set_shader_parameter("exposed",1. if draw>0. or age>=0. else 0.)
	surface.set_shader_parameter("active_vine",(6. if second else 5.) if draw>0. or (age>=0. and age<.55) else -1.)
	surface.set_shader_parameter("strike",strike)
	surface.set_shader_parameter("flashing",1. if flash else 0.)

func live(cue: Dictionary, recovery: bool, motion: Vector3, pace: float, now: int, flash: bool) -> void:
	var parent: Node3D = get_parent()
	var draw := 0.
	var age := -1.
	if cue.has("coil_sector"):
		middle = cue.mode=="coil_lash_right"
		var direction: Vector3 = cue.target-cue.coil_origin
		held_heading = atan2(direction.x,direction.z)
		var ability := right if middle else left
		draw = clampf(1.-float(cue.remaining)/maxf(.001,float(cue.get("total",ability.windup_ms*.001))),.001,1.)
		fit = Vector2(cue.coil_sector)/NOMINAL
		fit.x /= parent.global_basis.get_scale().x
		pending = true
		released = -1
	elif recovery:
		if pending:released = now
		pending = false
		age = float(now-released)*.001 if released>=0 and now>=released else 1.
	else:
		pending = false
		released = -1
		fit = Vector2.ONE
	if pending or released>=0:parent.rotation.y = held_heading
	var walking := 0.
	if not pending and not recovery:
		stride = fposmod(stride+motion.length()*10.,TAU)
		walking = clampf(pace,0.,1.)
	sample(middle,draw,age,now*.001,walking,flash)
