extends Node3D
## Private frame-matched motion/ember study using the same live rig and particles.
const Art=preload("res://cinderbole_presentation.gd")
const Embers=preload("res://cinderbole_embers.gd")
const ACTIONS={"idle":"Idle coal bed · intact bark","crack1":"Persistent first fissures","crack2":"Persistent second fissures","walk":"Heavy gait and spaced embers","sweep":"Planted frontal bough sweep","rupture1":"First bark rupture","rupture2":"Second bark rupture"}
var rig:Node3D
var patches:Array[Node3D]=[]
var burst:Node3D
var guides:=ImmediateMesh.new()
var guide_mat:=StandardMaterial3D.new()
var clock:=0.

func _ready()->void:
	rig=Art.new();add_child(rig)
	for i in 2:
		var patch=Embers.new();add_child(patch);patches.append(patch)
	burst=Embers.new();add_child(burst)
	guide_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;guide_mat.albedo_color=Color("#d98953")
	var mesh:=MeshInstance3D.new();mesh.mesh=guides;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh)
	seek("idle",0.)

func duration(action:String)->float:
	return 6. if action=="walk" else 3.8 if action=="sweep" else 3.5 if action.begins_with("rupture") else 2.6

func configure_styles(shaders:Dictionary,particles:Dictionary)->void:
	rig.configure_styles(shaders,particles)
	for p in patches:p.configure(particles)
	burst.configure(particles)

func ribbon(a:Vector3,b:Vector3,width:float)->void:
	var side:Vector3=(b-a).cross(Vector3.UP).normalized()*width*.5
	for v in [a-side,a+side,b+side,a-side,b+side,b-side]:guides.surface_add_vertex(v)

func rim(center:Vector3,radius:float,span:float)->void:
	var angle:float=-span*.5
	for i in 32:
		var a:=center+Vector3.BACK.rotated(Vector3.UP,angle+span*i/32.)*radius
		var b:=center+Vector3.BACK.rotated(Vector3.UP,angle+span*(i+1)/32.)*radius
		ribbon(a,b,.043)
	if span<TAU-.01:
		ribbon(center,center+Vector3.BACK.rotated(Vector3.UP,angle)*radius,.043)
		ribbon(center,center+Vector3.BACK.rotated(Vector3.UP,-angle)*radius,.043)

func seek(action:String,time:float)->void:
	clock=clampf(time,0.,duration(action));rig.position=Vector3.ZERO;guides.clear_surfaces()
	for p in patches:p.visible=false
	burst.visible=false
	var cracks:=2 if action in ["crack2","rupture2"] else 1 if action in ["crack1","rupture1"] else 0
	if action=="walk":
		var traveled:=clock*1.25;rig.position.z=traveled-3.75
		rig.pose_at(clock,traveled,1.,"walk",0.,0)
		var drawing:=false
		for index in patches.size():
			var start:=2.+index*2.;var age:=clock-start
			if age<0. or age>=2.6:continue
			var center:=Vector3(0,.02,(index+1)*2.5-3.75)
			patches[index].visible=true;patches[index].patch(center,.65,age>=.4,2.6-age,2.2,age,Vector3.ZERO,100.)
			if not drawing:guides.surface_begin(Mesh.PRIMITIVE_TRIANGLES,guide_mat);drawing=true
			rim(center,.65,TAU)
		if drawing:guides.surface_end()
	elif action=="sweep":
		if clock<1.5:
			rig.pose_at(clock,0.,0.,"sweep_tell",clock/1.5,0)
			guides.surface_begin(Mesh.PRIMITIVE_TRIANGLES,guide_mat);rim(Vector3.UP*.04,2.6,2.32);guides.surface_end()
		else:rig.pose_at(clock,0.,0.,"sweep_recovery",(clock-1.5)/2.3,0)
	elif action.begins_with("rupture"):
		if clock<1.2:
			rig.pose_at(clock,0.,0.,"rupture_tell",clock/1.2,cracks)
			guides.surface_begin(Mesh.PRIMITIVE_TRIANGLES,guide_mat);rim(Vector3.UP*.04,3.2,TAU);guides.surface_end()
		else:
			var age:=clock-1.2;rig.pose_at(clock,0.,0.,"rupture_recovery",age/2.3,cracks)
			if age<.42:burst.visible=true;burst.rupture(Vector3.ZERO,3.2,age/.42,Vector3.ZERO,100.)
	else:rig.pose_at(clock,0.,0.,"idle",0.,cracks)
