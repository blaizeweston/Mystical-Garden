extends RefCounted
## Jointed project-authored pale wood prototype. No physics or hit authority.
const Rules=preload("res://matriarch_moves.gd")
static var limb_mesh:CylinderMesh
static var joint_mesh:SphereMesh
static var wood:StandardMaterial3D
static var dark:StandardMaterial3D
static var ivory:StandardMaterial3D
static var magic:StandardMaterial3D

static func material(color:Color,energy:=0.0)->StandardMaterial3D:
	var result:=StandardMaterial3D.new();result.albedo_color=color;result.roughness=.88
	if energy>0.0:result.emission_enabled=true;result.emission=color;result.emission_energy_multiplier=energy
	return result

static func resources()->void:
	if limb_mesh!=null:return
	limb_mesh=CylinderMesh.new();limb_mesh.top_radius=.56;limb_mesh.bottom_radius=1.0;limb_mesh.height=1.0;limb_mesh.radial_segments=9
	joint_mesh=SphereMesh.new();joint_mesh.radius=.5;joint_mesh.height=1.0;joint_mesh.radial_segments=12;joint_mesh.rings=7
	# Pale warm wood, not exposed white plastic. The bark normal supplies
	# grain without the dark Orchard albedo fighting the pale silhouette.
	wood=material(Color("#817565"))
	wood.normal_enabled=true;wood.normal_texture=preload("res://assets/enemies/orchard_walking_grove_Bark normal.png");wood.normal_scale=.48
	ivory=material(Color("#978877"));dark=material(Color("#42372f"))
	magic=material(Color("#a47287"),.44)

static func mesh(parent:Node3D,shape:Mesh,mat:Material,at:Vector3,scale_value:=Vector3.ONE)->MeshInstance3D:
	var node:=MeshInstance3D.new();node.mesh=shape;node.material_override=mat
	parent.add_child(node);node.position=at;node.scale=scale_value;return node

static func joint(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:return mesh(parent,joint_mesh,mat,at,size)

static func set_branch(node:MeshInstance3D,a:Vector3,b:Vector3,width:float)->void:
	var length:=a.distance_to(b)
	node.position=(a+b)*.5
	node.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized() if length>.001 else Vector3.UP)).scaled_local(Vector3(width,maxf(length,.01),width))

static func branch(parent:Node3D,a:Vector3,b:Vector3,width:float,mat:Material=null)->MeshInstance3D:
	var node:=mesh(parent,limb_mesh,wood if mat==null else mat,Vector3.ZERO)
	set_branch(node,a,b,width);return node

## A continuous tapered curve for rib arches and low roots. Shared mesh
## instances can rotate to the actual row orientation.
static func tube(points:Array[Vector3],radii:Array[float])->ArrayMesh:
	var rings:Array[PackedVector3Array]=[]
	for i in points.size():
		var tangent:=(points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
		var side:=tangent.cross(Vector3.RIGHT).normalized()
		if side.length_squared()<.01:side=tangent.cross(Vector3.BACK).normalized()
		var normal:=side.cross(tangent)
		var ring:=PackedVector3Array()
		for j in 8:
			var a:=TAU*j/8.0;ring.append(points[i]+(side*cos(a)+normal*sin(a))*radii[i])
		rings.append(ring)
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()-1):
		for j in 8:
			var next:=(j+1)%8
			# Godot front faces are clockwise. The outward winding keeps
			# the curved bark visible instead of exposing its back faces.
			for corner in [[i,j],[i+1,next],[i+1,j],[i,j],[i,next],[i+1,next]]:
				surface.set_uv(Vector2(corner[1]/8.0,corner[0]/float(points.size()-1)))
				surface.add_vertex(rings[corner[0]][corner[1]])
	surface.index();surface.generate_normals();return surface.commit()

static func make(sapling:bool=false)->Node3D:
	resources()
	var model:=Node3D.new();model.name="NurserySapling" if sapling else "HollowMatriarch"
	var body:=Node3D.new();body.name="Body";model.add_child(body)
	var scale_factor:=.35 if sapling else 1.0
	body.scale=Vector3.ONE*scale_factor
	var rig:=Node3D.new();rig.name="Rig";body.add_child(rig)
	# Sinewy, hunched wood plates with dark gaps; the head's hollow is
	# deliberately readable at the ordinary top-down camera.
	joint(rig,Vector3(0,2.34,-.10),Vector3(.83,1.44,.63),wood)
	joint(rig,Vector3(0,1.65,-.05),Vector3(.88,.51,.58),dark)
	for i in 5:
		var side:float=-1.0 if i%2==0 else 1.0
		var plate:=joint(rig,Vector3(side*(.28+.035*i),2.06-.09*i,-.03+.06*sin(i*1.9)),Vector3(.42,1.10+.08*i,.25),ivory if i%2==0 else wood)
		plate.rotation.z=side*(.20+.03*i);plate.rotation.x=-.12
	for side in [-1.0,1.0]:
		branch(rig,Vector3(side*.23,1.67,-.03),Vector3(side*.52,2.94,-.06),.27,ivory)
		for j in 3:
			branch(rig,Vector3(side*.20,2.0+j*.30,.12),Vector3(side*(.52-j*.055),2.25+j*.30,.27),.09,ivory)
	var neck:=Node3D.new();neck.name="Head";rig.add_child(neck);neck.position=Vector3(0,3.12,.19)
	joint(neck,Vector3(0,.20,0),Vector3(.62,.80,.55),ivory)
	joint(neck,Vector3(0,.175,.235),Vector3(.38,.49,.22),dark)
	var eye:=joint(neck,Vector3(0,.26,.35),Vector3(.24,.18,.13),magic);eye.name="EnemyCore"
	for side in [-1.0,1.0]:
		branch(neck,Vector3(side*.28,.42,-.02),Vector3(side*.12,-.17,.31),.105,wood)
		branch(neck,Vector3(side*.19,-.07,.27),Vector3(side*.09,-.22,.31),.055,ivory)
	var tendrils:Array[Node3D]=[]
	for i in (5 if sapling else 10):
		var angle:=TAU*i/(5.0 if sapling else 10.0)
		var pivot:=Node3D.new();neck.add_child(pivot);tendrils.append(pivot);pivot.position=Vector3(cos(angle)*.26,.45,sin(angle)*.24)
		pivot.rotation.y=angle
		var points:Array[Vector3]=[Vector3.ZERO,Vector3(0,.18,.13),Vector3(.065,.27,.42),Vector3(-.09,.11,.72),Vector3(-.13,-.19,.97+.09*sin(i*3.0))]
		var widths:Array[float]=[.105,.086,.067,.043,.015]
		mesh(pivot,tube(points,widths),wood,Vector3.ZERO)
	var cracks:Array[MeshInstance3D]=[]
	for i in 8:
		var side:float=-1.0 if i%2==0 else 1.0
		var a:=Vector3(side*(.12+.035*i),1.95+.13*i,.32)
		var b:=a+Vector3(side*.12,.14,.02)
		var crack:=branch(rig,a,b,.026,magic);cracks.append(crack)
		crack.visible=i<2
	var legs:Array=[];var arms:Array=[]
	for _sign_value in [-1.0,1.0]:
		var leg:Dictionary={}
		for key:String in ["thigh","shin","heel","toe"]:
			leg[key]=branch(body,Vector3.ZERO,Vector3.UP,.1,wood if key!="toe" else ivory)
		leg.knee=joint(body,Vector3.ZERO,Vector3(.34,.37,.32),wood)
		leg.ankle=joint(body,Vector3.ZERO,Vector3(.21,.22,.24),ivory)
		legs.append(leg)
		var arm:Dictionary={}
		for key:String in ["upper","fore","palm"]:
			arm[key]=branch(body,Vector3.ZERO,Vector3.UP,.1,wood if key!="palm" else ivory)
		arm.elbow=joint(body,Vector3.ZERO,Vector3(.28,.33,.28),ivory)
		arm.shoulder=joint(body,Vector3.ZERO,Vector3(.39,.40,.34),wood)
		arm.fingers=[]
		for i in 3:arm.fingers.append(branch(body,Vector3.ZERO,Vector3.UP,.1,ivory))
		arms.append(arm)
	model.set_meta("rig",rig);model.set_meta("neck",neck);model.set_meta("tendrils",tendrils)
	model.set_meta("arms",arms);model.set_meta("legs",legs);model.set_meta("cracks",cracks);model.set_meta("sapling",sapling)
	pose(model,{},0.0,0.0,Rules.OPENING)
	return model

static func pose(model:Node3D,cue:Dictionary,gait:float,pace:float,phase:int)->void:
	var sapling:bool=model.get_meta("sapling")
	var rig:Node3D=model.get_meta("rig");var neck:Node3D=model.get_meta("neck")
	var mode:String=cue.get("mode","");var progress:float=clampf(float(cue.get("elapsed",0.0)),0,1)
	var rake:=mode=="matriarch_rake";var recovery:=mode=="matriarch_braced"
	var scream:=mode=="matriarch_scream";var cast:=mode in ["matriarch_ribs","matriarch_hatch"]
	var crouch:=.20 if rake or recovery else .25 if cast else 0.0
	var walk:=clampf(pace,0.0,1.0) if mode.is_empty() else 0.0
	rig.position.y=-crouch+.065*cos(gait*2.0)*walk
	rig.rotation.x=-.10-walk*.10-(.18 if rake or recovery else 0.0)+(.13*progress if scream else 0.0)
	rig.rotation.z=.035*sin(gait)*walk+(.13 if rake or recovery else 0.0)
	neck.rotation.x=-.12+.065*sin(gait*.7)-.24*progress if scream else -.12+.065*sin(gait*.7)
	var tendrils:Array=model.get_meta("tendrils")
	for i in tendrils.size():
		var lift:=smoothstep(.05,.80,progress) if scream else .25 if phase==Rules.FINAL else 0.0
		tendrils[i].rotation.x=lerpf(.55+.12*sin(gait*.7+i*1.7),-1.25,lift)
		tendrils[i].rotation.z=.13*sin(gait*.65+i*2.0)*(1.0-lift)
	var cracks:Array=model.get_meta("cracks")
	for i in cracks.size():cracks[i].visible=i<(8 if phase==Rules.FINAL else 5 if phase==Rules.MIDDLE else 2)
	var legs:Array=model.get_meta("legs");var arms:Array=model.get_meta("arms")
	for i in 2:
		var side:float=-1.0 if i==0 else 1.0
		var stride:=sin(gait+i*PI)*walk
		var hip:=Vector3(side*.30,1.72-crouch,-.06)
		var knee:=Vector3(side*.50,.83-crouch*.32,.30+stride*.36)
		var heel:=Vector3(side*.58,.10,-.28+stride*.76)
		heel.y+=maxf(0.0,cos(gait+i*PI))*walk*.23
		var toe:=heel+Vector3(side*.12,-.03,.38)
		set_branch(legs[i].thigh,hip,knee,.20);set_branch(legs[i].shin,knee,heel,.14)
		set_branch(legs[i].heel,heel,toe,.13)
		set_branch(legs[i].toe,toe,toe+Vector3(side*.12,-.03,.24),.075)
		legs[i].knee.position=knee;legs[i].ankle.position=heel
		var shoulder:=Vector3(side*.50,2.83-crouch,.02)
		var elbow:=Vector3(side*.85,1.82-crouch,-.22-stride*.22)
		var palm:=Vector3(side*1.05,.78,.43-stride*.42)
		if not sapling and (rake or recovery):
			if i==0:elbow=Vector3(-1.00,1.24,.52);palm=Vector3(-1.15,.12,1.45)
			else:
				# Sweep arm winds to one edge then moves through the exact
				# warned sector at contact; it withdraws during recovery.
				var angle:=lerpf(-Rules.RAKE_SPAN*.5,Rules.RAKE_SPAN*.5,smoothstep(.84,1.0,progress)) if rake else Rules.RAKE_SPAN*.5
				var reach:=lerpf(2.2,6.05,smoothstep(.60,1.0,progress)) if rake else lerpf(6.05,1.2,smoothstep(0.0,.76,progress))
				palm=Vector3(sin(angle)*reach,.26+(.45 if rake else .18),cos(angle)*reach)
				elbow=shoulder.lerp(palm,.43)+Vector3.UP*.45
		elif not sapling and mode in [Rules.LANCE,Rules.CRUSH]:
			var slam:=smoothstep(.72,1.,progress)
			var reach:=1.70 if mode==Rules.CRUSH else .56
			elbow=Vector3(side*(reach+.31),2.6-1.15*slam,.32)
			palm=Vector3(side*reach,lerpf(1.75+1.83*smoothstep(0.,.63,progress),.38,slam),.77 if mode==Rules.CRUSH else 1.84)
		elif not sapling and mode=="matriarch_ribs":
			var lift:=smoothstep(.21,.62,progress)*(1.-pow(smoothstep(.76,1.,progress),2.))
			elbow=Vector3(side*1.17,1.48+1.38*lift,.29)
			palm=Vector3(side*(1.00+.54*lift),.38+3.18*lift,.97)
		elif cast or scream:
			elbow=Vector3(side*1.04,2.5-crouch,.31);palm=Vector3(side*1.22,3.05 if scream else .12,.65)
		var index:Dictionary=arms[i]
		set_branch(index.upper,shoulder,elbow,.18);set_branch(index.fore,elbow,palm,.13)
		index.elbow.position=elbow;index.shoulder.position=shoulder
		var direction:=(palm-elbow).normalized()
		set_branch(index.palm,palm,palm+direction*.25,.115)
		for j in 3:
			var a:=palm+direction*.14+Vector3((j-1)*.085,0,0)
			var b:Vector3=a+direction*(.34+.04*(1-absi(j-1)))+Vector3.UP*.10
			set_branch(index.fingers[j],a,b,.045)

static func bud(model:Node3D,t:float)->void:
	model.scale=Vector3.ONE*lerpf(.08,1.0,smoothstep(.0,.93,t));model.position.y=-.13*(1.0-t)
