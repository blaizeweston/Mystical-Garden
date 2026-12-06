extends Node3D
## The approved root-charge ribbons, soft halos and spores, sampled directly
## from presentation time. No timers, gameplay state, or shared materials.
const RIBBON=preload("res://assets/enemies/nightbloom_presentation/spell_ribbon.gdshader")
const HALO=preload("res://assets/enemies/nightbloom_presentation/spell_halo.gdshader")
const MOTE=preload("res://assets/enemies/nightbloom_presentation/spell_mote.gdshader")
const Feedback=preload("res://enemy_move_feedback.gd")
const VIOLET=Color(.68,.27,1)
const PETAL=Color(1,.5,.93)
const CORE=Color(.83,.72,1)
const AURA=Color(.44,.43,.95)
const SPORE=Color(.76,.60,1)
const MAX_MOTES=148
var ribbon:=ImmediateMesh.new()
var ribbon_material:=ShaderMaterial.new()
var motes:=MultiMesh.new()
var mote_template:Mesh
var halos:Array[MeshInstance3D]=[]
var shader_style:Dictionary={}
var particle_style:Dictionary={}
var _count:=0
var _drawing:=false
var _camera:=Vector3(3.3,14,14)
var _pixel:=.02

func _ready()->void:
	var ribbon_node:=MeshInstance3D.new();ribbon_node.mesh=ribbon;ribbon_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(ribbon_node)
	ribbon_material.shader=RIBBON
	var mesh:=SphereMesh.new();mesh.radius=1.;mesh.height=2.;mesh.radial_segments=6;mesh.rings=3
	var mat:=ShaderMaterial.new();mat.shader=MOTE;mesh.material=mat
	mote_template=mesh
	motes.transform_format=MultiMesh.TRANSFORM_3D;motes.use_colors=true;motes.mesh=mesh;motes.instance_count=MAX_MOTES;motes.visible_instance_count=0
	var particles:=MultiMeshInstance3D.new();particles.multimesh=motes;particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(particles)
	for i in 3:
		var halo:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2.ONE;halo.mesh=quad
		var surface:=ShaderMaterial.new();surface.shader=HALO;halo.material_override=surface;halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(halo);halos.append(halo);halo.hide()
	configure(shader_style,particle_style)

func configure(shaders:Dictionary,particles:Dictionary)->void:
	shader_style=shaders.duplicate();particle_style=particles.duplicate()
	if not is_node_ready():return
	ribbon_material.shader=shaders.get("ribbon_shader",RIBBON)
	for halo in halos:halo.material_override.shader=shaders.get("halo_shader",HALO)
	# Every emitter owns its mesh and material; resources supplied by a
	# contributor are duplicated, not edited or cached as mutable instances.
	var mesh:Mesh=particles.get("mesh",mote_template)
	mesh=mesh.duplicate(true)
	var material:Material=particles.get("material")
	if material==null:
		var default_material:=ShaderMaterial.new();default_material.shader=MOTE;material=default_material
	else:material=material.duplicate(true)
	for i in mesh.get_surface_count():mesh.surface_set_material(i,material)
	motes.mesh=mesh

func begin()->void:
	ribbon.clear_surfaces();_drawing=false;_count=0
	for halo in halos:halo.hide()
	var camera:=get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		_camera=to_local(camera.global_position)
		_pixel=camera.size/maxf(100.,get_viewport().get_visible_rect().size.y)/maxf(.01,global_basis.get_scale().x)

func end()->void:
	if _drawing:ribbon.surface_end()
	motes.visible_instance_count=_count

func strip(points:PackedVector3Array,width:float,tint:Color,energy:float,tapered:=true)->void:
	if not shader_style.get("enabled",true) or points.size()<2:return
	energy*=float(shader_style.get("energy",1.0))
	if energy<.005:return
	if not _drawing:ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ribbon_material);_drawing=true
	var previous:=PackedVector3Array()
	for i in points.size():
		var t:=float(i)/(points.size()-1)
		var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var offset:Vector3=tangent.cross((_camera-points[i]).normalized()).normalized()*maxf(width*float(shader_style.get("width",1.)),_pixel*.68)
		if tapered:offset*=.17+.83*sin(t*PI)
		var edges:=PackedVector3Array([points[i]-offset,points[i]+offset])
		if i>0:
			ribbon.surface_set_color(Color(tint*Color(shader_style.get("tint",Color.WHITE)),energy*(lerpf(.35,1.,t) if tapered else 1.)))
			for pair in [[previous[0],0.],[previous[1],1.],[edges[1],1.],[previous[0],0.],[edges[1],1.],[edges[0],0.]]:
				ribbon.surface_set_uv(Vector2(pair[1],t));ribbon.surface_add_vertex(pair[0])
		previous=edges

func mote(at:Vector3,size:float,tint:Color,energy:float)->void:
	if not particle_style.get("enabled",true) or _count>=MAX_MOTES or energy<.01:return
	var scale_factor:=maxf(size*float(particle_style.get("size",1.)),_pixel*.51)
	motes.set_instance_transform(_count,Transform3D(Basis.from_scale(Vector3.ONE*scale_factor),at))
	motes.set_instance_color(_count,Color(tint*Color(particle_style.get("tint",Color.WHITE)),clampf(energy,0.,1.)))
	_count+=1

func glow(slot:int,at:Vector3,size:float,energy:float,tint:Color)->void:
	var halo:=halos[slot]
	if not shader_style.get("enabled",true) or energy<=.008:halo.hide();return
	halo.position=at;halo.show()
	if not at.is_equal_approx(_camera):
		var toward:Vector3=(to_global(_camera)-halo.global_position).normalized()
		halo.look_at(to_global(_camera),Vector3.BACK if absf(toward.dot(Vector3.UP))>.99 else Vector3.UP)
	halo.scale=Vector3.ONE*size
	halo.material_override.set_shader_parameter("tint",tint*Color(shader_style.get("tint",Color.WHITE)))
	halo.material_override.set_shader_parameter("strength",clampf(energy*float(shader_style.get("energy",1.)),0.,1.))

static func curve(points:PackedVector3Array,t:float)->Vector3:
	var n:=clampf(t,0.,1.)*(points.size()-1);var j:=mini(floori(n),points.size()-2)
	return points[j].cubic_interpolate(points[j+1],points[maxi(0,j-1)],points[mini(j+2,points.size()-1)],n-j)

func body(time:float,progress:float,stalk:PackedVector3Array,vine:PackedVector3Array,orb:Vector3)->void:
	begin()
	for band in 2:
		var path:=PackedVector3Array();var start:=time*(1.18-.28*band)+2.9*band
		for j in 29:
			var t:=j/28.;var a:=start+PI*1.19*t;var r:=.52+band*.067+.07*sin(a+t*PI)
			path.append(Vector3(sin(a)*r,.12+band*.38+t*.28+.052*sin(t*TAU+start),cos(a)*r))
		strip(path,.045,AURA,.20);strip(path,.012,SPORE,.12)
	var particle_time:=time*float(particle_style.get("speed",1.))
	for i in clampi(roundi(27*float(particle_style.get("density",1.))),0,50):
		var t:=fposmod(particle_time*(.136+.008*(i%5))+i*.17378,1.)
		var a:=particle_time*(.75+.16*(i%4))+.93*TAU*t+i*2.39996;var r:=.437+.17*cos(i*1.81)+.16*sin(PI*t)
		mote(Vector3(sin(a)*r,.07+t*(1.34+.22*sin(i*1.75)),cos(a)*r),.009+.002*(i%4),SPORE,pow(sin(t*PI),.75)*.58)
	glow(0,Vector3(0,.48,0),1.15,.2,AURA)
	if progress>0.0 and stalk.size()>1 and vine.size()>1:
		var rise:=smoothstep(0.,.77,progress)
		for strand in 2:
			var path:=PackedVector3Array()
			for j in 37:
				var t:=j/36.;var angle:=strand*PI-time*2.14+TAU*1.34*t;var r:=lerpf(.43,.235,t)*(1.-smoothstep(.72,1.,t))
				path.append(curve(stalk,t)+Vector3(sin(angle)*r,0,cos(angle)*r))
			for j in range(1,25):
				var t:=j/24.;var a:=t*9.8-time*3.12+PI*strand
				path.append(curve(vine,t)+Vector3(cos(a),sin(a)*.62,sin(a+.9))*sin(PI*t)*.053)
			var filled:=PackedVector3Array();var count:=maxi(2,ceili(rise*(path.size()-1)))
			for j in count+1:filled.append(curve(path,rise*j/count))
			strip(filled,.027 if strand==0 else .016,VIOLET if strand==0 else PETAL,.84)
			if strand==0:strip(filled,.008,CORE,.91)
			for i in clampi(roundi(18*float(particle_style.get("density",1.))),0,32):
				var t:=fposmod(i/18.+particle_time*.74+strand*.13,1.)
				if t<=rise:mote(curve(path,t),lerpf(.008,.019,t),CORE if strand==0 else PETAL,.82)
		glow(1,orb,.70,smoothstep(.4,1.,progress),PETAL)
		glow(2,Vector3(0,.075,.14),.68,.45*(1.-smoothstep(.18,.77,progress)),VIOLET)
	end()

static func flight_point(from:Vector3,to:Vector3,phase:float)->Vector3:
	return Feedback.spore_position(from,to,phase)

static func in_sight(at:Vector3,observer:Vector3,sight:float)->bool:
	return Feedback.spore_in_sight(at,observer,sight)

func flight(from:Vector3,to:Vector3,phase:float,observer:=Vector3.ZERO,sight:=INF)->void:
	begin();var at:=flight_point(from,to,phase)
	if in_sight(at,observer,sight):
		var path:=PackedVector3Array()
		for i in 16:
			var point:=flight_point(from,to,lerpf(maxf(0.,phase-.45),phase,i/15.))
			if in_sight(point,observer,sight):path.append(point)
		strip(path,.035,VIOLET,.85);strip(path,.013,CORE,.92)
		glow(0,at,.64,.92,CORE)
		mote(at,.075,CORE,1.)
		for i in clampi(roundi(16*float(particle_style.get("density",1.))),0,32):
			var p:=fposmod(i/16.+phase*3.*float(particle_style.get("speed",1.)),1.)
			var point:=flight_point(from,to,maxf(0.,phase-p*.45))+Vector3(cos(i*4.4),sin(i*1.7),sin(i*2.8))*p*.065
			if in_sight(point,observer,sight):mote(point,lerpf(.019,.005,p),PETAL,(1.-p)*.8)
	if phase<.25 and in_sight(from,observer,sight):glow(1,from,.82,1.-phase/.25,PETAL)
	end()

func burst(at:Vector3,radius:float,phase:float,observer:=Vector3.ZERO,sight:=INF)->void:
	begin();var fade:=1.-smoothstep(0.,1.,phase)
	if in_sight(at,observer,sight):glow(0,at+Vector3.UP*.1,minf(radius*1.3,1.65),fade,PETAL)
	for i in clampi(roundi(36*float(particle_style.get("density",1.))),0,72):
		var angle:=i*2.39996;var distance:=radius*(.22+.52*(.5+.5*sin(i*2.41)))*sin(phase*PI*.5)
		var point:=at+Vector3(cos(angle)*distance,.02+(.17+.24*(.5+.5*sin(i*1.92)))*sin(phase*PI*.87),sin(angle)*distance)
		if in_sight(point,observer,sight):mote(point,.023+.008*(i%4),PETAL if i%3==0 else CORE,fade)
	end()
