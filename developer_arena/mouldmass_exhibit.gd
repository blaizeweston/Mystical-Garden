extends Node3D
## The isolated viewer scrubs a reference-length rush in place. In the
## encounter, only actual host hints can drive the extended pose.
const Art := preload("res://mouldmass_presentation.gd")
const ACTIONS := {"idle":"Rootglass", "wake":"Break disguise", "rush":"Gather, rush and recover"}
const WIND := 1.1
const TRAVEL := .9
const RECOVER := 2.1
var rig := Art.new()

func _ready() -> void:
	rig.install(self)
	seek("idle",0.)

func duration(action: String) -> float:
	return WIND + TRAVEL + RECOVER if action == "rush" else 2.

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	var wet: float = shaders.get("energy",1.) if shaders.get("enabled",true) else 0.
	rig.surface.set_shader_parameter("wet",wet)

func seek(action: String, time: float) -> void:
	var t := clampf(time,0.,duration(action))
	position.z = 0.
	if action == "wake":
		rig.sample(clampf((t-.4)/.65,0.,1.),0.,t)
	elif action == "rush" and t >= WIND:
		var travel := clampf((t-WIND)/TRAVEL,0.,1.)
		var recover := clampf((t-WIND-TRAVEL)/RECOVER,0.,1.)
		var distance := 4. * travel * (1.-recover)
		var depth := .51 if travel < 1. else 0.
		position.z = .5 * distance
		rig.sample(1.,0.,t,0.,false,1.6,maxf(depth,distance)+depth,depth,depth*2.)
	else:
		rig.sample(1.,smoothstep(0.,WIND,t) if action == "rush" else 0.,t)
