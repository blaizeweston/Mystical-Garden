extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## Pure presentation of the original connected trunk/bough/root mesh. The
## combat clock and captured action select the pose; never move the actor.
const MODEL="res://assets/enemies/cinderbole_presentation/cinderbole_review.glb"
const SHADER=preload("res://assets/enemies/cinderbole_presentation/cinderbole_heat.gdshader")
const MASK="res://assets/enemies/cinderbole_presentation/cinderbole_heat_mask.png"
const Embers=preload("res://cinderbole_embers.gd")
const ROOTS=["RootLeft","RootRight","RootRear"]
# Local metres per three-root cycle. Each swing ends at its own touchdown.
const STRIDE:=1.15
const PLANT:=[0.,.34,.66]
const STANCE:=.70
const ROOT_LIFT:=[.23,.19,.15]
const SIDE:=[-1.,1.,.2]
const DIG:=[Vector3(-1.,0.,0.),Vector3(.7,0.,.35),Vector3(.05,0.,-1.)]
const SPREAD:=[Vector3(-.15,0,.17),Vector3(.11,0,.055),Vector3(.025,0,-.16)]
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

func _feet(cycle:float,walk:float,brace:float,spread:float)->void:
	for i in ROOTS.size():
		var step:=fposmod(cycle-PLANT[i],1.)
		# Cancel the body's advance in stance. Only the lifted root catches up.
		var reach:=STRIDE*(STANCE*.5-step+smoothstep(STANCE,1.,step))
		var swing:=clampf((step-STANCE)/(1.-STANCE),0.,1.)
		var peel:=smoothstep(0.,.37,swing)*(1.-smoothstep(.54,1.,swing))*walk
		var side:float=SIDE[i]
		var offset:=Vector3(side*.065*peel,ROOT_LIFT[i]*peel,reach*walk)
		offset+=SPREAD[i]*smoothstep(i*.16,.73+i*.13,spread)
		offset+=DIG[i]*.035*brace
		var pitch:float=(.16 if i==2 else -.14)*peel*(1.-swing)
		_rotate(ROOTS[i],side*.15*peel,pitch,side*.085*peel,offset)

## The three roots carry weight in turn. The trunk moves first. The bough
## trails through the turn and finishes its stroke at the accepted contact.
func pose_at(time:float,distance:float,walk:float,action:String,progress:float,cracks:int,hit:=false)->void:
	if skeleton==null:return
	mode=action;crack_stage=clampi(cracks,0,2);heat=0.
	var p:=clampf(progress,0.,1.)
	var cycle:=distance/STRIDE
	gait_phase=cycle*TAU
	var brace:=0.
	var spread:=0.
	var trunk_yaw:=0.
	var trunk_pitch:=0.
	var trunk_roll:=0.
	var bough_yaw:=0.
	var bough_pitch:=0.
	var bough_roll:=0.
	var tip_yaw:=0.
	var offset:=Vector3.ZERO
	var shoulder:=0.
	match action:
		"sweep_tell","sweep_recovery":
			var recovering:=action=="sweep_recovery"
			var wind:=1. if recovering else p
			var recovery:=p if recovering else 0.
			walk*=1.-smoothstep(0.,.20,wind)
			spread=smoothstep(.025,.44,wind)*(1.-smoothstep(.62,1.,recovery))
			# Lock the roots first. The trunk leads the sweep, then reverses
			# before the bough unwinds during the existing recovery.
			var coil:=smoothstep(.10,.51,wind)
			var drive:=smoothstep(.48,.94,wind)
			var swing:=smoothstep(.58,1.,wind)
			var settle:=smoothstep(.13,.87,recovery)
			var lag:=smoothstep(.25,.97,recovery)
			var follow:=smoothstep(0.,.11,recovery)*(1.-smoothstep(.11,.34,recovery))
			var rock:=sin(settle*PI) if settle<1. else 0.
			trunk_yaw=(.23*coil-1.68*drive)*(1.-settle)-.10*follow
			trunk_roll=(.13*coil-.25*drive)*(1.-settle)+.067*rock
			trunk_pitch=(-.11*coil+.23*drive)*(1.-settle)-.09*rock
			offset=Vector3(.085*coil-.115*drive,.005*coil,-.07*coil+.105*drive)*(1.-settle)
			bough_yaw=(-.72*coil-.33*swing)*(1.-lag)-.13*follow
			bough_pitch=-.055*coil*(1.-lag)
			bough_roll=.265*swing*(1.-lag)+.06*rock
			tip_yaw=-.08*swing*(1.-lag)-.1*follow
		"rupture_tell","rupture_recovery":
			brace=smoothstep(0.,.75,p) if action=="rupture_tell" else 1.-smoothstep(.05,1.,p)
			heat=smoothstep(.05,1.,p) if action=="rupture_tell" else 1.-smoothstep(0.,.35,p)
			trunk_pitch=.08*brace;trunk_roll=-.065*brace;bough_yaw=-.12*brace;bough_pitch=.08*brace
			offset=Vector3(0,-.045*brace,0);walk=0.
	if walk>0.:
		var sway:=sin(gait_phase+.36)
		var lean:=.5-.5*cos(gait_phase+.54)
		var push:=.5-.5*cos(3.*gait_phase-.6)
		trunk_yaw+=.115*cos(gait_phase-.75)*walk
		trunk_pitch+=(.007+.148*lean+.028*push)*walk
		trunk_roll+=.117*sway*walk
		offset+=Vector3(-.065*sway,.058*push,.055*sin(gait_phase-.8))*walk
		bough_yaw+=(.22+.13*sin(gait_phase-1.34))*walk
		bough_pitch+=(.04*cos(gait_phase-.85)-.092*lean)*walk
		# Let the long bough drag low without burying the shoulder as the trunk banks.
		shoulder=(.095*smoothstep(.0,.76,-sway)+.086*lean*lean)*walk
		bough_roll+=(.012-.148*sway)*walk-.625*shoulder
		tip_yaw+=(.18+.11*sin(gait_phase-1.83))*walk
	_rotate("Trunk",trunk_yaw,trunk_pitch,trunk_roll,offset)
	_feet(cycle,walk,brace,spread)
	_rotate("Bough",bough_yaw,bough_pitch,bough_roll,Vector3.UP*shoulder)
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
	elif not recovering:
		var travel:=Vector2(motion.x,motion.z).length()
		var body_scale:=maxf(.01,global_basis.get_scale().x)
		_walking_distance=fposmod(_walking_distance+minf(travel/body_scale,.2),STRIDE)
		# Stride length follows model scale. Speed only eases the start and stop.
		var moving:=smoothstep(0.,.32,travel/maxf(.001,delta))
		_gait_strength=lerpf(_gait_strength,moving,clampf(10.*delta,0.,1.))
		if _gait_strength>.02:action="walk"
	if recovering or (winding and (action!="sweep_tell" or progress>=.2)):_gait_strength=0.
	pose_at(time,_walking_distance,_gait_strength,action,progress,cracks,hit)

func static_pose(w:float,r:float,phase:float,cracks:int,action:String)->void:
	var kind:="rupture_tell" if action=="threshold_blast" else "sweep_tell"
	if w>0.:pose_at(phase,0.,0.,kind,w,cracks)
	elif r>0.:pose_at(phase,0.,0.,"sweep_recovery",1.-r,cracks)
	else:pose_at(phase,0.,0.,"idle",0.,cracks)
