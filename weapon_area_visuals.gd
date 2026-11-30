extends RefCounted
## Bounded decorative cloud resource. The event's world path, radius and
## lifetime come from the accepted weapon record, not particle movement.
const MOTES:=18
static var mist_mesh:QuadMesh
static var mist_texture:GradientTexture2D
static var rim_mesh:TorusMesh
static var seed_mesh:SphereMesh

static func _resources()->void:
	if mist_mesh!=null:return
	var gradient:=Gradient.new();gradient.offsets=PackedFloat32Array([0,.38,1])
	gradient.colors=PackedColorArray([Color(1,1,1,.74),Color(1,1,1,.36),Color(1,1,1,0)])
	mist_texture=GradientTexture2D.new();mist_texture.width=64;mist_texture.height=64;mist_texture.gradient=gradient
	mist_texture.fill=GradientTexture2D.FILL_RADIAL;mist_texture.fill_from=Vector2(.5,.5);mist_texture.fill_to=Vector2(1,.5)
	mist_mesh=QuadMesh.new();mist_mesh.size=Vector2.ONE
	rim_mesh=TorusMesh.new();rim_mesh.inner_radius=.98;rim_mesh.outer_radius=1.0;rim_mesh.rings=32;rim_mesh.ring_segments=5
	seed_mesh=SphereMesh.new();seed_mesh.radius=.095;seed_mesh.height=.19;seed_mesh.radial_segments=8;seed_mesh.rings=4

static func _material(color:Color,billboard:bool)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=color
	if billboard:
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;mat.albedo_texture=mist_texture
	return mat

static func create(parent:Node3D,event:Dictionary,offset:Vector3)->Dictionary:
	_resources()
	var root:=Node3D.new();parent.add_child(root);root.position=offset
	var cloud:=Node3D.new();root.add_child(cloud);cloud.name="SporeCloud"
	var tint:=Color(event.color)
	var mist:=_material(Color(tint,.42),true)
	var accent:=_material(Color(Color("#e7efcf"),.56),true)
	for i in MOTES:
		var mote:=MeshInstance3D.new();mote.mesh=mist_mesh;mote.material_override=mist if i%3!=0 else accent
		mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;cloud.add_child(mote)
	var rim:=MeshInstance3D.new();rim.mesh=rim_mesh;rim.material_override=_material(Color(tint,.27),false)
	rim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;cloud.add_child(rim);rim.name="AreaEdge"
	if event.shape!="spore_staff_cloud":
		var seed_visual:=MeshInstance3D.new();seed_visual.mesh=seed_mesh;seed_visual.material_override=_material(Color("#f3eab2"),false)
		seed_visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;cloud.add_child(seed_visual);seed_visual.name="GrowingSeed"
	return {"root":root,"weapon_area":cloud,"area_mist":mist,"area_accent":accent}

static func pose(effect:Dictionary,observer:Vector3,sight:float)->void:
	var event:Dictionary=effect.event
	var age:=clampf(float(effect.age),0,float(event.duration))
	var a:=Vector3(event.from[0],event.from[1],event.from[2]);var b:=Vector3(event.to[0],event.to[1],event.to[2])
	var radius:=float(event.reach)
	if event.shape in ["seed_focus_growth","seed_focus_burst"]:
		_pose_seed(effect,b,radius,observer,sight,age)
		return
	var center:=a.move_toward(b,maxf(0,float(event.get("width",0)))*age)
	var cloud:Node3D=effect.weapon_area
	cloud.position=center
	effect.root.visible=center.distance_to(observer)<=sight+radius and age<float(event.duration)
	var interval:=maxf(.1,float(event.get("contact",.5)))
	var pulse:=exp(-fposmod(age,interval)*9.0)
	var fade:=smoothstep(0,.10,age)*(1-smoothstep(float(event.duration)-.20,float(event.duration),age))
	effect.area_mist.albedo_color=Color(Color(event.color),(.30+.15*pulse)*fade)
	effect.area_accent.albedo_color=Color(Color("#e7efcf"),(.38+.15*pulse)*fade)
	for i in MOTES:
		var angle:=float(i)*2.399963+age*(.21+.06*float(i%3))
		var distance:=radius*(.20+.59*float(i%7)/6.0)
		var mote:MeshInstance3D=cloud.get_child(i)
		mote.position=Vector3(cos(angle)*distance,.18+.42*(.5+.5*sin(age*1.6+i*1.8)),sin(angle)*distance)
		mote.scale=Vector3.ONE*(.28+.20*float(i%4)/3.0)*radius
	var rim:MeshInstance3D=cloud.get_node("AreaEdge")
	rim.scale=Vector3(radius,.18,radius);rim.position.y=.035
	(rim.material_override as StandardMaterial3D).albedo_color=Color(Color(event.color),(.12+.15*pulse)*fade)

static func _pose_seed(effect:Dictionary,center:Vector3,radius:float,observer:Vector3,sight:float,age:float)->void:
	var event:Dictionary=effect.event;var cloud:Node3D=effect.weapon_area
	var phase:=clampf(age/float(event.duration),0,1);var burst:bool=event.shape=="seed_focus_burst"
	cloud.position=center;effect.root.visible=center.distance_to(observer)<=sight+radius and phase<1
	var fade:=1.0-phase if burst else .45+.55*phase
	effect.area_mist.albedo_color=Color(Color(event.color),.56*fade)
	effect.area_accent.albedo_color=Color(Color("#f9f0cc"),.85*fade)
	for i in MOTES:
		var f:=float(i)/float(MOTES-1);var angle:=i*2.399963
		var reach:=radius*(.2+.8*f)*(sqrt(phase) if burst else .14+.36*phase)
		var mote:MeshInstance3D=cloud.get_child(i)
		mote.position=Vector3(cos(angle)*reach,.07+.55*(sin(phase*PI) if burst else phase)*(.4+.6*f),sin(angle)*reach)
		mote.scale=Vector3.ONE*(.12+.1*f)*(1.0+.5*phase)
	var rim:MeshInstance3D=cloud.get_node("AreaEdge")
	rim.scale=Vector3(radius,.12,radius);rim.position.y=.04
	(rim.material_override as StandardMaterial3D).albedo_color=Color(Color(event.color),.30*fade)
	var seed_visual:MeshInstance3D=cloud.get_node("GrowingSeed")
	seed_visual.position.y=.06+.15*phase;seed_visual.scale=Vector3.ONE*(1.0+phase) if not burst else Vector3.ONE*fade
