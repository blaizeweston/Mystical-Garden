extends Node3D
## Compare the imported poses and the real warning painter without a combat world.
const Art = preload("res://gravegraft_presentation.gd")
const Painter = preload("res://enemy_move_feedback.gd")
const ACTIONS := {"rite":"Reanimation tether", "interrupt":"Interrupted tether", "lash":"Desperate lash"}
var rig := Art.new()
var thread := ImmediateMesh.new()
var amber := StandardMaterial3D.new()

func _ready() -> void:
	rig.install(self)
	rotation.y = 1.36
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.cull_mode = BaseMaterial3D.CULL_DISABLED
	amber.albedo_color = Color("#efce94")
	var marker := MeshInstance3D.new()
	marker.mesh = thread
	add_child(marker)

func duration(action: String) -> float:
	return .5 + (Art.windup()*.62+1. if action=="interrupt" else Art.windup()+Art.recovery())

func configure_styles(shaders: Dictionary, _particles: Dictionary) -> void:
	rig.skin.set_shader_parameter("energy",shaders.get("energy",1.) if shaders.get("enabled",true) else 0.)

func seek(action: String, time: float) -> void:
	var t := time-.5
	var phase := clampf(t/Art.windup(),0.,1.)
	var active := t>=0. and (action!="interrupt" or phase<.62)
	rig.sample(("lash" if action=="lash" else "rite") if active else "",phase,t-Art.windup(),time)
	thread.clear_surfaces()
	if not active or action=="lash" or phase>=1.:return
	thread.surface_begin(Mesh.PRIMITIVE_TRIANGLES,amber)
	Painter.paint_reanimation(self,thread,rig.socket.position,Vector3(0.,.045,2.29),phase,Vector3.ZERO,5.)
	thread.surface_end()

func ribbon(mesh: ImmediateMesh, a: Vector3, b: Vector3, width: float) -> void:
	var side := (b-a).cross(Vector3.UP).normalized()*width*.5
	for v in [a-side,a+side,b+side,a-side,b+side,b-side]:mesh.surface_add_vertex(v)
