extends Node3D
## Bounded deterministic presentation particles, sampled from actual cue time.
## No physics, timers or gameplay owners. One multimesh per effect/actor.
const MOTE=preload("res://assets/enemies/cinderbole_presentation/cinderbole_mote.gdshader")
const HOT:=Color("#ffab52")
const COAL:=Color("#ed5521")
const ASH:=Color("#8e7769")
const CAP:=72
var motes:=MultiMesh.new()
var mesh_node:MultiMeshInstance3D
var template:Mesh
var style:Dictionary={}
var count:=0
var extent:=0.

func _ready()->void:
	var sphere:=SphereMesh.new();sphere.radius=1.;sphere.height=2.;sphere.radial_segments=6;sphere.rings=2
	var material:=ShaderMaterial.new();material.shader=MOTE;sphere.material=material
	template=sphere
	motes.transform_format=MultiMesh.TRANSFORM_3D;motes.use_colors=true;motes.mesh=sphere;motes.instance_count=CAP;motes.visible_instance_count=0
	mesh_node=MultiMeshInstance3D.new();mesh_node.multimesh=motes;mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh_node)

func configure(values:Dictionary)->void:
	style=values.duplicate()
	var source:Mesh=style.get("mesh",template)
	var selected:Mesh=source.duplicate(true)
	var material:Material=style.get("material")
	if material==null:
		material=ShaderMaterial.new();material.shader=MOTE
	else:material=material.duplicate(true)
	for i in selected.get_surface_count():selected.surface_set_material(i,material)
	motes.mesh=selected

func begin()->void:count=0;extent=0.
func end()->void:motes.visible_instance_count=count
static func random(i:int,j:int)->float:return fposmod(sin(float(i)*13.836+float(j)*11.173)*43758.5453,1.)

func mote(at:Vector3,size:float,tint:Color,alpha:float,elongate:=1.)->void:
	if not style.get("enabled",true) or count>=CAP or alpha<.005:return
	var factor:=size*float(style.get("size",1.))
	var shape:=Vector3(factor,factor*elongate,factor)
	motes.set_instance_transform(count,Transform3D(Basis.from_scale(shape),at))
	motes.set_instance_color(count,Color(tint*Color(style.get("tint",Color.WHITE)),clampf(alpha,0.,1.)))
	count+=1

func ambient(time:float,crown:Vector3,bough:Vector3,heat:float,moving:float,cracks:int)->void:
	begin()
	var density:=float(style.get("density",1.));var clock:=time*float(style.get("speed",1.))
	var n:=clampi(roundi((9.+cracks*3.+10.*heat+4.*moving)*density),0,44)
	for i in n:
		var source:=crown if i%3!=0 else bough
		var t:=fposmod(clock*(.64+random(i,1)*.55)+random(i,2),1.)
		var a:=TAU*random(i,3)+clock*.5;var r:=.05+.16*random(i,4)+.16*t
		var at:=source+Vector3(cos(a)*r,.10+t*(.45+.36*heat),sin(a)*r)
		mote(at,.018+.022*random(i,6),COAL.lerp(HOT,random(i,5)),sin(t*PI)*(.45+.35*heat),1.6)
	end()

func patch(center:Vector3,radius:float,active:bool,left:float,total:float,time:float,observer:Vector3,sight:float)->void:
	begin()
	var strength:=smoothstep(0.,.32,left) if active else .0
	var clock:=time*float(style.get("speed",1.))
	for i in clampi(roundi(16*float(style.get("density",1.))),0,30):
		var a:=TAU*random(i,1);var r:=radius*.78*sqrt(random(i,2))
		var base:=center+Vector3(cos(a)*r,.05,sin(a)*r)
		if Vector2(base.x,base.z).distance_to(Vector2(observer.x,observer.z))>sight:continue
		var t:=fposmod(clock*(.65+random(i,4)) + random(i,5),1.)
		if i%2==0:
			mote(base,.035+.02*random(i,3),Color("#493229").lerp(COAL,strength*(.45+.55*sin(t*PI))),.82, .48)
		elif active:
			mote(base+Vector3.UP*(.04+.32*t),.018+.017*random(i,3),HOT,strength*sin(t*PI)*.78,1.6)
		extent=maxf(extent,r)
	end()

func rupture(center:Vector3,radius:float,phase:float,observer:Vector3,sight:float)->void:
	begin()
	var t:=clampf(phase,0.,1.);var fade:=1.-smoothstep(.35,1.,t)
	var spread:=sqrt(t)
	for i in clampi(roundi(46.*float(style.get("density",1.))),0,CAP):
		var angle:=TAU*random(i,1)
		var r:=radius*(.13+.76*random(i,2))*spread
		var at:=center+Vector3(cos(angle)*r,.09+sin(t*PI)*(.35+.85*random(i,3)),sin(angle)*r)
		if Vector2(at.x,at.z).distance_to(Vector2(observer.x,observer.z))>sight:continue
		var ash:=i%4==0
		mote(at,.023+.040*random(i,4),ASH if ash else COAL.lerp(HOT,random(i,5)),fade*(.45 if ash else .95),1.2 if ash else 2.1)
		extent=maxf(extent,r)
	end()
