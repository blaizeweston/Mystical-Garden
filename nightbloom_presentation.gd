extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## Authored, value-only review samples. Root travel translation is stripped;
## the host's actual position and aim remain the only world transform.
const ART = "res://assets/enemies/nightbloom_presentation/nightbloom_review.glb"
const FX=preload("res://nightbloom_fx.gd")
const RELEASE_FRAMES=[214.,251.]
# Measured from the imported vine-tip sockets relative to NightbloomRig at
# frames 214 and 251. The import contract fixture independently checks these.
const SOCKETS=[Vector3(-.172717,1.601971,.836397),Vector3(.202751,1.602770,.880460)]
const TRAVEL=[[19.,54.],[55.,82.],[83.,112.],[113.,142.],[143.,166.]]
static var _frames:Dictionary={}
var source:Node3D
var rig:Node3D
var skeleton:Skeleton3D
var timeline:AnimationPlayer
var tips:Array[Node3D]=[]
var orbs:Array[Node3D]=[]
var fx:Node3D
var vine_bones:Array[PackedInt32Array]=[PackedInt32Array(),PackedInt32Array()]
var stalk_bones:=PackedInt32Array()
var selected_side:=-1
var charge_progress:=-1.
var last_frame:=1.

func _ready()->void:
	# The asset loads only when an actual Nightbloom or exhibit is created.
	source=Sources.scene(ART).instantiate();add_child(source)
	rig=source.find_child("NightbloomRig",true,false)
	skeleton=source.find_children("*","Skeleton3D",true,false)[0]
	timeline=source.find_child("AnimationPlayer",true,false)
	for index in skeleton.get_bone_count():
		var name_text:=skeleton.get_bone_name(index)
		if name_text.begins_with("Casting vine L"):vine_bones[0].append(index)
		elif name_text.begins_with("Casting vine R"):vine_bones[1].append(index)
		elif name_text.begins_with("Stalk "):stalk_bones.append(index)
	for name_text in ["VineTipLeft","VineTipRight"]:tips.append(source.find_child(name_text,true,false))
	for name_text in ["OrbLeft","OrbRight","OrbOrbit"]:orbs.append(source.find_child(name_text,true,false))
	timeline.play("NightbloomReview");timeline.pause()
	fx=FX.new();fx.name="NightbloomMagic";add_child(fx)
	pose_at(0.,Vector3.ZERO,0.,0.)

static func elite_scale(depth:int)->float:
	return 1.9 if depth==preload("res://encounter_config.gd").BIOME_LENGTH else 1.0 if depth==1 else 1.22

static func emitter(origin:Vector3,target:Vector3,growth:int,side:int=0,body_scale:float=1.0)->Vector3:
	var facing:=Vector3(target.x-origin.x,0,target.z-origin.z).normalized()
	if facing.is_zero_approx():facing=Vector3.BACK
	return origin+Vector3(SOCKETS[clampi(side,0,1)]).rotated(Vector3.UP,atan2(facing.x,facing.z))*(1.+maxi(0,growth)*.07)*body_scale

func _sample(frame:int)->Array:
	frame=clampi(frame,1,294)
	if _frames.has(frame):return _frames[frame]
	timeline.seek(frame/24.,true)
	var result:Array[Transform3D]=[]
	for i in skeleton.get_bone_count():result.append(skeleton.get_bone_pose(i))
	for tip in tips:result.append(tip.transform)
	_frames[frame]=result
	return result

func _sample_blend(frame:float)->Array:
	last_frame=frame
	var a:=_sample(floori(frame));var b:=_sample(ceili(frame));var result:Array[Transform3D]=[]
	for i in a.size():result.append(a[i].interpolate_with(b[i],fposmod(frame,1.)))
	return result

func _mix(a:Array,b:Array,weight:float)->Array:
	var result:Array[Transform3D]=[]
	for i in a.size():result.append(a[i].interpolate_with(b[i],clampf(weight,0.,1.)))
	return result

func _travel_pose(direction:Vector3,phase:float,idle:Array)->Array:
	# The original sequence travels +Z, +X/+Z, +X, -Z and -X while
	# looking +Z. Blend neighboring directional root poses for the other
	# diagonals instead of rotating the body away from its aim.
	var angle:=fposmod(atan2(direction.x,direction.z),TAU)
	var anchors:=[0.,PI/4.,PI/2.,PI,PI*1.5,TAU]
	var ids:=[0,1,2,3,4,0]
	var index:=0
	while index<4 and angle>anchors[index+1]:index+=1
	var a:Array=TRAVEL[ids[index]];var b:Array=TRAVEL[ids[index+1]]
	var t:=fposmod(phase,1.)
	var p:=_mix(_sample_blend(lerpf(a[0],a[1],t)),_sample_blend(lerpf(b[0],b[1],t)),inverse_lerp(anchors[index],anchors[index+1],angle))
	# The authored review has transitions rather than explicit cyclic cuts.
	# Blend through the planted pose at the seam instead of snapping roots.
	return _mix(idle,p,minf(smoothstep(0.,.10,t),1.-smoothstep(.9,1.,t)))

func pose_at(time:float,local_travel:Vector3,travel_phase:float,move_weight:float,progress:float=-1.,side:int=0,release_age:float=-1.)->void:
	if not is_instance_valid(timeline):return
	charge_progress=progress;selected_side=clampi(side,0,1) if progress>=0. or release_age>=0. else -1
	var idle:=_sample_blend(1.+17.*(.5+.5*sin(time*1.9)))
	var pose_data:=idle
	if progress>=0. or release_age>=0.:
		var frame:=lerpf(173.,RELEASE_FRAMES[side],clampf(progress,0.,1.)) if progress>=0. else lerpf(RELEASE_FRAMES[side],294.,clampf(release_age/.85,0.,1.))
		var cast:=_sample_blend(frame)
		# Each accepted lob has its own warning and release. The other vine
		# remains in its living-idle pose, never pretending to launch too.
		for bone in vine_bones[1-side]:cast[bone]=idle[bone]
		cast[skeleton.get_bone_count()+1-side]=idle[skeleton.get_bone_count()+1-side]
		var weight:=smoothstep(0.,.15,progress) if progress>=0. else 1.-smoothstep(.42,.85,release_age)
		pose_data=_mix(idle,cast,weight)
	elif move_weight>.002 and not local_travel.is_zero_approx():
		pose_data=_mix(idle,_travel_pose(local_travel,travel_phase,idle),move_weight)
	# Do not replay the review's absolute path, orbit launch or travel.
	# The cached transforms are detached values, not shared scene nodes.
	rig.transform=Transform3D.IDENTITY
	for i in skeleton.get_bone_count():skeleton.set_bone_pose(i,pose_data[i])
	for i in 2:tips[i].transform=pose_data[skeleton.get_bone_count()+i]
	skeleton.force_update_all_bone_transforms()
	for i in 3:
		var angle:=time*1.45+i*TAU/3.;var orbit:=Vector3(sin(angle)*.48,1.24+.23*sin(angle+.85),cos(angle)*.43)
		orbs[i].position=orbit;orbs[i].rotation=Vector3(0,angle,0);orbs[i].scale=Vector3.ONE;orbs[i].show()
		if i==selected_side and progress>=0.:
			orbs[i].position=orbit.lerp(tips[i].position,smoothstep(.13,.91,progress));orbs[i].scale=Vector3.ONE*(1.+.5*smoothstep(.4,1.,progress))
		elif i==selected_side and release_age>=0.:
			orbs[i].visible=release_age>=.50;orbs[i].scale=Vector3.ONE*smoothstep(.50,.85,release_age)
	var stalk:=PackedVector3Array([Vector3(0,.045,0)])
	var vine:=PackedVector3Array()
	if selected_side>=0 and progress>0.:
		for i in 5:stalk.append(skeleton.get_bone_global_pose(stalk_bones[i]).origin)
		stalk.append(skeleton.get_bone_global_pose(vine_bones[side][0]).origin)
		for bone in vine_bones[side]:vine.append(skeleton.get_bone_global_pose(bone).origin)
		vine.append(tips[side].position);vine.append(orbs[side].position)
	fx.body(time,maxf(0.,progress),stalk,vine,orbs[side].position)

func configure_styles(shader_style:Dictionary,particle_style:Dictionary)->void:
	fx.configure(shader_style,particle_style)
