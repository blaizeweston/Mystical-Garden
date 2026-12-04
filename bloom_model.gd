extends RefCounted
## Lightweight editable procedural flowers. All petals use the same curved
## mesh; animation is presentation only and follows the committed pose cues.
const Rules=preload("res://bloom_moves.gd")
static var petal_mesh:ArrayMesh
static var stem_mesh:CylinderMesh
static var core_mesh:SphereMesh
static var root_material:StandardMaterial3D
static var petal_materials:Array[StandardMaterial3D]=[]

static func material(tint:Color,glow:float=0.0,translucent:=false)->StandardMaterial3D:
	var result:=StandardMaterial3D.new();result.albedo_color=tint;result.roughness=.71
	if translucent:
		result.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;result.cull_mode=BaseMaterial3D.CULL_DISABLED
		result.vertex_color_use_as_albedo=true
	if glow>0.0:result.emission_enabled=true;result.emission=tint;result.emission_energy_multiplier=glow
	return result

static func petal_point(t:float,u:float)->Vector3:
	var envelope:float=pow(maxf(0.0,sin(PI*(t*.96+.02))),.70)
	var x:float=u*.45*envelope
	var y:float=sin(t*PI*.48)*.53-t*.19+absf(u)*absf(u)*.15*envelope+sin(t*11.0+u*2.4)*.025*envelope
	return Vector3(x,y,t)

static func petal_vertex(tool:SurfaceTool,t:float,u:float)->void:
	var hue:=Color("#544168").lerp(Color("#c5a8d7"),clampf(t*.80+(.20*(1.0-absf(u))),0.0,1.0))
	hue.a=lerpf(.91,.70,clampf((t-.68)*3.0+absf(u)*.15,0.0,1.0))
	tool.set_color(hue);tool.set_uv(Vector2(u*.5+.5,t));tool.add_vertex(petal_point(t,u))

static func resources()->void:
	if petal_mesh!=null:return
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var t:float=float(i)/10.0;var next:float=float(i+1)/10.0
		for j in 6:
			var u:float=-1.0+float(j)/3.0;var v:float=-1.0+float(j+1)/3.0
			petal_vertex(tool,t,u);petal_vertex(tool,t,v);petal_vertex(tool,next,v)
			petal_vertex(tool,t,u);petal_vertex(tool,next,v);petal_vertex(tool,next,u)
	tool.index();tool.generate_normals();petal_mesh=tool.commit()
	stem_mesh=CylinderMesh.new();stem_mesh.top_radius=.24;stem_mesh.bottom_radius=.38;stem_mesh.height=1.0;stem_mesh.radial_segments=12
	core_mesh=SphereMesh.new();core_mesh.radius=.50;core_mesh.height=1.0;core_mesh.radial_segments=20;core_mesh.rings=12
	root_material=material(Color("#766675"))
	root_material.albedo_texture=preload("res://assets/enemies/orchard_walking_grove_Bark albedo.png")
	root_material.normal_enabled=true;root_material.normal_texture=preload("res://assets/enemies/orchard_walking_grove_Bark normal.png")
	root_material.uv1_scale=Vector3(1.0,1.4,1.0)
	petal_materials.assign([material(Color("#ac8ed0"),.045,true),material(Color("#d98dc9"),.065,true),material(Color("#8ecdb9"),.075,true)])

static func mesh(parent:Node3D,shape:Mesh,mat:Material,at:Vector3,scale_value:Vector3=Vector3.ONE)->MeshInstance3D:
	var result:=MeshInstance3D.new();result.mesh=shape;result.material_override=mat
	parent.add_child(result);result.position=at;result.scale=scale_value
	return result

static func branch(parent:Node3D,from:Vector3,to:Vector3,width:float)->void:
	var part:=mesh(parent,stem_mesh,root_material,(from+to)*.5,Vector3(width,from.distance_to(to),width))
	part.basis=Basis(Quaternion(Vector3.UP,(to-from).normalized())).scaled_local(part.scale)

static func layer(parent:Node3D,label:String,count:int,length:float,height:float,palette:int,offset:float)->Node3D:
	var group:=Node3D.new();group.name=label;parent.add_child(group);group.position.y=height
	for i in count:
		var pivot:=Node3D.new();group.add_child(pivot);pivot.rotation.y=TAU*float(i)/count+offset
		var petal:=mesh(pivot,petal_mesh,petal_materials[palette],Vector3(0,0,.13),Vector3(length,length,length))
		petal.rotation.x=-.25 if palette==0 else -.47
	return group

static func make(guardian:bool)->Node3D:
	resources()
	var flower:=Node3D.new();flower.name="BloomGuardian" if guardian else "NamelessBloom"
	var size:=.49 if guardian else 1.0
	var body:=Node3D.new();body.name="BloomBody";flower.add_child(body);body.scale=Vector3.ONE*size
	mesh(body,core_mesh,root_material,Vector3(0,.11,0),Vector3(2.45,.48,2.45))
	for j in 7:
		var ray:=Vector3(cos(j*TAU/7.0),0,sin(j*TAU/7.0))
		var side:=ray.cross(Vector3.UP)
		branch(body,Vector3(0,.53,0),ray*1.02+side*.22+Vector3.UP*.23,.76)
		branch(body,ray*1.02+side*.22+Vector3.UP*.23,ray*1.71+Vector3.UP*.055,.42)
		if not guardian:
			var leaf:=mesh(body,petal_mesh,petal_materials[2],ray*.36+Vector3.UP*.12,Vector3(.87,.45,1.45));leaf.rotation.y=atan2(ray.x,ray.z)
	mesh(body,stem_mesh,root_material,Vector3(0,.60,0),Vector3(1.2,1.03,1.2))
	var head:=Node3D.new();head.name="BloomHead";body.add_child(head);head.position.y=1.02 if not guardian else 1.27
	layer(head,"OuterPetals",9 if guardian else 13,1.78 if guardian else 2.02,0.0,0,.11)
	layer(head,"InnerPetals",6 if guardian else 9,1.13 if guardian else 1.35,.21,1,.33)
	var extra:=layer(head,"EnhancedPetals",7 if guardian else 10,1.43 if guardian else 1.62,.34,2,.18);extra.hide()
	var core:=mesh(head,core_mesh,material(Color("#e1c3f3"),.48),Vector3(0,.35,0),Vector3(.8,.72,.8));core.name="EnemyCore"
	for j in (6 if guardian else 10):
		var ray:=Vector3(cos(j*TAU/(6.0 if guardian else 10.0)),0,sin(j*TAU/(6.0 if guardian else 10.0)))
		mesh(head,core_mesh,petal_materials[2],ray*.44+Vector3.UP*.58,Vector3(.10,.20,.10))
	return flower

static func open_layers(model:Node3D,charge:float,lean:Vector3,enhanced:bool,extra_open:float=0.0)->void:
	var head:=model.get_node("BloomBody/BloomHead") as Node3D
	head.rotation=Vector3(-lean.z,0,lean.x)
	for layer_name in ["OuterPetals","InnerPetals","EnhancedPetals"]:
		var group:=head.get_node(layer_name) as Node3D
		if layer_name=="EnhancedPetals":group.visible=enhanced or extra_open>.05
		for pivot:Node3D in group.get_children():
			var petal:Node3D=pivot.get_child(0)
			var closed:=(-.58 if layer_name=="OuterPetals" else -.79)
			petal.rotation.x=lerpf(closed,.22 if layer_name=="OuterPetals" else -.04,clampf(charge+(extra_open*.25 if layer_name=="EnhancedPetals" else 0.0),0.0,1.0))

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3)->void:
	var model:Node3D=actor.model
	var mode:String=cue.get("mode","")
	var elapsed:float=cue.get("elapsed",0.0);var total:float=maxf(.001,float(cue.get("total",1.0)))
	var progress:=clampf(elapsed/total,0.0,1.0)
	var enhanced:bool=int(actor.get("bloom_phase",Rules.OPENING))==Rules.FINAL
	var charge:=.63+.045*sin(float(actor.phase)*.7)
	var lean:=Vector3.ZERO
	var extra:=0.0
	if mode=="bloom_rings":charge=.43+.55*clampf(fmod(elapsed,Rules.RING_BEAT_MS*.001)/(Rules.RING_BEAT_MS*.001),0.0,1.0)
	elif mode=="bloom_restore":charge=lerpf(.36,1.0,progress);extra=progress
	elif mode=="bloom_recovery":charge=.89
	elif mode.begins_with("bloom_lane_") or mode=="bloom_cones":
		var face:Vector3=cue.get("target",world_position-world_offset)
		var direction:Vector3=(world_offset+face-world_position).normalized();direction.y=0.0
		charge=lerpf(.45,1.0,progress)
		lean=direction*lerpf(.02,.44 if mode=="bloom_lane_extended" else .23,progress)
		if mode in ["bloom_lane_repeat","bloom_lane_repeat_hit"]:extra=.70
	var tint:StandardMaterial3D=actor.tint
	if int(actor.get("hit_until",0))<=preload("res://combat_clock.gd").now():tint.albedo_color=Color("#8cd9b3") if enhanced else Color("#b58ad9")
	tint.emission_enabled=true;tint.emission=Color("#7bc9b3") if enhanced else Color("#ae83d1");tint.emission_energy_multiplier=.17+charge*.30
	var head:=model.get_node("BloomBody/BloomHead") as Node3D
	head.position.y=(1.27 if int(actor.kind)==Rules.GUARDIAN_KIND else 1.02)-(.15 if mode=="bloom_recovery" else 0.0)
	model.position=Vector3.ZERO;model.rotation=Vector3.ZERO;model.scale=Vector3.ONE
	open_layers(model,charge,lean,enhanced,extra)

static func bud(model:Node3D,progress:float,enhanced:bool)->void:
	model.scale=Vector3.ONE*lerpf(.12,1.0,smoothstep(0.0,1.0,progress))
	open_layers(model,lerpf(.04,.38,progress),Vector3.ZERO,enhanced)
