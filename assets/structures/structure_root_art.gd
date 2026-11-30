extends RefCounted
## Conform the final part of the existing routed limb to its receiving bark.
const Art=preload("res://assets/structures/structure_art.gd")
const Roots=preload("res://assets/terrain_m02/garden_heart_roots.gd")
const Joint=preload("res://assets/structures/root_joint.gd")

static func approach(kind:String,at:Vector2,yaw:float,id:int,garden,stage:int,network:Array[Dictionary],footprints:Array,route_builder:Callable)->Dictionary:
	var spec:Dictionary=Art.DATA.data[kind]
	var pose:=Art.pose(at,yaw)
	var end:=pose*Art.vector(spec.contact)
	var s:float=spec.scale
	var outward:=pose.basis*(Vector3.RIGHT if kind=="bed" else Vector3.FORWARD)
	var exposed:=outward.dot(-end.normalized())>.10
	var target:=Vector2(end.x,end.z)
	var offset:=Vector2(outward.x,outward.z)*s
	var crossways:=offset.orthogonal()
	var route:PackedVector2Array=route_builder.call(target+offset*.81 if exposed else target+offset*.51+crossways*.23,id)
	if exposed:
		for d in [.59,.40,.25,.12,0.]:route.append(target+offset*d)
	else:
		for p in [Vector2(.55,.16),Vector2(.48,.09),Vector2(.35,.04),Vector2(.21,.01),Vector2(.10,0),Vector2.ZERO]:
			route.append(target+offset*p.x+crossways*p.y)
	var plan:=Roots.attached(Roots.plan(route,stage,garden,network,true,footprints),stage,network)
	var path:Array[Vector3]=plan.main
	if exposed:
		for i in range(1,mini(6,path.size())):
			path[-i].y=lerpf(end.y,.068*s,clampf(path[-i].distance_to(end)/(.6*s),0.,1.))
	else:
		var inverse:=pose.affine_inverse()
		for i in range(1,path.size()-6):
			var local:=inverse*path[i]
			if local.x>=spec.bounds[0][0]-.12 and local.x<=spec.bounds[1][0]+.12 and local.z>=spec.bounds[0][2]-.15 and local.z<=spec.bounds[1][2]+.15:
				path[i].y=minf(path[i].y,-.23*s)
		for i in mini(6,path.size()):
			path[path.size()-6+i].y=[-.10,-.022,.026,.044,.047,.043][i]*s
	path[-1]=end
	for i in path.size():
		path[i]=Roots._under_soil(path[i],Roots.soil_radius(stage))
	return {"plan":plan,"exposed":exposed,"socket":end,"arrival":plan.flow_start+Roots._arc_length(path,path.size()-1)}

static func material(base:ShaderMaterial,kind:String,connection:Dictionary,at:Vector2,yaw:float)->ShaderMaterial:
	var spec:Dictionary=Art.DATA.data[kind]
	var mat:ShaderMaterial=base.duplicate()
	var frame:=Art.pose(at,yaw)
	if kind!="bed":
		var axes:=Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT).scaled(Vector3.ONE*float(spec.scale))
		var joint_frame:=Transform3D(axes,Art.vector(spec.contact)-axes*Vector3(.93397,.043,.06571))
		frame=frame*joint_frame
	var prefix:="exposed-" if connection.exposed else "buried-"
	mat.set_shader_parameter("joint_enabled",true)
	mat.set_shader_parameter("joint_pigment",load(Art.asset_path(kind,prefix+"pigment.png")))
	mat.set_shader_parameter("joint_relief",load(Art.asset_path(kind,prefix+"relief.png")))
	mat.set_shader_parameter("joint_to_bed",frame.affine_inverse())
	mat.set_shader_parameter("joint_to_world",frame)
	return mat

static func mesh(kind:String,connection:Dictionary)->ArrayMesh:
	var plan:Dictionary=connection.plan
	var s:float=Art.DATA.data[kind].scale
	return Joint.fit(Roots.mesh(plan),plan,connection.exposed,s,kind!="bed")
