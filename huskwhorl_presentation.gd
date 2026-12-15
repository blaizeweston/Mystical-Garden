extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## The three rigid meshes are purely presentation. Their placement is
## sampled from admitted flight, the captured warning and actual recovery.
const ART="res://assets/enemies/huskwhorl_presentation/huskwhorl_review.glb"
const SEAM_SHADER=preload("res://assets/shaders/huskwhorl_seed.gdshader")
const SEED_SIZE:=1.08
const TEAL:=Color("#79dfce")
const SHELL_TONE:=Color(.78,.70,.60)
const SEGMENTS:=10
const SIDES:=5
# Study 04. Align each imported tip pair vertically before pitching the rotor.
const UPRIGHT:=[Basis(Vector3.BACK,1.722196),Basis(Vector3.BACK,1.799819)]
const MIDPOINT:=[Vector3(-.186799,.327587,.000894),Vector3(.253223,-.308202,.000213)]
# The two asymmetric shells fit the common part of the eight spots in world metres.
const RADIUS:=[1.448,1.521]
const WIDTH:=[.803,.737]
const LENGTH:=[1.166,1.073]
const EDGE_ANGLE:=.065
const LIFT_SECONDS:=.83
static var _support:=0.
var seed:MeshInstance3D
var shells:Array[MeshInstance3D]=[]
var seed_sockets:Array[Node3D]=[]
var shell_sockets:Array[Node3D]=[]
var seed_material:ShaderMaterial
var shell_material:BaseMaterial3D
var tendril_material:StandardMaterial3D
var tendrils:MeshInstance3D
var strands:=ArrayMesh.new()
var _vertices:=PackedVector3Array()
var _indices:=PackedInt32Array()
var _curve:=PackedVector3Array()
var starts:Array[Vector3]=[]
var ends:Array[Vector3]=[]
var mode:="hover"
var progress:=0.
var spread:=0.
var loaded:=false
var _style:Dictionary={}
var _last_grounded:=false
var _lift:=1.
var _yaw:=0.
var _takeoff:=0.

func _ready()->void:
	var imported:Node3D=Sources.scene(ART).instantiate()
	add_child(imported)
	seed=imported.find_child("Seed",true,false)
	seed.name="HuskwhorlSeed"
	for suffix in ["A","B"]:
		var shell:MeshInstance3D=imported.find_child("Shell"+suffix,true,false)
		shells.append(shell)
		seed_sockets.append(seed.find_child("SeedSocket"+suffix,true,false))
		shell_sockets.append(shell.find_child("ShellSocket"+suffix,true,false))
	var base:BaseMaterial3D=seed.get_active_material(0)
	seed_material=ShaderMaterial.new();seed_material.shader=SEAM_SHADER
	seed_material.set_shader_parameter("source_albedo",base.albedo_texture)
	seed_material.set_shader_parameter("source_normal",base.normal_texture)
	var orm:Texture2D=base.get("orm_texture") if base is ORMMaterial3D else base.get("roughness_texture")
	if orm==null:orm=base.get("metallic_texture")
	seed_material.set_shader_parameter("source_orm",orm)
	for i in 2:
		var s:=seed_sockets[i].position
		seed_material.set_shader_parameter("seam_a" if i==0 else "seam_b",Vector2(s.x,s.y))
	seed.material_override=seed_material
	shell_material=base.duplicate();shell_material.albedo_color=SHELL_TONE
	for shell in shells:shell.material_override=shell_material
	if _support==0.:
		var vertices:PackedVector3Array=seed.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in vertices:_support=maxf(_support,-v.z*SEED_SIZE)
	_prepare_strands()
	tendril_material=StandardMaterial3D.new()
	tendril_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tendril_material.albedo_color=TEAL
	tendril_material.emission_enabled=true;tendril_material.emission=TEAL;tendril_material.emission_energy_multiplier=.35
	tendrils=MeshInstance3D.new();tendrils.name="AttachedTealTendrils";tendrils.mesh=strands
	tendrils.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tendrils)
	loaded=true
	hover(0.,Vector3.ZERO,1.)

func configure_styles(values:Dictionary)->void:
	_style=values.duplicate()
	var tint:Color=values.get("tint",TEAL)
	if values.has("tint"):tint=TEAL*Color(values.tint)
	seed_material.set_shader_parameter("seam_tint",Vector3(tint.r,tint.g,tint.b))
	seed_material.set_shader_parameter("strength",float(values.get("energy",1.)) if values.get("enabled",true) else 0.)
	tendril_material.albedo_color=tint
	tendril_material.emission=tint
	tendril_material.emission_energy_multiplier=.35*float(values.get("energy",1.))
	tendrils.visible=values.get("enabled",true)

func _position_piece(piece:MeshInstance3D,at:Vector3,rotation:Quaternion,factor:float)->void:
	piece.transform=Transform3D(Basis(rotation).scaled(Vector3.ONE*factor),at)

# Both the Workbench and Stage sample these poses. Land age starts at zero
# only on a confirmed drop. A blocked drop can never open the grounded ring.
func hover(time:float,_travel:Vector3,world_scale:float,load_amount:=0.,lift:=1.,departure:=0.)->void:
	mode="drop_tell" if load_amount>0. else "hover"
	progress=load_amount
	var yaw:=_flight_yaw(time,load_amount)
	if lift<1.:
		# Wind up in the same direction from the last real grounded orientation.
		var end_angle:=_flight_yaw(time+(1.-lift)*LIFT_SECONDS,load_amount)
		yaw=departure+fposmod(end_angle-departure,TAU)*lift*lift
	_pose(time,world_scale,yaw,load_amount,lift)

static func _flight_yaw(time:float,gather:float)->float:
	return TAU*(.77*time+.17*gather*gather)+.16

func grounded(time:float,world_scale:float,trail:Vector3=Vector3.ZERO,drop_age:=1.)->void:
	mode="drop_land" if drop_age<.33 else "ground_pause"
	progress=clampf(drop_age/.33,0.,1.)
	var coast:=1.-pow(1.-progress,2.)
	var yaw:=_flight_yaw(time-drop_age,1.)+1.15*coast
	yaw=lerp_angle(yaw,0.,smoothstep(.33,.93,drop_age))
	_pose(time,world_scale,yaw,0.,0.,drop_age,trail)

# Integral of a smooth speed change. Match the sharp release and long
# deceleration without depending on frame count or a previous playback seek.
static func _ramp(t:float,start:float,finish:float)->float:
	var u:=clampf((t-start)/(finish-start),0.,1.)
	return (finish-start)*u*u*u*(1.-u*.5)+maxf(t-finish,0.)

static func ring_yaw(heading:float,wind:float,age:float)->float:
	var align:=wrapf(heading,-PI/8.,PI/8.) # equivalent spokes of the captured ring
	var counter:=(align-.184*TAU)*smoothstep(0.,1.,wind)
	var whip:=2.88*(_ramp(age,0.,.046)-_ramp(age,.317,.577))
	var slow:=.51*(_ramp(age,.32,.57)-_ramp(age,1.08,1.40))
	return counter+TAU*(whip+slow)

func ring(time:float,world_scale:float,heading:float,winding:bool,amount:float,total:float)->void:
	mode="ring_tell" if winding else "ring_recovery"
	progress=clampf(amount if winding else amount/maxf(.001,total),0.,1.)
	var wind:=progress if winding else 1.
	var age:=0. if winding else progress*1.4
	_pose(time,world_scale,ring_yaw(heading,wind,age),0.,0.,1.,Vector3.ZERO,wind,age)

func _pose(time:float,world_scale:float,yaw:float,load_amount:float,lift:float,land_age:=1.,trail:=Vector3.ZERO,wind:=0.,age:=0.)->void:
	_yaw=yaw
	var scale_factor:=maxf(.01,world_scale)
	var spin:=Quaternion(Vector3.UP,yaw)
	var gather:=sin(PI*load_amount)
	var landing:=(load_amount-1.)*1.05 if load_amount>0. else land_age
	var rise:=0. if load_amount>0. else lift
	var planted:=1.-smoothstep(0.,.67,lift)
	var bob:=.069*sin(time*2.244)+.04*sin(time*.748)
	var height:=lerpf(_support*scale_factor+.015,maxf(1.23,1.19*scale_factor)+bob+.22*gather,1.-planted)
	var fold:=smoothstep(-.34,0.,landing)*(1.-smoothstep(.14,.97,rise))
	var attitude:=spin*Quaternion(Vector3.RIGHT,-PI*.5*fold)*Quaternion(Vector3.BACK,lerpf(2.26726,1.76,fold))
	_position_piece(seed,Vector3.UP*height/scale_factor,attitude,SEED_SIZE)
	var strike:=smoothstep(.53,.905,wind)*(1.-smoothstep(.48,.96,age))
	spread=strike
	var lag:=trail.limit_length(.75)*(1.-smoothstep(0.,.33,land_age))
	for i in 2:
		var stagger:=float(i)*.055
		var side:=1. if i==0 else -1.
		var extend:=smoothstep(-.18+stagger,.36+stagger,landing)*(1.-smoothstep(0.,.59+stagger,rise))
		var open:=smoothstep(-.26+stagger,.18+stagger,landing)*(1.-smoothstep(.12,.8+stagger,rise))
		var cant:=-side*(.34+.12*gather+.032*sin(time*1.496))
		var hinge:=Quaternion(Vector3.RIGHT,lerpf(cant,-PI*.5,open))
		var delay:=float(i)*.036
		var turn:=smoothstep(delay,.624+delay,wind)*(1.-smoothstep(.82+delay,1.32+delay,age))
		# Roll about the tip-to-tip axis before spinning. The concave side faces out.
		var roll:=Quaternion(Vector3.BACK,-EDGE_ANGLE*turn)*Quaternion(Vector3.UP,side*(PI*turn-.18*open*(1.-turn)))
		var size0:=scale_factor*1.08
		var width:=lerpf(size0,lerpf(.84,WIDTH[i],strike),extend)
		var length:=lerpf(size0,lerpf(.94,LENGTH[i],strike),extend)
		var stretch:=Basis.from_scale(Vector3(width,length,lerpf(size0,.92,extend)))
		var center:=Vector3(side*.234*width,0.,0.)
		var orbit:=lerpf(.85+.285*turn,RADIUS[i]-center.x*side*cos(EDGE_ANGLE),strike)
		var anchor:=Vector3(side*orbit,0.,-center.x*sin(EDGE_ANGLE)*strike)
		var radial:=(.359-.048*gather+.015*sin(time*2.244))*scale_factor/.73
		var offset:=Vector3(side*radial,0.,0.).lerp(anchor,extend)-hinge*roll*center*extend
		var blade_height:=height+.275*extend+.14*sin(PI*turn)-.17*strike
		blade_height+=maxf(0.,1.23*maxf(1.,scale_factor)-height)*(1.-smoothstep(0.,.36+stagger,land_age))
		var frame:=Basis(spin*hinge*roll)*stretch
		var pos:=spin*offset+Vector3.UP*blade_height-frame*Vector3(MIDPOINT[i])+lag
		shells[i].transform=Transform3D((frame*UPRIGHT[i]).scaled(Vector3.ONE/scale_factor),pos/scale_factor)
	_update_tendrils(time,lerpf(.035,.014,strike),.13+.21*gather+.75*strike,scale_factor)

func live_pose(time:float,travel:Vector3,world_scale:float,winding:bool,grounded_now:bool,cue:Dictionary,delta:float,hit:bool)->void:
	if not loaded:return
	seed_material.set_shader_parameter("hit_flash",1. if hit else 0.)
	shell_material.albedo_color=Color(1.10,.96,.75) if hit else SHELL_TONE
	var kind:String=cue.get("mode","")
	var remaining:float=cue.get("remaining",0.)
	var total:float=cue.get("total",.85 if kind=="husk_ring" else 1.05)
	var fraction:=1.-clampf(remaining/maxf(.001,total),0.,1.)
	var heading:=float(cue.get("husk_heading",0.))
	if grounded_now:
		_lift=0.
		if winding and kind=="husk_ring":ring(time,world_scale,heading,true,fraction,total)
		elif kind=="husk_ring_recover":ring(time,world_scale,heading,false,float(cue.get("elapsed",0.)),total)
		elif kind=="husk_drop_recover":
			var lag:Vector3=Vector3(cue.get("husk_origin",Vector3.ZERO))-Vector3(cue.get("husk_point",Vector3.ZERO))
			grounded(time,world_scale,lag,float(cue.get("elapsed",1.)))
		else:grounded(time,world_scale)
	else:
		if _last_grounded:
			_lift=0.
			_takeoff=_yaw
		_lift=minf(1.,_lift+delta/LIFT_SECONDS)
		hover(time,travel,world_scale,fraction if winding and kind=="husk_drop" else 0.,_lift,_takeoff)
		if winding and kind=="husk_drop":mode="drop_tell"
	_last_grounded=grounded_now

func static_pose(w:float,r:float,time:float,grounded_now:bool,action:String)->void:
	if action=="husk_ring":ring(time,1.,0.,w>0.,w if w>0. else (1.-r)*1.4,1.4)
	elif grounded_now:grounded(time,1.)
	else:hover(time,Vector3.ZERO,1.,w)

# Fixed topology. Share each cross-section between segments, and stream only
# positions into one local, unshaded surface. No rebuilt triangles per frame.
func _prepare_strands()->void:
	_vertices.resize(2*(SEGMENTS+1)*SIDES)
	_curve.resize(SEGMENTS+1)
	for i in 2:
		for j in SEGMENTS:
			var offset:=(i*(SEGMENTS+1)+j)*SIDES
			for k in SIDES:
				var a:=offset+k
				var b:=offset+(k+1)%SIDES
				_indices.append_array(PackedInt32Array([a,b,b+SIDES,a,b+SIDES,a+SIDES]))
	strands.custom_aabb=AABB(Vector3(-4,-2,-4),Vector3(8,7,8))

func _update_tendrils(time:float,bow:float,tension:float,world_scale:float)->void:
	seed_material.set_shader_parameter("tension",tension)
	starts.clear()
	ends.clear()
	if not tendrils.visible:
		if strands.get_surface_count()>0:strands.clear_surfaces()
		return
	var plane:=seed.basis.z.normalized()
	var width:=.018*float(_style.get("width",1.))/world_scale
	for i in 2:
		var a:=seed.transform*seed_sockets[i].position
		var b:=shells[i].transform*shell_sockets[i].position
		starts.append(a)
		ends.append(b)
		var side:=(b-a).cross(plane).normalized()
		for j in SEGMENTS+1:
			var f:=float(j)/SEGMENTS
			var wav:=sin(f*PI)*bow/world_scale
			_curve[j]=a.lerp(b,f)+side*wav*sin(time*4.+i*PI+f*4.)+Vector3.UP*wav*.44
		for j in SEGMENTS+1:
			var axis:=(_curve[mini(SEGMENTS,j+1)]-_curve[maxi(0,j-1)]).normalized()
			var normal:=axis.cross(plane).normalized()
			if normal.is_zero_approx():normal=axis.cross(seed.basis.x).normalized()
			var radius:=width*(.7+.2*sin(PI*j/SEGMENTS))
			for k in SIDES:
				_vertices[(i*(SEGMENTS+1)+j)*SIDES+k]=_curve[j]+normal.rotated(axis,TAU*k/SIDES)*radius
	if strands.get_surface_count()==0:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=_vertices
		arrays[Mesh.ARRAY_INDEX]=_indices
		strands.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		strands.surface_set_material(0,tendril_material)
	else:
		strands.surface_update_vertex_region(0,0,_vertices.to_byte_array())
