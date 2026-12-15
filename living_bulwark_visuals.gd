extends RefCounted
## One rigid prepared forearm prop and a bounded, purely decorative root front.
## There are no collision shapes or combat decisions in this presentation owner.
const Motion=preload("res://weapon_motion.gd")
const CLUMPS:=11
static var root_meshes:Array[ArrayMesh]=[]
static var root_material:StandardMaterial3D
static var seed_mesh:SphereMesh

static func forearm_transform(actor:Dictionary)->Transform3D:
	var rig:Skeleton3D=actor.field_rig.skeleton
	var bone:=rig.find_bone("lowerarm_l")
	var wrist:=rig.find_bone("hand_l")
	var frame:=rig.global_transform*rig.get_bone_global_pose(bone)
	var end:=rig.to_global(rig.get_bone_global_pose(wrist).origin)
	var oriented:=frame.basis.orthonormalized()*Basis(Vector3.UP,-PI*.5)
	var bracers:bool=actor.get("bulwark_bracers",true)
	var radial:= (.058 if bracers else .04) if int(actor.get("rig_kind",0))==0 else (.055 if bracers else .034)
	return Transform3D(oriented,frame.origin.lerp(end,.66)+oriented.z*radial*frame.basis.x.length())

static func mount(actor:Dictionary)->void:
	actor.visual_weapon.global_transform=forearm_transform(actor)

## The combat snapshot rolls phase over at each real pulse. A quick push,
## a longer yield and a small wind-up keep the seed and shoulder together.
static func pulse(phase:float)->float:
	var t:=fposmod(phase+.14,1.0)
	return smoothstep(0.0,.29,t) * (1.0-smoothstep(.29,.92,t))

## The authored emission marker sits on the central amber seed. This small
## accent uses a per-instance material, so another shield cannot change it.
static func _seed_pulse(prop:Node3D,phase:float,active:bool)->void:
	var marker:=prop.find_child("EffectOrigin",true,false) as Node3D
	if marker==null:return
	var glow:=marker.get_node_or_null("BulwarkSeedGlow") as MeshInstance3D
	if glow==null and not active:return
	if glow==null:
		if seed_mesh==null:
			seed_mesh=SphereMesh.new();seed_mesh.radius=.035;seed_mesh.height=.07;seed_mesh.radial_segments=12;seed_mesh.rings=6
		glow=MeshInstance3D.new();glow.name="BulwarkSeedGlow";glow.mesh=seed_mesh
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.material_override=mat;glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(glow);glow.position=Vector3(0,0,.016)
	glow.visible=active
	if active:
		var energy:=pulse(phase)
		glow.scale=Vector3.ONE*lerpf(.72,1.15,energy)
		(glow.material_override as StandardMaterial3D).albedo_color=Color(1.0,.76,.29,lerpf(.25,.60,energy))

static func _branch(tool:SurfaceTool,points:PackedVector3Array,width:float,color:Color)->void:
	for i in range(points.size()-1):
		var a:=points[i];var b:=points[i+1]
		var direction:Vector3=(b-a).normalized()
		var side:=direction.cross(Vector3.UP).normalized()
		var up:=side.cross(direction).normalized()
		var ra:=width*(1.0-float(i)/points.size());var rb:=width*(1.0-float(i+1)/points.size())
		for j in 5:
			var angle:=TAU*j/5.0;var next:=TAU*(j+1)/5.0
			var u:=side*cos(angle)+up*sin(angle);var v:=side*cos(next)+up*sin(next)
			for vertex:Vector3 in [a+u*ra,b+u*rb,b+v*rb,a+u*ra,b+v*rb,a+v*ra]:
				tool.set_color(color.lerp(Color("#d7ac62"),.18*float(i)/points.size()));tool.add_vertex(vertex)

static func _build_meshes()->void:
	if not root_meshes.is_empty():return
	for variant in 3:root_meshes.append(_root_mesh(variant))
	root_material=StandardMaterial3D.new();root_material.vertex_color_use_as_albedo=true;root_material.roughness=.85
	root_material.cull_mode=BaseMaterial3D.CULL_DISABLED

static func _root_mesh(variant:int)->ArrayMesh:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var x:=float(i-1)*.033
		var phase:=float(i)*1.8+float(variant)*1.31
		var start:=.515+.11*(.5+.5*sin(phase))
		var finish:=.97-.10*(.5+.5*cos(phase*1.8))
		var points:=PackedVector3Array()
		for j in 8:
			var t:=float(j)/7.0
			points.append(Vector3(x+sin(phase+t*5.8)*.028*sin(t*PI),.018+sin(t*PI)*(.11+.038*sin(phase)),lerpf(start,finish,t)))
		_branch(tool,points,.034 if i==1 else .022,Color("#6c4b2b") if i==1 else Color("#4e3c26"))
		for j in [2,5]:
			var at:=points[j]
			var side:=1.0 if (i+j)%2==0 else -1.0
			var height:=.045+.095*(.5+.5*cos(phase+float(j)))
			_branch(tool,PackedVector3Array([at,at+Vector3(.018*side,height*.78,.021),at+Vector3(.039*side,height,.043)]),.016,Color("#8f7349"))
	tool.generate_normals()
	return tool.commit()

static func update_front(actor:Dictionary,origin:Vector3,direction:Vector3,reach:float,phase:float,active:bool,field:Variant=null,world_offset:=Vector3.ZERO)->void:
	var prop:Node3D=actor.visual_weapon
	_seed_pulse(prop,phase,active)
	var front:=prop.get_node_or_null("MaintainedRootFront") as Node3D
	if not active:
		if front!=null:front.hide()
		return
	if front==null:
		_build_meshes()
		front=Node3D.new();front.name="MaintainedRootFront";prop.add_child(front);front.top_level=true
		for i in CLUMPS:
			var clump:=MeshInstance3D.new();clump.mesh=root_meshes[(i*7)%root_meshes.size()];clump.material_override=root_material
			clump.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;front.add_child(clump)
	front.show()
	direction.y=0;direction=direction.normalized()
	if direction.is_zero_approx():direction=Vector3.BACK
	front.global_transform=Transform3D(Basis(Vector3.UP,atan2(direction.x,direction.z)),origin)
	var profile:=Motion.profile("bulwark")
	var inner:=reach*float(profile.maintained.inner_fraction)
	var span:=float(profile.span)
	for index in CLUMPS:
		var t:=float(index+.5)/CLUMPS
		var angle:=lerpf(-span*.5,span*.5,t)
		var axis:=Vector3.BACK.rotated(Vector3.UP,angle)
		var ray:=direction.rotated(Vector3.UP,angle)
		var end:=reach
		if field!=null:
			var at:=origin-world_offset
			end=clampf(at.distance_to(field.projectile_endpoint(at,at+ray*reach,.025)),0.0,reach)
		var clump:=front.get_child(index) as MeshInstance3D
		clump.visible=end>inner+.025
		if not clump.visible:continue
		var stretch:=(end-inner)/maxf(.01,1.0-float(profile.maintained.inner_fraction))
		# Only lift the tips. The clipped endpoints and inner edge stay fixed.
		var lift:=pulse(phase-.24*absf(t-.5))
		var height:=.66+.68*lift+.08*sin(phase*TAU+index*.47)
		clump.basis=Basis(Vector3.UP,angle).scaled_local(Vector3(reach,height,stretch))
		clump.position=axis*(inner-stretch*float(profile.maintained.inner_fraction))
