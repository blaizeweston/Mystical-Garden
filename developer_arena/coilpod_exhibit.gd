extends Node3D
## Two independent authored lashes, sampled without combat or wall time.
const Art = preload("res://coilpod_presentation.gd")
const ACTIONS := {"upper":"Upper tendril · left lash", "middle":"Middle tendril · right lash"}
var rig := Art.new()

func _ready() -> void:
	rig.install(self)
	seek("upper",0.)

func duration(action: String) -> float:
	var ability := rig.right if action=="middle" else rig.left
	return 1.+(ability.windup_ms+ability.recovery_ms)*.001

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.surface.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String, time: float) -> void:
	var second := action=="middle"
	var ability := rig.right if second else rig.left
	rotation.y = -.45 if second else 1.36
	var turn := clampf(time,0.,duration(action))-.5
	var windup := ability.windup_ms*.001
	var draw := clampf(turn/windup,0.,1.) if turn<windup else 0.
	var age := turn-windup if turn<windup+ability.recovery_ms*.001 else -1.
	rig.sample(second,draw,age,time)
