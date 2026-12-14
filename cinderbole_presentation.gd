extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## Pure presentation of the original connected trunk/bough/root mesh. The
## combat clock and captured action select the pose; never move the actor.
const MODEL="res://assets/enemies/cinderbole_presentation/cinderbole_review.glb"
const SHADER=preload("res://assets/enemies/cinderbole_presentation/cinderbole_heat.gdshader")
const MASK="res://assets/enemies/cinderbole_presentation/cinderbole_heat_mask.png"
const Embers=preload("res://cinderbole_embers.gd")
const ROOTS=["RootLeft","RootRight","RootRear"]
const CROWN_REST:=Vector3(.2064,1.692,-.0602)
const BOUGH_REST:=Vector3(1.9436,.3675,.1634)
var skeleton:Skeleton3D
var body:MeshInstance3D
var material:ShaderMaterial
var embers:Node3D
var bones:Dictionary={}
var rest_axes:Dictionary={}
var crown_local:Vector3
var bough_local:Vector3
var crown_position:Vector3
var bough_position:Vector3
var mode:="idle"
var crack_stage:=0
var heat:=0.
var gait_phase:=0.
var _walking_distance:=0.
var _gait_strength:=0.
var _shader_style:Dictionary={}

func _ready()->void:
	var source:Node3D=Sources.scene(MODEL).instantiate();add_child(source)
	skeleton=source.find_children("*","Skeleton3D",true,false)[0]
	body=source.find_children("*","MeshInstance3D",true,false)[0];body.name="CinderboleBody"
	for name in ["Trunk","Bough","BoughTip"]+ROOTS:
		var bone:=skeleton.find_bone(name);bones[name]=bone
		rest_axes[name]=skeleton.get_bone_global_rest(bone).basis.inverse().orthonormalized()
	crown_local=skeleton.get_bone_global_rest(bones.Trunk).affine_inverse()*CROWN_REST
	bough_local=skeleton.get_bone_global_rest(bones.BoughTip).affine_inverse()*BOUGH_REST
	var base:BaseMaterial3D=body.get_active_material(0)
	material=ShaderMaterial.new();material.shader=SHADER
	material.set_shader_parameter("source_albedo",base.albedo_texture)
	material.set_shader_parameter("source_normal",base.normal_texture)
	var orm:Texture2D=base.get("orm_texture") if base is ORMMaterial3D else base.get("roughness_texture")
	if orm==null:orm=base.get("metallic_texture")
	material.set_shader_parameter("source_orm",orm);material.set_shader_parameter("heat_mask",load(MASK))
	body.material_override=material
	embers=Embers.new();embers.name="BodyEmbers";add_child(embers)
	configure_styles({},{})
	pose_at(0.,0.,0.,"idle",0.,0)

func configure_styles(shaders:Dictionary,particles:Dictionary)->void:
	_shader_style=shaders.duplicate()
	var tint:Color=Color("#ff762e")*Color(shaders.get("tint",Color.WHITE))
	material.set_shader_parameter("heat_tint",tint)
	material.set_shader_parameter("intensity",float(shaders.get("energy",1.)) if shaders.get("enabled",true) else 0.)
	embers.configure(particles)

func _rotate(name:String,yaw:float,pitch:=0.,roll:=0.,offset:=Vector3.ZERO)->void:
	var axis:Basis=rest_axes[name]
	var rotation:=Quaternion((axis*Vector3.UP).normalized(),yaw)*Quaternion((axis*Vector3.RIGHT).normalized(),pitch)*Quaternion((axis*Vector3.BACK).normalized(),roll)
	var rest:=skeleton.get_bone_rest(bones[name])
	var parent:=skeleton.get_bone_parent(bones[name])
	skeleton.set_bone_pose_rotation(bones[name],rest.basis.get_rotation_quaternion()*rotation)
	skeleton.set_bone_pose_position(bones[name],rest.origin+(skeleton.get_bone_global_rest(parent).basis.inverse()*offset if parent>=0 else offset))

func _feet(phase:float,walk:float,brace:float)->void:
	for i in ROOTS.size():
		var theta:=phase+float(i)*TAU/3.
		var lift:=maxf(0.,sin(theta))*.115*walk
		var stride:=cos(theta)*.16*walk
		var out:=Vector3([-1.,.7,.05][i],0, [.0,.35,-1.][i])*.035*brace
		_rotate(ROOTS[i],.055*sin(theta)*walk,0.,0.,out+Vector3(0,lift,stride))

## The exact sweep finishes its visible travel at the accepted contact.
## Recovery is the already committed pose followed by a slow lift/settle.
func pose_at(time:float,distance:float,walk:float,action:String,progress:float,cracks:int,hit:=false)->void:
	if skeleton==null:return
	mode=action;crack_stage=clampi(cracks,0,2);heat=0.
	var p:=clampf(progress,0.,1.);gait_phase=distance/1.15*TAU
	var trunk_yaw:=0.;var trunk_pitch:=.055*sin(gait_phase)*walk;var trunk_roll:=.082*sin(gait_phase-.7)*walk
	var bough_yaw:=.10*sin(gait_phase-.65)*walk;var bough_pitch:=.035*cos(gait_phase-.8)*walk
	var tip_yaw:=.12*sin(gait_phase-1.15)*walk;var brace:=0.
	var offset:=Vector3.UP*(.03*(.5+.5*sin(gait_phase*2.))*walk)
	match action:
		"sweep_tell","sweep_recovery":
			var gathering:=smoothstep(0.,.5,p) if action=="sweep_tell" else 1.
			var strike:=smoothstep(.53,1.,p) if action=="sweep_tell" else 1.
			var settle:=1. if action=="sweep_tell" else 1.-smoothstep(.09,1.,p)
			brace=gathering*settle
			trunk_yaw=lerpf(.0,-1.45,strike)*brace;trunk_roll=lerpf(.10,-.12,strike)*brace
			trunk_pitch=lerpf(-.08,.12,strike)*brace
			bough_yaw=lerpf(-.65,-1.05,strike)*brace;tip_yaw=-.08*strike*brace
			bough_pitch=-.055*brace+.12*sin(p*PI) if action=="sweep_recovery" else -.055*gathering
			offset=Vector3(-.03*brace, .005, .035*strike*brace);walk=0.
		"rupture_tell","rupture_recovery":
			brace=smoothstep(0.,.75,p) if action=="rupture_tell" else 1.-smoothstep(.05,1.,p)
			heat=smoothstep(.05,1.,p) if action=="rupture_tell" else 1.-smoothstep(0.,.35,p)
			trunk_pitch=.08*brace;trunk_roll=-.065*brace;bough_yaw=-.12*brace;bough_pitch=.08*brace
			offset=Vector3(0,-.045*brace,0);walk=0.
	_rotate("Trunk",trunk_yaw,trunk_pitch,trunk_roll,offset)
	_feet(gait_phase,walk,brace)
	_rotate("Bough",bough_yaw,bough_pitch)
	_rotate("BoughTip",tip_yaw,-.045*walk*cos(gait_phase))
	skeleton.force_update_all_bone_transforms()
	crown_position=to_local(skeleton.to_global(skeleton.get_bone_global_pose(bones.Trunk)*crown_local))
	bough_position=to_local(skeleton.to_global(skeleton.get_bone_global_pose(bones.BoughTip)*bough_local))
	material.set_shader_parameter("crack_stage",float(crack_stage));material.set_shader_parameter("heat",heat)
	material.set_shader_parameter("idle_clock",time);material.set_shader_parameter("hit_flash",1. if hit else 0.)
	embers.ambient(time,crown_position,bough_position,heat,walk,crack_stage)

func live_pose(time:float,motion:Vector3,delta:float,winding:bool,recovering:bool,cue:Dictionary,cracks:int,hit:bool)->void:
	var action:="idle";var progress:=0.
	var kind:String=cue.get("mode","")
	if winding:
		action="rupture_tell" if kind=="threshold_blast" else "sweep_tell"
		progress=1.-clampf(float(cue.get("remaining",1.5))/maxf(.001,float(cue.get("total",1.5))),0.,1.)
	elif recovering and kind in ["cinder_sweep_recovery","cinder_rupture_recovery"]:
		action="rupture_recovery" if kind=="cinder_rupture_recovery" else "sweep_recovery"
		progress=clampf(float(cue.get("elapsed",0.))/maxf(.001,float(cue.get("total",2.3))),0.,1.)
	else:
		var travel:=Vector2(motion.x,motion.z).length()
		if not recovering:_walking_distance=fposmod(_walking_distance+minf(travel,.2),1.15)
		_gait_strength=lerpf(_gait_strength,clampf(travel/maxf(.001,delta)/1.8,0.,1.) if not recovering else 0.,clampf(10.*delta,0.,1.))
		if _gait_strength>.02:action="walk"
	if winding or recovering:_gait_strength=0.
	pose_at(time,_walking_distance,_gait_strength,action,progress,cracks,hit)

func static_pose(w:float,r:float,phase:float,cracks:int,action:String)->void:
	var kind:="rupture_tell" if action=="threshold_blast" else "sweep_tell"
	if w>0.:pose_at(phase,0.,0.,kind,w,cracks)
	elif r>0.:pose_at(phase,0.,0.,"sweep_recovery",1.-r,cracks)
	else:pose_at(phase,0.,0.,"idle",0.,cracks)
