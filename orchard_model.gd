extends RefCounted
## The supplied GLB is a visual motion prototype, not a physics or hit owner.
const Rules=preload("res://orchard_moves.gd")
const Prototype=preload("res://assets/enemies/orchard_walking_grove.glb")
const ROOT_NAMES:=["Flank_L","Flank_R","Front_L","Front_R","Rear_L","Rear_R"]
static var bark:StandardMaterial3D
static var earth:StandardMaterial3D

static func make()->Node3D:
	var model:Node3D=Prototype.instantiate()
	# Blender's procedural peat material has no exported base colour. A
	# brown, moss-bearing project texture provides the playable material
	# without changing the supplied source GLB or disturbing its skin.
	if earth==null:
		earth=StandardMaterial3D.new();earth.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png")
		earth.albedo_color=Color("#98917c");earth.roughness=.98;earth.uv1_triplanar=true;earth.uv1_scale=Vector3.ONE*1.3
	for node:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var label:=String(node.name)
		if label.begins_with("Root ball") and label.contains("packed earth"):node.material_override=earth
		elif label.begins_with("Pulling root") or (label.begins_with("Root ball") and label.contains("woven")):node.material_override=bark_material()
	return model

static func bind(model:Node3D)->Dictionary:
	var body:=model.find_child("Orchard body pivot",true,false) as Node3D
	var rig:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var trees:Array[Dictionary]=[]
	for node:Node3D in body.get_children():
		if String(node.name).begins_with("Tree pivot"):trees.append({"node":node,"rest":node.transform})
	var roots:Array[Dictionary]=[]
	for name:String in ROOT_NAMES:
		var ids:Array[int]=[]
		var rests:Array[Transform3D]=[]
		for index in range(1,4):
			var bone:=rig.find_bone("%s.Root.%02d"%[name,index]);ids.append(bone);rests.append(rig.get_bone_global_rest(bone))
		roots.append({"ids":ids,"rests":rests,"name":name})
	return {"body":body,"rest":body.transform,"skeleton":rig,"trees":trees,"roots":roots,"planted":{}}

static func orient(rest:Transform3D,position:Vector3,toward:Vector3)->Transform3D:
	var direction:Vector3=(toward-position).normalized()
	if direction.length_squared()<.001:direction=rest.basis.y.normalized()
	var turn:=Quaternion(rest.basis.y.normalized(),direction)
	return Transform3D(Basis(turn)*rest.basis,position)

## Two articulated proximal bones position the third joint (the foot) at the
## authored contact. Their orientations are derived from the actual imported
## rest axes rather than a presumed Blender/Godot bone-axis convention.
static func pose_root(skeleton:Skeleton3D,chain:Dictionary,target:Vector3,lift:float=0.0)->void:
	var rests:Array[Transform3D]=chain.rests
	var ids:Array[int]=chain.ids
	var base:Vector3=rests[0].origin
	var endpoint:=skeleton.to_local(target)
	var rest_knee:Vector3=rests[1].origin
	var rest_end:Vector3=rests[2].origin
	var bend:Vector3=rest_knee-base.lerp(rest_end,.42)
	var joint:=base.lerp(endpoint,.42)+bend+Vector3.UP*lift*.16
	var foot_direction:=Vector3(endpoint.x-base.x,-.40,endpoint.z-base.z).normalized()
	if foot_direction.length_squared()<.01:foot_direction=rests[2].basis.y.normalized()
	var first:=orient(rests[0],base,joint)
	var second:=orient(rests[1],joint,endpoint)
	var third:=orient(rests[2],endpoint,endpoint+foot_direction)
	skeleton.set_bone_pose(ids[0],first)
	skeleton.set_bone_pose(ids[1],first.affine_inverse()*second)
	skeleton.set_bone_pose(ids[2],second.affine_inverse()*third)

static func angle_to(direction:Vector3)->float:
	return atan2(direction.x,direction.z)

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,delta:float)->void:
	var model:Node3D=actor.model
	if not actor.has("orchard_rig"):actor.orchard_rig=bind(model)
	var state:Dictionary=actor.orchard_rig
	var body:Node3D=state.body
	var skeleton:Skeleton3D=state.skeleton
	var rest:Transform3D=state.rest
	var mode:String=cue.get("mode","")
	var phase:int=int(actor.get("orchard_phase",0))
	var rooted:=phase==Rules.CAGED_PHASE
	var previous:String=actor.get("orchard_pose","")
	if previous!=mode:
		actor.orchard_pose=mode;actor.orchard_pose_time=0.0
	else:actor.orchard_pose_time=float(actor.get("orchard_pose_time",0.0))+delta
	var elapsed:float=cue.get("elapsed",float(actor.orchard_pose_time))
	var total:float=maxf(.001,float(cue.get("total",1.0)))
	var progress:=clampf(elapsed/total,0.0,1.0)
	var face:Vector3=world_offset+Vector3(cue.get("target",world_position-world_offset))-world_position
	face.y=0.0
	if face.length_squared()<.01:face=model.global_basis.z
	face=face.normalized()
	# Root ball stays planted. Trunks can still lean/twist relative to it.
	if rooted:
		if not actor.has("orchard_root_yaw"):actor.orchard_root_yaw=model.rotation.y
		model.rotation.y=float(actor.orchard_root_yaw)
	else:
		actor.erase("orchard_root_yaw")
		if mode!="" and mode!="uprooting":model.rotation.y=angle_to(face)
	model.position=Vector3.ZERO;model.rotation.x=0.0;model.rotation.z=0.0;model.scale=Vector3.ONE
	var local_facing:Vector3=model.global_basis.inverse()*face
	var lean:=Vector3.ZERO
	var rise:=0.0
	var root_lift:=0.0
	var sweep_lean:=0.0
	var sweep_yaw:=0.0
	match mode:
		"orchard_drag":
			var heave:=sin(smoothstep(.38,.89,progress)*PI)
			lean=local_facing*.34*heave;rise=.13*heave
		"root_sweep":
			var swing:=smoothstep(.62,1.0,progress)
			var ready:=smoothstep(0.0,.38,progress)
			var extent:=Rules.sweep_span(phase)*.5-.16
			sweep_yaw=lerpf(-extent,extent,swing)*ready
			sweep_lean=lerpf(.65,1.13,swing)*ready*(.68 if rooted else 1.0)
			lean=local_facing.rotated(Vector3.UP,sweep_yaw)*.13*ready
			actor.orchard_sweep_yaw=sweep_yaw;actor.orchard_sweep_lean=sweep_lean;actor.orchard_sweep_face=local_facing
		"orchard_slam":
			root_lift=sin(smoothstep(.06,.92,progress)*PI)*1.65
			rise=root_lift*.2;lean=local_facing*(-.21 if progress<.7 else .25)*sin(progress*PI)
		"orchard_wave_small","orchard_wave_heavy","orchard_wave_finisher":
			var anticipation:=1.0-smoothstep(-.95,0.0,elapsed)
			var release:=1.0-smoothstep(0.0,.45,maxf(0,elapsed))
			root_lift=sin(clampf((elapsed+.95)/.95,0.0,1.0)*PI)*(2.0 if mode.ends_with("finisher") else 1.1)
			rise=anticipation*.24*release;lean=local_facing*.17*release
		"orchard_cage_rise":
			root_lift=.65*sin(progress*PI);rise=-.35*smoothstep(.25,1.0,progress)
		"uprooting":
			var decay:=1.0-smoothstep(0.0,.75,float(actor.orchard_pose_time))
			sweep_yaw=float(actor.get("orchard_sweep_yaw",0.0))*decay
			sweep_lean=float(actor.get("orchard_sweep_lean",0.0))*decay
			local_facing=actor.get("orchard_sweep_face",local_facing)
			rise=-.13*decay
		_:
			actor.erase("orchard_sweep_yaw");actor.erase("orchard_sweep_lean");actor.erase("orchard_sweep_face")
			if not rooted:rise=.025*sin(float(actor.get("phase",0.0))*.35)
	var tilt_axis:=Vector3.UP.cross(lean.normalized()) if lean.length_squared()>.0001 else Vector3.RIGHT
	body.transform=Transform3D(rest.basis*Basis(tilt_axis.normalized(),lean.length()),rest.origin+Vector3.UP*rise)
	for index in state.trees.size():
		var tree:Dictionary=state.trees[index]
		var node:Node3D=tree.node
		var home:Transform3D=tree.rest
		var ray:Vector3=local_facing.rotated(Vector3.UP,sweep_yaw+.10*(float(index)-1.5))
		var side:=Vector3.UP.cross(ray.normalized())
		var lag:float=1.0-.09*float(index)
		var rotation:=Basis(side.normalized(),sweep_lean*lag) if side.length_squared()>.001 else Basis.IDENTITY
		rotation=Basis(Vector3.UP,sweep_yaw*.34*lag)*rotation
		node.transform=Transform3D(rotation*home.basis,home.origin)
	skeleton.reset_bone_poses()
	state.planted.clear()
	for index in state.roots.size():
		var chain:Dictionary=state.roots[index]
		var rests:Array[Transform3D]=chain.rests
		var foot:Vector3=skeleton.to_global(rests[2].origin)
		var root_name:String=chain.name
		if mode=="orchard_drag":
			var origin:Vector3=world_offset+Vector3(cue.get("origin",world_position-world_offset))
			var locked:Vector3=world_offset+Vector3(cue.get("target",world_position-world_offset))
			var direction:Vector3=(locked-origin).normalized()
			var start_basis:=Basis(Vector3.UP,angle_to(direction))
			var home:Vector3=rests[2].origin;home.y=.36
			var initial:Vector3=origin+start_basis*home
			var planted:Vector3=initial+direction*(.72 if root_name.begins_with("Front") else .34 if root_name.begins_with("Flank") else -.14)
			planted.y=world_offset.y+.28
			var reach:=smoothstep(.05,.40,progress)
			var release:=smoothstep(.79,1.0,progress)
			foot=initial.lerp(planted,reach).lerp(foot,release)
			foot.y+=.30*sin(reach*PI)+.28*sin(release*PI)
			if progress>=.40 and progress<=.79:state.planted[root_name]=foot
		elif root_lift>0.0:
			var lift:=root_lift
			if mode=="orchard_wave_small" and floori(index*.5)!=posmod(int(cue.get("pulse",0)),3):lift*=.12
			foot.y+=lift
			foot+=face*lift*.13
		elif rooted:foot.y=world_offset.y+.18
		pose_root(skeleton,chain,foot,root_lift)
	skeleton.force_update_all_bone_transforms()

static func bark_material()->StandardMaterial3D:
	if bark==null:
		bark=StandardMaterial3D.new();bark.albedo_color=Color("#91745d");bark.roughness=.92;bark.cull_mode=BaseMaterial3D.CULL_DISABLED
		bark.albedo_texture=load("res://assets/enemies/orchard_walking_grove_Bark albedo.png")
		bark.normal_enabled=true;bark.normal_texture=load("res://assets/enemies/orchard_walking_grove_Bark normal.png")
	return bark

static func root_segment(parent:Node3D,a:Vector3,b:Vector3,base:float,tip:float)->MeshInstance3D:
	var branch:=CylinderMesh.new();branch.bottom_radius=base;branch.top_radius=tip;branch.height=a.distance_to(b);branch.radial_segments=9;branch.rings=3
	var node:=MeshInstance3D.new();node.mesh=branch;node.material_override=bark_material();parent.add_child(node)
	node.position=(a+b)*.5;node.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	return node

static func make_wall()->Node3D:
	var model:=Node3D.new();model.name="OrchardWallTendril"
	root_segment(model,Vector3(0,.16,-2.30),Vector3(0,.52,0),.35,.57)
	var pivot:=Node3D.new();pivot.name="LashPivot";model.add_child(pivot);pivot.position=Vector3(0,.40,0)
	root_segment(pivot,Vector3.ZERO,Vector3(.08,1.1,-.08),.53,.41)
	root_segment(pivot,Vector3(.08,1.1,-.08),Vector3(.22,2.05,.20),.41,.29)
	root_segment(pivot,Vector3(.22,2.05,.20),Vector3(.35,2.53,.84),.29,.19)
	root_segment(pivot,Vector3(.35,2.53,.84),Vector3(.27,2.55,1.60),.19,.10)
	root_segment(pivot,Vector3(.27,2.55,1.60),Vector3(.07,2.21,2.07),.10,.025)
	for index in 3:
		var side:float=-1.0 if index%2==0 else 1.0
		root_segment(pivot,Vector3(0,.38+index*.45,.06),Vector3(side*.6,.53+index*.65,.38),.18,.035)
	return model

static func pose_wall(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,delta:float)->void:
	var model:Node3D=actor.model
	var toward:Vector3=world_offset-world_position;toward.y=0
	model.rotation=Vector3(0,angle_to(toward),0);model.position=Vector3.ZERO;model.scale=Vector3.ONE
	var pivot:Node3D=model.get_node("LashPivot")
	var winding:bool=cue.get("mode","")=="orchard_wall"
	var p:=1.0-clampf(float(cue.get("remaining",Rules.WALL_WINDUP_MS*.001))/(Rules.WALL_WINDUP_MS*.001),0,1)
	var reach:=smoothstep(.65,1.0,p) if winding else 0.0
	if cue.get("mode","")=="orchard_wall_recover":reach=1.0-smoothstep(0.0,.62,float(cue.get("elapsed",0.0)))
	var bend:=lerpf(-.50,1.20,reach) if winding else 1.20*reach
	pivot.rotation.x=lerpf(pivot.rotation.x,bend,minf(1.0,delta*14))
	pivot.scale=Vector3(1,1.0+reach*.58,1.0+reach*.58)
