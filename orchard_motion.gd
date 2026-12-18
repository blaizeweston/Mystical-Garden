extends RefCounted
## The authored rig is sampled from encounter time, never from a free-running
## attack animation. These poses do not own movement, hit geometry or damage.
const Rules=preload("res://orchard_moves.gd")
const Model=preload("res://assets/enemies/orchard_motion.glb")
const Earth=preload("res://orchard_earth.gd")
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
			finish.albedo_color*=Color("#a48c70") if tree else Color("#b9947a")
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
	var state:Dictionary={"player":player,"nodes":[],"rigs":[],"roots":[]}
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
		if island:
			state.island=state.rigs.back()
			state.body=rig.find_bone("Island body")
			for index in bones.size():
				if index==state.body:continue
				var number:=int(String(bones[index].name).right(2))
				bones[index].joint=number
				if number==1:
					var order:int=state.roots.size()
					state.roots.append({"joints":[],"delay":posmod(order*5,7)*.046})
				state.roots.back().joints.append(index)
	state.earth=Earth.surface(model)
	state.dust=Earth.dust(state.earth)
	return state

## A partial pose keeps the island and tree anchors fixed. Only the relevant
## root chains and a small portion of the baked crown flex follow the strike.
## The final sweep, furrow fan and cage warning use this restricted pose.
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

## Preserve the authored release and brake. Add torsion in the rotating
## island's own space, before converting the independent GLB joints back.
static func spin(state:Dictionary,model:Node3D,t:float)->void:
	var root:Node3D=state.nodes[0].node
	var load_up:=smoothstep(-2.65,-1.06,t)*(1.-smoothstep(-.95,-.12,t))
	var unwind:=smoothstep(-.75,-.03,t)*(1.-smoothstep(.0,.88,t))
	var catch:=smoothstep(.39,.88,t)*(1.-smoothstep(.88,1.62,t))
	# Same contact time, but early purchase, a held coil, then a fast release.
	if t<=0.:
		var p:=1.+t/(Rules.SPIN_WINDUP_MS*.001)
		sample(state,SPIN,SPIN_HIT*(p+.049*sin(p*TAU)))
	else:
		sample(state,SPIN,SPIN_HIT+t*(119./24.-SPIN_HIT)/2.3)
		if t>1.05:settle(state,smoothstep(1.05,2.26,t))
	var rig:Skeleton3D=state.island.rig
	var local:=model.global_transform.affine_inverse()*rig.global_transform
	var center:Vector3=(local*rig.get_bone_global_pose(state.body)).origin
	# Bear down on one side of the rim, then rock over the planted roots.
	var bank:=Basis(Vector3(.45,0,1).normalized(),.091*load_up-.048*unwind+.057*catch)
	var roll:=bank*Basis(Vector3.UP,-.39*load_up+.14*unwind+.095*catch)
	root.basis=roll*state.nodes[0].rest.basis
	root.position=Vector3(0.,center.y,0.)-roll*center
	var tips:Array[Vector3]=[]
	var to_local_rig:=model.global_transform.affine_inverse()*rig.global_transform
	var to_skeleton:=to_local_rig.affine_inverse()
	for chain in state.roots:
		var offset:float=chain.delay
		var lift:=smoothstep(-2.32+offset,-1.22+offset,t)*(1.-smoothstep(-.75+offset*.35,-.12,t))
		var rake:=smoothstep(-.47+offset*.5,-.01,t)*(1.-smoothstep(.08,.61+offset*.4,t))
		var dig:=smoothstep(.34+offset,.75+offset,t)*(1.-smoothstep(1.+offset,1.65+offset,t))
		for index in chain.joints:
			var bone:Dictionary=state.island.bones[index]
			var f:float=(float(bone.joint)-1.)/3.
			var at:Transform3D=to_local_rig*rig.get_bone_global_pose(index)
			var twist:=Basis(Vector3.UP,(lift*.28-unwind*.16+dig*.17)*f*f)
			at.basis=twist*at.basis
			at.origin=twist*at.origin
			var radial:=Vector3(at.origin.x,0,at.origin.z).normalized()
			at.origin+=radial*f*(.20*rake-.09*lift)
			# Bend from the shoulder. The tips bite into the ground while
			# adjacent chains are still peeling free or settling.
			at.origin.y+=sin(PI*f)*(.30*lift+.24*dig)+f*(.24*lift-.24*rake-.22*dig)
			rig.set_bone_global_pose(index,to_skeleton*at)
			if bone.joint==4:tips.append(at.origin)
	rig.force_update_all_bone_transforms()
	flex_crowns(state,t,load_up,unwind,catch)
	Earth.spin(state.earth,state.dust.mesh,tips,t)

static func flex_crowns(state:Dictionary,t:float,coil:float,speed:float,brake:float)->void:
	var n:=0
	for entry in state.rigs:
		if entry.island:continue
		var rig:Skeleton3D=entry.rig
		var sway:=.82+.17*sin(n*4.26)
		var lag:=clampf(t-.055*posmod(n,4)-.69,0.,1.32)
		var recoil:=sin(lag*7.8)*(1.-smoothstep(.1,1.32,lag))
		var bend:float=(.21*coil-.35*speed+.22*brake+.16*recoil)*sway
		var origin:=state.nodes[0].node as Node3D
		var axis:Vector3=rig.global_basis.inverse()*(rig.global_position-origin.global_position)
		axis.y=0.
		if axis.length_squared()<.001:continue
		for index in [1,2]:
			var base:=rig.get_bone_parent(index)
			var local_axis:=rig.get_bone_global_pose(base).basis.inverse()*axis
			var drag:=Quaternion(local_axis.normalized(),bend*(.62 if index==1 else .38))
			rig.set_bone_pose_rotation(index,drag*rig.get_bone_pose_rotation(index))
		n+=1

## Signed seconds from the current small crest. The first warning counts
## up to contact. Subsequent warnings already carry a signed release time.
## Rebuild from rest on every sample so late observers see the same plant.
static func pulse(state:Dictionary,model:Node3D,face:Vector3,number:int,t:float)->void:
	sample(state,SPIN,0.)
	if t<=-1.30 or t>=.45:return
	# Six roots, two at a time. Choose a gap between pairs even when the
	# anchored boss faces away from the player. The hit stays circular.
	var sector:=TAU/6.
	var yaw:=roundf(atan2(face.x,face.z)/sector)*sector+(number-1)*TAU/3.
	var forward:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var hinge:=forward.cross(Vector3.UP)
	var press:=smoothstep(-1.30,-1.06,t)*(1.-smoothstep(-1.06,-.76,t))
	var lift:=smoothstep(-1.05,-.36,t)*(1.-smoothstep(-.29,.0,t))
	var strike:=smoothstep(-.19,.0,t)*(1.-smoothstep(.0,.19,t))
	var recoil:=smoothstep(.025,.18,t)*(1.-smoothstep(.18,.45,t))
	var height:=(.82+.095*(number-1))*lift-.16*press-.19*strike+.105*recoil
	var tilt:=Basis(hinge,.205*lift-.043*press-.055*strike+.031*recoil)
	var mount:Node3D=state.nodes[0].node
	var center:Vector3=state.island.bones[state.body].rest_model.origin
	mount.basis=tilt*mount.basis
	mount.position+=center-tilt*center+Vector3.UP*height

	# Four planted tips brace the island. The striking pair hooks up,
	# then splays against the soil at the instant the wave is released.
	var rig:Skeleton3D=state.island.rig
	var to_model:=model.global_transform.affine_inverse()*rig.global_transform
	var to_rig:=to_model.affine_inverse()
	for chain in state.roots:
		var tip:Dictionary=state.island.bones[chain.joints.back()]
		var leading:bool=tip.direction.dot(forward)>.70
		for index in chain.joints:
			var bone:Dictionary=state.island.bones[index]
			var f:float=(bone.joint-1)/3.
			var at:Transform3D=to_model*rig.get_bone_global_pose(index)
			if leading:
				var curl:=Basis(hinge,f*(.50*lift-.16*strike))
				at.basis=curl*at.basis
				at.origin+=bone.direction*f*(.33*strike-.22*lift)
				at.origin.y+=f*f*.54*lift+f*.08*strike
			else:
				at=at.interpolate_with(bone.rest_model,f)
			rig.set_bone_global_pose(index,to_rig*at)
	rig.force_update_all_bone_transforms()
	var shake:=sin(17.*t)*(1.-smoothstep(.0,.45,t)) if t>0. else 0.
	flex_crowns(state,0.,.6*lift,.52*strike,.69*shake)
	Earth.pulse(state.earth,state.dust.mesh,forward,t)

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,delta:float)->void:
	var model:Node3D=actor.model
	if not actor.has("orchard_motion"):actor.orchard_motion=bind(model)
	var state:Dictionary=actor.orchard_motion
	var mount:Node3D=state.nodes[0].node
	mount.transform=state.nodes[0].rest
	state.earth.hide()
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
			spin(state,model,(progress-1.)*(Rules.SPIN_WINDUP_MS*.001))
		"orchard_spin_recover":
			spin(state,model,progress*2.3)
		"root_sweep","root_sweep_recover":
			# Retain the old final directional strike, not a mobile turn.
			var at:=SPIN_HIT*progress if mode=="root_sweep" else lerpf(SPIN_HIT,119.0/24.0,progress)
			sample(state,SPIN,at)
			partial(state,local_face,.90,Rules.sweep_span(int(actor.get("orchard_phase",0))))
		Rules.FURROW,"orchard_furrow_recover":
			var impact:=mode=="orchard_furrow_recover"
			var time:=minf(elapsed,1.65) if impact else 0.
			var press:=smoothstep(0.,1.,progress) if not impact else 1.-smoothstep(.0,1.5,time)
			sample(state,SLAM,SLAM_HIT+time if impact else SLAM_HIT*progress)
			partial(state,local_face,.95,1.55)
			# Wind away from the committed cut and pitch into the ground.
			var lean:=(-.15*sin(progress*PI)+.09*press) if not impact else .09*press
			mount.basis=Basis(Vector3.UP.cross(local_face).normalized(),lean)*mount.basis
		"orchard_slam":
			sample(state,SLAM,SLAM_HIT*progress)
		"orchard_slam_small","orchard_wave_small":
			var from_contact:=elapsed-total if mode=="orchard_slam_small" else elapsed
			pulse(state,model,local_face,int(cue.get("pulse",1)),from_contact)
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
