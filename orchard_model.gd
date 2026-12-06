extends RefCounted
## The supplied GLB is a visual motion prototype, not a physics or hit owner.
const Rules=preload("res://orchard_moves.gd")
const Motion=preload("res://orchard_motion.gd")
static var bark:StandardMaterial3D

static func make()->Node3D:
	return Motion.make()

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,delta:float)->void:
	Motion.pose(actor,cue,world_position,world_offset,delta)

static func angle_to(direction:Vector3)->float:
	return atan2(direction.x,direction.z)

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
