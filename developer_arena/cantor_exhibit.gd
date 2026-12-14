extends Node3D
## Sample the authored fan of directions in the lab. Live calls follow the warning.
const Art = preload("res://cantor_presentation.gd")
const ACTIONS := {"walk":"Walking roots","solo":"Sonic pulse","chain":"Reed chain","chorus":"Charged chorus"}
var rig := Art.new()

func _ready() -> void:
	add_child(rig)
	rig.rotation.y = deg_to_rad(58.)

func duration(action: String) -> float:
	match action:
		"walk": return 39./24.
		"solo": return 103./24.
		"chain": return 99./24.
	return 115./24.

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.skin.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String,time: float) -> void:
	if action=="walk":
		rig.walk(Art.STEP*time*24./39.)
		return
	var index := 0 if action=="solo" else 4 if action=="chorus" else 1
	var frame: float = Art.GATHER[index]+time*24.
	if action=="chain":
		if frame>=Art.GATHER[3]: index=3
		elif frame>=Art.GATHER[2]: index=2
	rig.sample(frame,index)
