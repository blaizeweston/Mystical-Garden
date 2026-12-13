extends Node3D
## Deterministic inspection poses. The production field is never created here.
const Art = preload("res://pollenveil_presentation.gd")
const ACTIONS := {"movement":"Movement pollen","recovery":"Recovery pollen","slow":"Slowing pollen"}
var rig := Art.new()

func _ready() -> void:
	rig.install(self)
	seek("movement",0.)

func duration(_action: String) -> float:
	return 6.

func configure_styles(shaders: Dictionary, particles: Dictionary) -> void:
	rig.surface.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)
	rig.use_motes = particles.get("enabled",true)

func seek(action: String, time: float) -> void:
	rig.set_strain(ACTIONS.keys().find(action))
	var t := clampf(time,0.,duration(action))
	var spread := smoothstep(1.36,2.28,t)*(1.-smoothstep(4.76,5.55,t))
	var pace := 1.-smoothstep(1.13,1.53,t)+smoothstep(5.29,5.92,t)
	rig.sample(spread,t*.5+.25,pace,t,t>=2.12 and t<4.76)
