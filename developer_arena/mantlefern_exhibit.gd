extends Node3D
## Frame-addressable presentation only. No enemy, casts or sight blockers.
const Art = preload("res://mantlefern_presentation.gd")
const ACTIONS := {"curtain":"Spread and collapse", "side":"Side profile"}
var rig := Art.new()

func _ready() -> void:
	rig.install(self)
	seek("curtain",0.)

func duration(_action: String) -> float:
	return 5.

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.surface.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String, time: float) -> void:
	rotation.y = -1.12 if action=="side" else .15
	var t := clampf(time,0.,duration(action))
	var active := t>=.6+rig.windup and t<3.
	var fall := (t-3.)*1000./Art.Screen.RECOVERY_MS
	var opening := clampf((t-.6)/rig.windup,0.,1.) if t<3. else 0.
	rig.sample(opening,active,fall,t)
