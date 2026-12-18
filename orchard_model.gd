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

static func make_wall()->Node3D:
	var model:=Node3D.new();model.name="OrchardWallTendril"
	var pivot:=Node3D.new();pivot.name="LashPivot";model.add_child(pivot);pivot.position=Vector3.UP*.34
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	Motion.Earth.root_tube(tool,[Vector3(0,-.24,-2.30),Vector3(-.16,.12,-1.3),Vector3(.13,.16,-.48),Vector3(0,.33,0)],[.24,.43,.54,.48],.65)
	attach_wood(model,tool)
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line:Array[Vector3]=[Vector3(0,-.22,0),Vector3(-.11,.47,-.12),Vector3(.07,1.13,-.05),Vector3(.20,1.63,.11),Vector3(.15,2.02,.37),Vector3(.08,2.24,.84),Vector3(-.12,2.36,1.34),Vector3(-.22,2.34,1.78),Vector3(-.13,2.16,2.18)]
	for strand in 3:
		var points:Array[Vector3]=[]
		var widths:Array[float]=[]
		for i in line.size():
			var phase:=strand*TAU/3.+i*.97
			var u:=i/8.
			points.append(line[i]+Vector3(cos(phase),-u*sin(phase),sin(phase)*(1.-u))*(.22-.13*u))
			widths.append(.26*(1.-u)+.017)
		Motion.Earth.root_tube(tool,points,widths,strand*.37)
		var side:=1. if strand%2==0 else -1.
		var base:=points[2+strand]
		Motion.Earth.root_tube(tool,[base,base+Vector3(side*.38,.21,.13),base+Vector3(side*.6,.38,.45),base+Vector3(side*.59,.36,.76)],[.14,.115,.07,.009],strand*.46)
	attach_wood(pivot,tool)
	return model

static func attach_wood(parent:Node3D,tool:SurfaceTool)->void:
	var node:=MeshInstance3D.new()
	node.mesh=tool.commit()
	node.material_override=bark_material()
	parent.add_child(node)

static func pose_wall(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,_delta:float)->void:
	var model:Node3D=actor.model
	var inward:=world_offset-world_position;inward.y=0.
	model.rotation=Vector3(0,angle_to(inward),0);model.position=Vector3.ZERO;model.scale=Vector3.ONE
	var pivot:Node3D=model.get_node("LashPivot")
	var winding:bool=cue.get("mode","")=="orchard_wall"
	var recoil:bool=cue.get("mode","")=="orchard_wall_recover"
	var p:=1.-clampf(float(cue.get("remaining",1.3))/(Rules.WALL_WINDUP_MS*.001),0,1)
	var reach:=smoothstep(.66,1.,p) if winding else 1.-smoothstep(.0,.62,float(cue.elapsed)) if recoil else 0.
	var tension:=sin(PI*p) if winding else 0.
	var ray:=world_offset+Vector3(cue.get("target",Vector3.ZERO))-world_position;ray.y=0.
	var yaw:=inward.signed_angle_to(ray,Vector3.UP) if ray.length_squared()>.001 else 0.
	pivot.rotation=Vector3(.83*reach-.5*tension,yaw*(smoothstep(.0,.46,p) if winding else reach),.19*tension)
	pivot.scale=Vector3(1.,1.+reach*.64,1.+reach*.64)
