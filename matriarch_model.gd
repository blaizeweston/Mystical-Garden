extends RefCounted
## Authored nursery wood, in-place Briar Widow and brood. No physics or hit authority.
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

const WIDOW:="res://assets/enemies/hollow_matriarch/briar_widow.glb"
const BROOD:="res://assets/enemies/hollow_matriarch/nursery_sapling.glb"
const CAMBIUM=preload("res://assets/enemies/hollow_matriarch/cambium.gdshader")
const Clock=preload("res://combat_clock.gd")
# Blender study frames [anticipation, contact, release]. Seek from the
# replicated commitment. Only the unarmed follow-through uses a local clock.
const CASTS:={
	"matriarch_ribs":Vector3(256,300,343),
	Rules.LANCE:Vector3(267,302,343),
	Rules.CRUSH:Vector3(343,399,436),
	"matriarch_hatch":Vector3(343,399,436),
	"matriarch_scream":Vector3(446,527,564)
}

static func make(sapling:bool=false)->Node3D:
	var model:=Node3D.new()
	model.name="NurserySapling" if sapling else "HollowMatriarch"
	var scene:=load(BROOD if sapling else WIDOW) as PackedScene
	var body:=scene.instantiate() as Node3D
	model.add_child(body)
	if sapling:body.scale=Vector3.ONE*.36
	var skin:=body.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var sap:=ShaderMaterial.new()
	sap.shader=CAMBIUM
	skin.material_override=sap
	var player:=body.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	player.play(&"Animation")
	player.pause()
	model.set_meta("sapling",sapling)
	model.set_meta("player",player)
	model.set_meta("sap",sap)
	return model

static func sample_pose(model:Node3D,frame:float,charge:float,phase:int)->void:
	var player:AnimationPlayer=model.get_meta("player")
	player.seek(frame/30.0,true,true)
	var sap:ShaderMaterial=model.get_meta("sap")
	sap.set_shader_parameter("charge",charge)
	sap.set_shader_parameter("fractures",clampf((phase-Rules.OPENING)*.5,0.,1.))
	sap.set_shader_parameter("hit",clampf(model.rotation.x/.14,0.,1.))

static func pose(model:Node3D,cue:Dictionary,gait:float,pace:float,phase:int)->void:
	var mode:String=cue.get("mode","")
	var t:=clampf(float(cue.get("elapsed",0.0)),0,1)
	var stride:=fposmod(gait,TAU)/TAU
	var breathing:=.5-.5*cos(gait*.72)
	if model.get_meta("sapling"):
		# Young opening keys begin at study frame 350. Their short stride
		# covers 22 samples, compared with 46 for the mother.
		var young:=60.+22.*stride if pace>.06 else 41.+7.*breathing
		sample_pose(model,young,t,phase)
		return
	var frame:=57.+46.*stride if pace>.06 else 1.+29.*breathing
	var charge:=0.
	if mode=="matriarch_rake" or mode=="matriarch_braced":
		frame=146.+36.*t if mode=="matriarch_rake" else 182.+73.*t
		if model.has_meta("release"):model.remove_meta("release")
	elif CASTS.has(mode):
		var section:Vector3=CASTS[mode]
		frame=lerpf(section.x,section.y,t)
		charge=smoothstep(.1,.96,t)
		model.set_meta("release",Vector3(section.y,section.z,Clock.now()+roundi(float(cue.get("remaining",0.))*1000.)))
	elif model.has_meta("release"):
		var release:Vector3=model.get_meta("release")
		var after:float=(Clock.now()-release.z)*.030
		if after>=0. and release.x+after<release.y and pace<=.06:
			frame=release.x+after
			charge=1.-smoothstep(0.,release.y-release.x,after)
		else:
			model.remove_meta("release")
	sample_pose(model,frame,charge,phase)

static func bud(model:Node3D,t:float)->void:
	var growth:=smoothstep(.0,.93,t)
	model.scale=Vector3.ONE*lerpf(.08,1.0,growth)
	model.position.y=-.13*(1.0-growth)
	sample_pose(model,1.+38.*t,t,Rules.OPENING)
