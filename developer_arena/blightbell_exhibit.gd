extends Node3D
## Isolated single-bead study. The live count and destinations are supplied
## exclusively by admitted encounter hazards.
const Art := preload("res://blightbell_presentation.gd")
const Venom := preload("res://blightbell_venom.gd")
const ACTIONS := {"idle":"Hanging bell","cast":"High cast · side view"}
var rig := Art.new()
var bead := Venom.new()
var show_bead := true

func _ready() -> void:
	rig.install(self)
	add_child(bead)
	seek("idle",0.)

func duration(action: String) -> float:
	return 5. if action=="cast" else 2.

func configure_styles(shaders: Dictionary, particles: Dictionary) -> void:
	rig.surface.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)
	show_bead=particles.get("enabled",true)

func seek(action: String, time: float) -> void:
	var t:=clampf(time,0.,duration(action))
	rotation.y=1.54 if action=="cast" else -.42
	bead.hide()
	if action=="idle":
		rig.sample(1.+25.*(.5-.5*cos(PI*t)))
		return
	rig.sample(maxf(1.,24.*t))
	if show_bead:
		bead.sample(Venom.SOCKET*Venom.SIZE,Vector3(0,.05,3.6),(t-68./24.)/.85,Vector3.ZERO,10.)
