extends RefCounted
## One rigid prepared forearm prop and a bounded, purely decorative root front.
## There are no collision shapes or combat decisions in this presentation owner.
const Motion=preload("res://weapon_motion.gd")
const RootShader=preload("res://assets/shaders/bulwark_roots.gdshader")
const CLUMPS:=11
static var root_meshes:Array[ArrayMesh]=[]
static var root_material:ShaderMaterial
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
static func _seed_pulse(marker:Node3D,phase:float,active:bool)->void:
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

## Store offsets from the curved spine in the mesh. UV.x locates each ring
## on the spine so the fine roots and short forks stay joined as it bends.
static func _strand(tool:SurfaceTool,first:int,points:PackedVector3Array,from:float,to:float,radius:float,sides:int,bark:Color)->int:
	for i in points.size():
		var f:=float(i)/(points.size()-1)
		var t:=lerpf(from,to,f)
		var width:=radius * pow(1.0-f,.54) * (1.0+.135*sin(t*21.0)+.075*cos(t*59.0))
		for j in sides:
			var angle:=TAU*j/sides+t*4.0+.16*sin(t*23.0)
			var normal:=Vector3(cos(angle),sin(angle),0.0)
			var ridge:=1.0 if j==1 else .45+.31*cos(3.6*j)
			tool.set_color(bark.lerp(Color("#dba450"),.15*ridge+.60*f*f))
			tool.set_uv(Vector2(t,ridge))
			tool.set_normal(normal)
			tool.add_vertex(points[i]+normal*width*(.72+.41*ridge))
			if i==0:continue
			var a:=first+(i-1)*sides+j
			var b:=first+(i-1)*sides+(j+1)%sides
			for vertex:int in [a,a+sides,b+sides,a,b+sides,b]:tool.add_index(vertex)
	return first+points.size()*sides

static func _root_mesh(variant:int)->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var twist:=variant*TAU/3.0
	var stem:=PackedVector3Array()
	var runner:=PackedVector3Array()
	for i in 33:
		var t:=i/32.0
		var spin:=twist+t*8.5
		var curl:=Vector3(cos(spin),sin(spin),0.)
		stem.append(curl*.054*sin(t*PI))
		runner.append(stem[i] - curl*.11*sin(t*PI) + Vector3(.064*cos(twist),.12,-.075)*smoothstep(.66,1.,t))
	var first:=_strand(tool,0,stem,0.,1.,.068,8,Color("#714c31"))
	first=_strand(tool,first,runner,0.,1.,.036,5,Color("#895d30"))
	for i:int in [8+variant,15+variant,22,26]:
		var base:=stem[i]
		var side:=1.0 if (i+variant)%2==0 else -1.0
		var branch:=PackedVector3Array([
			base,base+Vector3(.059*side,.058,-.031),base+Vector3(.118*side,.093,-.052),
			base+Vector3(.165*side,.087,-.095),base+Vector3(.202*side,.051,-.109)])
		first=_strand(tool,first,branch,i/32.0,(i+5)/32.0,.029,5,Color("#926334"))
	return tool.commit()

static func _build_meshes()->void:
	if not root_meshes.is_empty():return
	for variant in 3:root_meshes.append(_root_mesh(variant))
	root_material=ShaderMaterial.new()
	root_material.shader=RootShader

static func update_front(actor:Dictionary,origin:Vector3,direction:Vector3,reach:float,phase:float,active:bool,field:Variant=null,world_offset:=Vector3.ZERO)->void:
	var prop:Node3D=actor.visual_weapon
	var marker:=prop.find_child("EffectOrigin",true,false) as Node3D
	if marker!=null:_seed_pulse(marker,phase,active)
	var front:=prop.get_node_or_null("MaintainedRootFront") as Node3D
	if not active or marker==null:
		if front!=null:front.hide()
		return
	if front==null:
		_build_meshes()
		front=Node3D.new();front.name="MaintainedRootFront";prop.add_child(front);front.top_level=true
		for i in CLUMPS:
			var clump:=MeshInstance3D.new();clump.mesh=root_meshes[(i*7)%root_meshes.size()];clump.material_override=root_material
			clump.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;front.add_child(clump)
			# Golden angle offsets neighbouring roots without random per-frame noise.
			clump.set_instance_shader_parameter("braid",i*2.39996)
	front.show()
	direction.y=0;direction=direction.normalized()
	if direction.is_zero_approx():direction=Vector3.BACK
	front.global_transform=Transform3D(Basis(Vector3.UP,atan2(direction.x,direction.z)),origin)
	var profile:=Motion.profile("bulwark")
	var inner:=reach*float(profile.maintained.inner_fraction)
	var span:=float(profile.span)
	var extension:=float(actor.field_rig.get("bulwark_present",1.0))
	var source:=front.to_local(marker.global_position)
	for index in CLUMPS:
		var t:=float(index+.5)/CLUMPS
		var angle:=lerpf(-span*.5,span*.5,t)
		var ray:=direction.rotated(Vector3.UP,angle)
		var end:=reach
		if field!=null:
			var at:=origin-world_offset
			end=clampf(at.distance_to(field.projectile_endpoint(at,at+ray*reach,.025)),0.0,reach)
		var clump:=front.get_child(index) as MeshInstance3D
		clump.visible=end>inner+.025
		if not clump.visible:continue
		clump.basis=Basis(Vector3.UP,angle)
		var seed:=clump.basis.inverse()*source
		# Center roots lead the spreading fan. The stance only gates the first
		# extension, never the repeated combat pulses or their hit tests.
		var growth:=smoothstep(0.0,.66+.68*absf(t-.5),extension)
		clump.custom_aabb=AABB(Vector3(0.,0.,end),Vector3.ZERO).expand(seed).expand(Vector3(0.,0.,inner)).grow(.53)
		clump.set_instance_shader_parameter("seed",seed)
		clump.set_instance_shader_parameter("front",Vector4(inner,end,phase,growth))
