extends Node3D
## In-place study. The live encounter owns travel, terrain checks and hits.
const Art = preload("res://seamroot_presentation.gd")
const ACTIONS := {"burrow":"Dive and emerge", "lash":"Braided root lash", "crawl":"Crawl"}
var rig := Art.new()

func _ready() -> void:
	rig.install(self)
	seek("burrow",0.)

func duration(action: String) -> float:
	if action=="crawl":return 3.
	var arc := action=="lash"
	return 1.+rig.windup(arc)+rig.recovery_time(arc)

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.surface.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String, time: float) -> void:
	rotation.y = 1.54
	rig.stride = 0.
	if action=="crawl":
		rig.stride = time*TAU
		rig.sample(false,0.,-1.,time,1.)
		return
	var arc := action=="lash"
	var turn := clampf(time,0.,duration(action))-.5
	var windup := rig.windup(arc)
	var draw := clampf(turn/windup,0.,1.) if turn<windup else 0.
	var age := turn-windup if turn<windup+rig.recovery_time(arc) else -1.
	rig.sample(arc,draw,age,time)
