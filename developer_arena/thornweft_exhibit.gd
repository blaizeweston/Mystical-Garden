extends Node3D
## Private animation comparison using the very same mesh and ground
## presenter as live combat. The authoritative path helpers are pure.
const Art=preload("res://thornweft_presentation.gd")
const Ground=preload("res://thornweft_runner_visual.gd")
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
const Paths=preload("res://enemy_runner_paths.gd")
const Marks=preload("res://enemy_move_feedback.gd")
const ACTIONS={"idle":"Idle","straight":"Straight runner","arc":"Arc runner","wave":"Wave runner"}
const WARN:=1.0
var rig:Node3D
var ground:Node3D
var boundary:=ImmediateMesh.new()
var marker:MeshInstance3D
var marker_material:=StandardMaterial3D.new()
var clock:=0.

func _ready()->void:
	rig=Art.new();add_child(rig)
	ground=Ground.new();add_child(ground)
	marker=MeshInstance3D.new();marker.mesh=boundary
	marker_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	marker_material.no_depth_test=true
	marker.material_override=marker_material;marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	seek("idle",0.)

func duration(action:String)->float:
	return 2. if action=="idle" else WARN+float(Runner.total_ms(Paths.config()))*.001

func configure_styles(_shaders:Dictionary,_particles:Dictionary)->void:
	# Bark is the imported texture; the runner is opaque geometry. No
	# independent shader or particle override is published for this enemy.
	pass

func seek(action:String,time:float)->void:
	clock=clampf(time,0.,duration(action))
	if action=="idle":
		rig.pose_event({},Vector3.ZERO,1./60.,false,clock);ground.clear();boundary.clear_surfaces();return
	var shape:=Runner.PATTERNS.find(action)
	var path:=Runner.points(Vector2.ZERO,Vector2(0,3.7),shape,3.7,false)
	var elapsed:float=(clock-WARN)*1000.
	var spec:=Paths.config()
	var phase:=0 if elapsed<0. else Runner.phase(elapsed,spec)
	var starts:=[-WARN*1000.,0.,float(spec.advance_ms),float(spec.advance_ms+spec.settled_ms),float(Runner.total_ms(spec))]
	var spans:=[WARN*1000.,float(spec.advance_ms),float(spec.settled_ms),float(spec.retract_ms),1.]
	var event:={"runner_phase":phase,"runner_progress":clampf((elapsed-starts[phase])/spans[phase],0.,1.),"runner_points":Paths.transport(path),"runner_length":Runner.length(path) if phase==0 else Runner.visible_length(path,elapsed,spec),"width":.56}
	var heading:Vector3=Art.path_heading(event,1.)
	rig.rotation.y=atan2(heading.x,heading.z)
	rig.pose_event(event,Vector3.ZERO,1./60.)
	ground.sample(event,Vector3.ZERO,20.)
	boundary.clear_surfaces()
	if phase==4 or float(event.runner_length)<.001:return
	marker_material.albedo_color=Color(["#e9bd87","#e5ce83","#b7ce78","#80754c"][phase])
	marker_material.no_depth_test=phase<3
	boundary.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	Marks.paint_runner_path(self,boundary,event,Vector3.ZERO,20.)
	boundary.surface_end()

func ribbon(mesh:ImmediateMesh,a:Vector3,b:Vector3,width:float)->void:
	var side:Vector3=(b-a).cross(Vector3.UP).normalized()*width*.5
	if side.length_squared()<.00001:side=Vector3.RIGHT*width*.5
	for vertex in [a-side,a+side,b+side,a-side,b+side,b-side]:mesh.surface_add_vertex(vertex)
