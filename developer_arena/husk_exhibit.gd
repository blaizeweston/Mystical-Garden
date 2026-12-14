extends Node3D
## Review both in-place skins. Travel and flight here are studio paths only.
const Art = preload("res://husk_presentation.gd")
const ACTIONS := {"hatch":"Open and hatch","walk":"Walking roots","run":"Stalkling scurry","lunge":"Coil and spring"}
var rig := Art.new()
var child := Art.new()

func _ready() -> void:
	add_child(rig)
	child.runner = true
	add_child(child)

func duration(action: String) -> float:
	match action:
		"hatch": return 95./24.
		"walk": return 59./24.
		"run": return 40./24.
	return 66./24.

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	for actor in [rig,child]:
		actor.skin.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String,time: float) -> void:
	var frames := time*24.
	rig.visible = action in ["walk","hatch"]
	child.visible = not rig.visible
	rig.rotation.y = atan2(.85,.525)
	rig.position = Vector3.ZERO
	child.rotation.y = atan2(1.,.137)
	child.scale = Vector3.ONE
	match action:
		"walk":
			var t := clampf((10.+frames-13.)/51.,0.,1.)
			rig.position = Vector3(.85,0,.525).normalized()*(t-.5-.085*sin(TAU*t))*1.64
			rig.sample(10.+frames)
		"hatch":
			var frame := 66.+frames
			rig.position.x = -.68
			rig.sample(frame)
			child.visible = frame>=109.
			child.position = Vector3(1.22,0.,.8)
			child.scale = Vector3.ONE*maxf(.001,smoothstep(108.,119.,frame))
			child.sample(minf(frame,140.))
		"run":
			var t := clampf((140.+frames-142.)/34.,0.,1.)
			child.position = Vector3(1.,0,.137).normalized()*(t-.5-.091*sin(TAU*t))*1.29
			child.sample(140.+frames)
		"lunge":
			var t := clampf((180.+frames-201.)/14.,0.,1.)
			child.position = Vector3(1.,0,.137).normalized()*(t-.5)*1.82 + Vector3.UP*2.18*t*(1.-t)
			child.sample(180.+frames)
