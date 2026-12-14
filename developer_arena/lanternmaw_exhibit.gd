extends Node3D
## Native presentation only. The preview has no combat world or harvestable lure.
const Art = preload("res://lanternmaw_presentation.gd")
const ACTIONS := {"rise":"False moss and reveal", "pull":"Lantern pull", "bite":"Pitcher bite"}
var rig := Art.new()
var parts: Dictionary

func _ready() -> void:
	rig.install(self)
	parts=Art.make_appendage(preload("res://plant_growth_models.gd").build("lantern_moss",3,false))
	add_child(parts.root)
	rotation.y=1.44
	seek("rise",0.)

func duration(action: String) -> float:
	if action=="rise":return Art.RISE+1.65
	var recovery:float=float(Art.Definitions.shared().ability("lantern_lure_bite").recovery_ms)*.001 if action=="bite" else float(Art.Catalog.get_kind(Art.Lure.KIND).recovery)*.001
	return .5+Art.windup(action=="bite")+recovery

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	var energy: float=shaders.get("energy",1.) if shaders.get("enabled",true) else 0.
	rig.skin.set_shader_parameter("energy",energy)
	parts.skin.set_shader_parameter("energy",energy)

func seek(action: String, time: float) -> void:
	var t:=time-.5
	if action=="rise":
		rig.sample(clampf(t/Art.RISE,0.,1.),0.,0.,-1.,false,time)
	else:
		var bite:=action=="bite"
		var wait:=Art.windup(bite)
		var draw:=clampf(t/wait,0.,1.) if t<wait else 0.
		rig.sample(1.,0. if bite else draw,draw if bite else 0.,t-wait,bite,time)
	rig.pose_appendage(parts,Vector3.BACK*1.93,action=="rise" and t<0.)
