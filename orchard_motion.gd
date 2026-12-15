extends RefCounted
## The authored rig is sampled from encounter time, never from a free-running
## attack animation. These poses do not own movement, hit geometry or damage.
const Rules=preload("res://orchard_moves.gd")
const Model=preload("res://assets/enemies/orchard_motion.glb")
const SPIN:="OrchardSpin"
const SLAM:="OrchardSlam"
const WALK:="OrchardWalk"
const SPIN_HIT:=64.0/24.0
const SLAM_HIT:=61.0/24.0
const WALK_LENGTH:=42.0/24.0

static func make()->Node3D:
	var holder:=Node3D.new()
	holder.name="OrchardMotion"
	var art:Node3D=Model.instantiate()
	holder.add_child(art)
	# The baked grove carries the original ungraded tree maps. Temper the
	# ten crowns like the standing trees, retaining a warmer autumn edge.
	# Reuse one local finish per source material and leave the GLB intact.
	var finishes:Dictionary={}
	for branch:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
		var source:=branch.get_active_material(0) as StandardMaterial3D
		if source==null:continue
		if not finishes.has(source):
			var finish:=source.duplicate() as StandardMaterial3D
			var tree:=source.resource_name.begins_with("tree_")
			finish.albedo_color*=Color("#bd9f77") if tree else Color("#d8b69b")
			finish.normal_scale*=.57 if tree else .84
			finish.metallic_specular=.24
			finishes[source]=finish
		branch.material_override=finishes[source]
	art.scale=Vector3.ONE*Rules.MODEL_SCALE
	return holder

static func sample(state:Dictionary,clip:String,at:float)->void:
	var player:AnimationPlayer=state.player
	if state.get("clip","")!=clip:
		player.play(clip);state.clip=clip
	player.seek(clampf(at,0.0,player.get_animation(clip).length),true)
	player.pause()

static func bind(model:Node3D)->Dictionary:
	var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var state:Dictionary={"player":player,"nodes":[],"rigs":[]}
	sample(state,SPIN,0.0)
	for node:Node3D in model.find_children("*","Node3D",true,false):
		state.nodes.append({"node":node,"rest":node.transform})
		if not node is Skeleton3D:continue
		var rig:Skeleton3D=node
		var bones:Array[Dictionary]=[]
		var island:=rig.find_bone("Island body")>=0
		rig.force_update_all_bone_transforms()
		for index in rig.get_bone_count():
			var at:=model.to_local(rig.to_global(rig.get_bone_global_pose(index).origin))
			var rest_model:=model.global_transform.affine_inverse()*rig.global_transform*rig.get_bone_global_pose(index)
			bones.append({"name":rig.get_bone_name(index),"rest":rig.get_bone_pose(index),"rest_model":rest_model,"direction":Vector3(at.x,0,at.z).normalized()})
		state.rigs.append({"rig":rig,"bones":bones,"island":island})
	return state

## A partial pose keeps the island and tree anchors fixed. Only the relevant
## root chains and a small portion of the baked crown flex follow the strike.
## Both the short wave and the final sweep use the same imported skeleton.
static func partial(state:Dictionary,face:Vector3,strength:float,arc:float)->void:
	for entry in state.nodes:
		var node:Node3D=entry.node
		node.transform=entry.rest
	for entry in state.rigs:
		var rig:Skeleton3D=entry.rig
		for index in rig.get_bone_count():
			var bone:Dictionary=entry.bones[index]
			var weight:=strength*.22
			if entry.island:
				weight=0.0
				if bone.name!="Island body" and (arc>=TAU-.001 or bone.direction.dot(face)>=cos(arc*.5+.23)):
					weight=strength
			rig.set_bone_pose(index,bone.rest.interpolate_with(rig.get_bone_pose(index),weight))
		rig.force_update_all_bone_transforms()

static func settle(state:Dictionary,weight:float)->void:
	for entry in state.nodes:
		var node:Node3D=entry.node
		node.transform=node.transform.interpolate_with(entry.rest,weight)
	for entry in state.rigs:
		var rig:Skeleton3D=entry.rig
		for index in rig.get_bone_count():
			rig.set_bone_pose(index,rig.get_bone_pose(index).interpolate_with(entry.bones[index].rest,weight))
		rig.force_update_all_bone_transforms()

## During the anchored finisher, the island still rises and lands, but the
## outer roots remain attached to the ground. Only the root chain endpoints
## are constrained; the sampled body and independent trees remain intact.
static func anchor_root_tips(state:Dictionary,model:Node3D)->void:
	for entry in state.rigs:
		if not entry.island:continue
		var rig:Skeleton3D=entry.rig
		var to_rig:=rig.global_transform.affine_inverse()*model.global_transform
		for index in rig.get_bone_count():
			var bone:Dictionary=entry.bones[index]
			if bone.name=="Island body":continue
			var joint:=int(String(bone.name).right(2))
			var influence:=clampf(float(joint-1)/3.0,0.0,1.0)
			var fixed:Transform3D=to_rig*bone.rest_model
			rig.set_bone_global_pose(index,rig.get_bone_global_pose(index).interpolate_with(fixed,influence))
		rig.force_update_all_bone_transforms()

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,delta:float)->void:
	var model:Node3D=actor.model
	if not actor.has("orchard_motion"):actor.orchard_motion=bind(model)
	var state:Dictionary=actor.orchard_motion
	var previous:Vector3=state.get("position",world_position)
	var movement:=world_position-previous;movement.y=0.0
	state.position=world_position
	var mode:String=cue.get("mode","")
	var rooted:bool=int(actor.get("orchard_phase",0))==Rules.CAGED_PHASE
	var elapsed:float=cue.get("elapsed",0.0)
	var total:float=maxf(.001,float(cue.get("total",1.0)))
	var progress:=clampf(elapsed/total,0.0,1.0)
	var face:=world_offset+Vector3(cue.get("target",world_position-world_offset))-world_position
	face.y=0.0
	if face.length_squared()<.0001:face=model.global_basis.z
	face=face.normalized()
	if rooted:
		if not state.has("root_yaw"):state.root_yaw=model.rotation.y
		model.rotation.y=state.root_yaw
	else:
		state.erase("root_yaw")
		if mode!="" and mode!="uprooting":model.rotation.y=atan2(face.x,face.z)
		elif movement.length_squared()>.00000001 and movement.length()<4.0:
			model.rotation.y=atan2(movement.x,movement.z)
	model.rotation.x=0.0;model.rotation.z=0.0
	var local_face:Vector3=model.global_basis.inverse()*face
	match mode:
		"orchard_spin":
			sample(state,SPIN,SPIN_HIT*progress)
		"orchard_spin_recover":
			sample(state,SPIN,lerpf(SPIN_HIT,119.0/24.0,progress))
		"root_sweep","root_sweep_recover":
			# Retain the old final directional strike, not a mobile turn.
			var at:=SPIN_HIT*progress if mode=="root_sweep" else lerpf(SPIN_HIT,119.0/24.0,progress)
			sample(state,SPIN,at)
			partial(state,local_face,.90,Rules.sweep_span(int(actor.get("orchard_phase",0))))
		"orchard_slam":
			sample(state,SLAM,SLAM_HIT*progress)
		"orchard_slam_small","orchard_wave_small":
			var at:=SLAM_HIT*progress if mode=="orchard_slam_small" else SLAM_HIT*clampf(1.0+elapsed/1.3,0.0,1.0) if elapsed<0.0 else lerpf(SLAM_HIT,104.0/24.0,clampf(elapsed/.55,0.0,1.0))
			sample(state,SLAM,at)
			var direction:=local_face.rotated(Vector3.UP,TAU*posmod(int(cue.get("pulse",1))-1,3)/3.0)
			partial(state,direction,.70,PI*.92)
		"orchard_wave_heavy","orchard_wave_finisher":
			var at:=SLAM_HIT*clampf(1.0+elapsed/2.15,0.0,1.0) if elapsed<0.0 else SLAM_HIT+elapsed
			sample(state,SLAM,at)
			if rooted:anchor_root_tips(state,model)
		"orchard_cage_rise":
			sample(state,SPIN,40.0/24.0*sin(progress*PI))
			partial(state,local_face,.65,TAU)
		"","orchard_drag":
			if not rooted and movement.length()>.00001 and movement.length()<4.0:
				state.gait=fposmod(float(state.get("gait",0.0))+movement.length()/Rules.WALK_STRIDE,1.0)
				state.settling=0.0
				sample(state,WALK,float(state.gait)*WALK_LENGTH)
			elif not rooted and float(state.get("settling",1.0))<1.0 and state.get("clip","")==WALK:
				state.settling=minf(1.0,float(state.settling)+delta/.22)
				sample(state,WALK,float(state.get("gait",0.0))*WALK_LENGTH)
				settle(state,smoothstep(0.0,1.0,float(state.settling)))
			else:sample(state,SPIN,0.0)
		_:
			sample(state,SPIN,0.0)
	if mode not in ["","orchard_drag"]:
		state.settling=1.0;state.gait=0.0
