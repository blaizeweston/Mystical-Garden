extends Node3D
## Absolute-time posing for both comparison panes. The demonstration resin is
## a local mesh instance. Live loose drops remain with the world renderer.
const Art = preload("res://hookthief_presentation.gd")
const ACTIONS := {"grab":"Grab and toss", "miss":"Withdrawn drop", "escape":"Loaded escape", "rake":"Cutoff rake"}
var rig := Art.new()
var prop := MeshInstance3D.new()

func _ready() -> void:
	rig.install(self)
	rotation.y = 1.30
	prop.mesh = rig.socket.get_child(0).mesh
	prop.material_override = rig.skin
	prop.position = Vector3(0.,.135,1.072)
	add_child(prop)

func duration(action: String) -> float:
	return 3. if action=="escape" else 2.65

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.skin.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String, time: float) -> void:
	var t := time-.4
	var windup := float(Art.Catalog.get_kind(16).windup)*.001 if action=="rake" else Art.GRAB_SECONDS
	var phase := clampf(t/windup,0.,1.)
	var age := t-windup
	prop.visible = (action=="grab" and age<0.) or (action=="miss" and phase<.62)
	var loaded := action in ["escape","rake"] or (action=="grab" and age>=0.)
	var pose := ""
	var stride := -1.
	if action=="escape":
		stride = time*preload("res://thief_escape.gd").RUN_SPEED/Art.STRIDE
	elif action=="rake":
		if t>=0. and age<.42:pose = "rake"
	elif t>=0. and age<(.8 if loaded else .28):
		pose = "grab"
	rig.sample(pose,phase,age,loaded,time,stride)
