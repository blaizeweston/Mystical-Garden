extends RefCounted
## Wet, semi-botanical membrane blockout. The rig is presentation-only: one
## actual leader, with independently movable profile and stretching lobe.
const Rules=preload("res://drowned_moves.gd")
static var blob:SphereMesh
static var organic:ArrayMesh
static var limb:CylinderMesh
static var skin:StandardMaterial3D
static var pale:StandardMaterial3D
static var dark:StandardMaterial3D
static var membrane:StandardMaterial3D

static func material(color:Color,roughness:float)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.roughness=roughness;mat.metallic=.02;mat.metallic_specular=.30
	return mat

static func resources()->void:
	if blob!=null:return
	blob=SphereMesh.new();blob.radius=.5;blob.height=1.0;blob.radial_segments=20;blob.rings=12
	# Subtle asymmetric lobulation, folds and mottling in one editable mesh;
	# no separate rigid bubbles or external model dependencies.
	var arrays:=blob.get_mesh_arrays();var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var colors:=PackedColorArray()
	for i in positions.size():
		var p:=positions[i];var angle:=atan2(p.x,p.z);var height:=p.y*2.0
		var fold:=sin(angle*5.0+height*3.7)*(.5+.5*cos(height*PI));var noise:=cos(p.x*21.0+p.z*17.0)*sin(p.y*16.0-p.x*9.0)
		positions[i]*=.97+.056*fold+.032*noise
		# Darker kelp folds and pale veins share the same pigment with
		# every lobe, including those stretched by the final animation.
		var tint:=clampf(.81+.16*fold+.13*noise,.56,1.)
		var vein:=smoothstep(.52,.97,noise+.2*fold)
		colors.append(Color(.59*tint,.96*tint,.82*tint).lerp(Color(.98,1.,.72),vein*.78))
	arrays[Mesh.ARRAY_VERTEX]=positions;arrays[Mesh.ARRAY_COLOR]=colors
	organic=ArrayMesh.new();organic.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	limb=CylinderMesh.new();limb.top_radius=.35;limb.bottom_radius=.5;limb.height=1;limb.radial_segments=8
	skin=material(Color("#40655b"),.56);pale=material(Color("#78817a"),.57);dark=material(Color("#21302f"),.78)
	membrane=material(Color("#597469"),.47);membrane.rim_enabled=true;membrane.rim=.17;membrane.rim_tint=.16
	skin.vertex_color_use_as_albedo=true;membrane.vertex_color_use_as_albedo=true

static func shape(parent:Node3D,mat:Material,at:Vector3,size:Vector3)->MeshInstance3D:
	var mesh:=MeshInstance3D.new();mesh.mesh=organic if mat==skin or mat==membrane else blob;mesh.material_override=mat;parent.add_child(mesh);mesh.position=at;mesh.scale=size
	return mesh

static func branch(parent:Node3D,a:Vector3,b:Vector3,width:float,mat:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new();node.mesh=limb;node.material_override=mat;parent.add_child(node)
	var direction:=(b-a).normalized();node.basis=Basis(Quaternion(Vector3.UP,direction));node.scale=Vector3(width,a.distance_to(b),width);node.position=(a+b)*.5
	return node

static func face(parent:Node3D,at:Vector3,scale_value:float,yaw:float,tilt:float)->void:
	var impression:=Node3D.new();parent.add_child(impression);impression.position=at;impression.rotation=Vector3(tilt,yaw,.12*sin(yaw));impression.scale=Vector3.ONE*scale_value
	# Broad, flattened brow and chin press outward against the wet skin.
	shape(impression,pale,Vector3(0,.10,.01),Vector3(.70,.96,.16))
	for side:float in [-1.0,1.0]:
		var cheek:=shape(impression,membrane,Vector3(side*.25,.07,.056),Vector3(.32,.36,.13));cheek.rotation.z=side*.30
		var eye:=shape(impression,dark,Vector3(side*.175,.27,.079),Vector3(.175,.105,.050));eye.rotation.z=side*.22
	shape(impression,pale,Vector3(.02,.12,.087),Vector3(.13,.29,.16))
	shape(impression,dark,Vector3(0,-.17,.077),Vector3(.23,.29,.065))

static func lobe(parent:Node3D,at:Vector3,radius:float,height:float,yaw:float)->Node3D:
	var body:=Node3D.new();parent.add_child(body);body.position=at;body.rotation.y=yaw
	shape(body,skin,Vector3(0,height*.15,0),Vector3(radius*2,height*.94,radius*2.0))
	shape(body,membrane,Vector3(.18*radius,height*.33,-.11*radius),Vector3(radius*1.52,height*1.05,radius*1.54))
	shape(body,skin,Vector3(-.28*radius,height*.25,.19*radius),Vector3(radius*1.26,height*.88,radius*1.30))
	for index in 4:
		var angle:=TAU*index/4.0+.3
		var radial:=Vector3(sin(angle),0,cos(angle))
		face(body,radial*radius*.78+Vector3.UP*(height*.47+.10*cos(index*1.7)),radius*.54,angle,-.22+.12*sin(index*2))
	return body

static func make(minion:=false)->Node3D:
	resources();var root:=Node3D.new()
	if minion:
		var torso:=shape(root,skin,Vector3(0,.79,0),Vector3(.54,.90,.47));torso.name="EnemyCore"
		var head:=shape(root,membrane,Vector3(0,1.36,.04),Vector3(.45,.54,.43));head.rotation.z=.16
		face(root,Vector3(0,1.35,.20),.43,0,-.15)
		var arms:Array[Node3D]=[];var legs:Array[Node3D]=[]
		for side:float in [-1.0,1.0]:
			var arm:=Node3D.new();root.add_child(arm);arm.position=Vector3(side*.28,1.10,0);arms.append(arm)
			branch(arm,Vector3.ZERO,Vector3(side*.19,-.36,.12),.17,pale)
			branch(arm,Vector3(side*.19,-.36,.12),Vector3(side*.30,-.61,.31),.13,skin)
			var leg:=Node3D.new();root.add_child(leg);leg.position=Vector3(side*.15,.55,0);legs.append(leg)
			branch(leg,Vector3.ZERO,Vector3(side*.12,-.52,.14),.17,skin)
		root.set_meta("arms",arms);root.set_meta("legs",legs);root.set_meta("minion",true)
		return root
	var small:=Node3D.new();root.add_child(small);small.name="SurfaceLobe"
	lobe(small,Vector3.ZERO,Rules.LOBE_RADIUS,2.05,0)
	var core:=shape(small,membrane,Vector3(0,1.46,.12),Vector3(.35,.26,.35));core.name="EnemyCore"
	var main:=Node3D.new();root.add_child(main);main.name="MainCongregation";main.hide()
	lobe(main,Vector3.ZERO,3.70,3.2,.2)
	for index in 6:
		var yaw:=index*TAU/6.0;var direction:=Vector3(sin(yaw),0,cos(yaw))
		lobe(main,direction*3.92,2.82,1.8+.42*sin(index*2.2),yaw)
	var stretch:=lobe(main,Vector3(0,.10,3.88),2.80,2.0,0);stretch.name="StretchingLobe"
	root.set_meta("small",small);root.set_meta("main",main);root.set_meta("stretch",stretch)
	return root

static func present_phase(root:Node3D,phase:int)->void:
	if root.get_meta("minion",false):return
	var small:Node3D=root.get_meta("small");var main:Node3D=root.get_meta("main")
	main.visible=phase==Rules.FINAL;small.visible=phase!=Rules.FINAL

static func pose(root:Node3D,cue:Dictionary,clock:float,pace:float,phase:int)->void:
	var mode:String=cue.get("mode","");var t:float=clampf(float(cue.get("elapsed",0.0)),0,1)
	root.rotation.x=0;root.rotation.z=0;root.position.y=0
	if root.get_meta("minion",false):
		var arms:Array=root.get_meta("arms");var legs:Array=root.get_meta("legs")
		for index in 2:
			arms[index].rotation.x=-.3+sin(clock*1.1+index*PI)*.46*pace-1.02*float(mode!="")
			legs[index].rotation.x=sin(clock*1.1+(1-index)*PI)*.51*pace
		root.position.y=.04*absf(sin(clock))*pace;return
	present_phase(root,phase)
	var small:Node3D=root.get_meta("small");var stretch:Node3D=root.get_meta("stretch")
	var breathe:=1.0+.023*sin(clock*.65)
	small.position=Vector3.ZERO;small.scale=Vector3(breathe,breathe,breathe);small.rotation=Vector3.ZERO
	stretch.position=Vector3(0,.10,3.88);stretch.scale=Vector3.ONE;stretch.rotation.x=0
	if phase==Rules.WHIRLPOOL:
		small.scale=Vector3(1.0+.40*t,.19+.17*t,1.0+.40*t);small.position.y=-.20
	elif phase==Rules.FINAL:
		if mode=="drowned_crest":
			var aim:Vector3=cue.get("target",Vector3.BACK)
			if aim.length_squared()>.01:root.rotation.y=atan2(aim.x,aim.z)
			var lean:=smoothstep(.0,.85,t);stretch.position=Vector3(0,.12+lean*.68,lerpf(3.88,4.52,lean));stretch.scale=Vector3(1.0-.20*lean,1.0+.40*lean,1.0+.34*lean);stretch.rotation.x=lean*.42
		elif mode=="drowned_settle":
			stretch.scale=Vector3(1.0+.18*(1.0-t),.66+.34*t,1.0+.25*(1.0-t));stretch.position.z=3.88+.32*(1.0-t)
	elif mode=="drowned_breach":
		# The old lobe folds into the pool as the actual next breach is told.
		# It remains partly visible/targetable until the authoritative relocation.
		small.scale.y=lerpf(1.0,.30,smoothstep(.0,.80,t));small.position.y=-.22*t
	elif mode=="drowned_bank_sweep":
		small.rotation.x=smoothstep(.0,.93,t)*.44;small.scale.z=1.0+.27*t
	elif mode=="drowned_collapse":small.scale.y=lerpf(1.0,.23,t);small.position.y=-.2*t
	elif mode=="drowned_settle":small.scale.y=lerpf(.68,1.0,smoothstep(.0,.35,t))
