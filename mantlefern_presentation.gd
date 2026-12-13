extends Node3D
## Weeping Arch. The screen hint alone holds the bow open. A grasp
## may coexist with it, facing a different point. Neither the fronds
## nor their recovery create contacts, block sight or change readiness.
const SCENE = preload("res://assets/enemies/mantlefern_presentation/weeping_arch.glb")
const SKIN = preload("res://assets/shaders/mantlefern.gdshader")
const Screen = preload("res://mob_sim/abilities/directional_screen.gd")
const Definitions = preload("res://mob_sim/definitions/definition_loader.gd")
enum Key { FOLDED, BRACE, REACH, SCREEN, BUCKLE, REBOUND, DOWN, GATHER }
var surface := ShaderMaterial.new()
var body: MeshInstance3D
var planted := false
var break_start := -1
var held_heading := 0.
var last_sample := -1
var stride := 0.
var windup := Definitions.shared().ability("willow_snare").windup_ms*.001

func install(parent: Node3D) -> void:
	name = "FrondScreen"
	parent.add_child(self)
	var source := SCENE.instantiate()
	add_child(source)
	body = source.get_node("MantlefernBody")
	surface.shader = SKIN
	body.material_override = surface
	# Include the spill in front of the feet, beyond the rest bounds.
	body.custom_aabb = AABB(Vector3(-1.6,-.12,-1.1),Vector3(3.2,3.,3.35))

func _between(a: int, b: int, t: float) -> void:
	for i in body.get_blend_shape_count():
		body.set_blend_shape_value(i, (1.-t if i+1==a else 0.) + (t if i+1==b else 0.))

func sample(opening: float, active: bool, fall: float, time: float, walking := 0., step := 0., grasp := false, flash := false) -> void:
	# The gathered shape is the base mesh. Intermediate poses preserve
	# the trailing outer leaflets and the spring after floor contact.
	if active:
		_between(Key.SCREEN,Key.SCREEN,0.)
	elif fall >= 0.:
		if fall < .16:
			_between(Key.SCREEN,Key.BUCKLE,smoothstep(0.,.16,fall))
		elif fall < .31:
			_between(Key.BUCKLE,Key.REBOUND,(fall-.16)/.15)
		elif fall < .52:
			_between(Key.REBOUND,Key.DOWN,smoothstep(.31,.52,fall))
		elif fall < .78:
			_between(Key.DOWN,Key.GATHER,smoothstep(.52,.78,fall))
		else:
			_between(Key.GATHER,Key.FOLDED,smoothstep(.78,1.,fall))
	elif opening < .4:
		_between(Key.FOLDED,Key.BRACE,smoothstep(0.,.4,opening))
	elif opening < .73:
		_between(Key.BRACE,Key.REACH,(opening-.4)/.33)
	else:
		_between(Key.REACH,Key.SCREEN,smoothstep(.73,1.,opening))
	surface.set_shader_parameter("seconds",time)
	surface.set_shader_parameter("walking",walking)
	surface.set_shader_parameter("stride",step)
	surface.set_shader_parameter("braced",1. if active else 0.)
	surface.set_shader_parameter("grasping",1. if grasp else 0.)
	surface.set_shader_parameter("flashing",1. if flash else 0.)

func live(cue: Dictionary, at: Vector3, motion: Vector3, pace: float, now: int, flash: bool) -> void:
	var parent: Node3D = get_parent()
	var planting: bool = cue.get("mode","")=="mantle_plant"
	var active := cue.has("screen_direction")
	var opening := 0.
	if active or planting:
		var facing: Vector3 = cue.screen_direction if active else Vector3(cue.target)-at
		held_heading = atan2(facing.x,facing.z)
		break_start = -1
		if planting:
			opening = 1.-clampf(float(cue.remaining)/windup,0.,1.)
	elif planted and now>=last_sample and now-last_sample<Screen.RECOVERY_MS:
		# A real projectile can knock the rootstock back on this frame.
		# Carry the folding bow with it without turning to face recoil.
		break_start = now
	planted = active
	last_sample = now
	var fall := -1.
	if break_start>=0:
		fall = float(now-break_start)/Screen.RECOVERY_MS
		if fall>=1. or fall<0.:
			break_start = -1
			fall = -1.
	var fixed := active or planting or fall>=0.
	if fixed:
		parent.rotation.y = held_heading
	else:
		stride = fposmod(stride+motion.length()*7.,TAU)
	sample(opening,active,fall,now*.001,0. if fixed else pace,stride,cue.get("mode","")=="mantle_grasp",flash)
