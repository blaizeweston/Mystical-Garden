extends Node3D
## Absolute-time samples of the live model. No simulated attack or hit.
const Art = preload("res://windfall_presentation.gd")
const ACTIONS := {"walk":"Dragging stride","sweep":"Log sweep","slam":"Boulder slam and pry"}
var rig := Art.new()

func _ready() -> void:
	add_child(rig)

func duration(action: String) -> float:
	if action=="walk": return 52./24.
	return .4 + (Art.SLAM+2.92 if action=="slam" else Art.SWEEP+1.5)

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.skin.set_shader_parameter("energy", shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String,time: float) -> void:
	if action=="walk":
		rig.walk(Art.STEP*time*24./52.)
		return
	var slam := action=="slam"
	var lead := Art.SLAM if slam else Art.SWEEP
	var elapsed := maxf(0.,time-.4)
	if elapsed<lead:
		rig.windup(slam,elapsed/lead)
	else:
		rig.recovery(slam,elapsed-lead)
