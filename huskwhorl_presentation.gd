extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## The three rigid meshes are purely presentation. Their placement is
## sampled from admitted flight, the captured warning and actual recovery.
const ART="res://assets/enemies/huskwhorl_presentation/huskwhorl_review.glb"
const CALIBRATION="res://assets/enemies/huskwhorl_presentation/huskwhorl_calibration.json"
const SEAM_SHADER=preload("res://assets/shaders/huskwhorl_seed.gdshader")
const SEED_PITCH:=1.22
const SEED_SIZE:=1.08
const TEAL:=Color("#79dfce")
const SHELL_TONE:=Color(.78,.70,.60)
const SEGMENTS:=10
const SIDES:=5
static var _ring:Array=[]
static var _seed_support:=0.
var seed:MeshInstance3D
var shells:Array[MeshInstance3D]=[]
var seed_sockets:Array[Node3D]=[]
var shell_sockets:Array[Node3D]=[]
var rests:Array[Vector3]=[]
var seed_material:ShaderMaterial
var shell_material:BaseMaterial3D
var tendril_material:StandardMaterial3D
var tendrils:MeshInstance3D
var strands:ImmediateMesh
var starts:Array[Vector3]=[]
var ends:Array[Vector3]=[]
var mode:="hover"
var progress:=0.
var spread:=0.
var loaded:=false
var _style:Dictionary={}
var _last_grounded:=false
var _lift:=1.

func _ready()->void:
	var imported:Node3D=Sources.scene(ART).instantiate()
	add_child(imported)
	seed=imported.find_child("Seed",true,false)
	seed.name="HuskwhorlSeed"
	for suffix in ["A","B"]:
		var shell:MeshInstance3D=imported.find_child("Shell"+suffix,true,false)
		shells.append(shell);rests.append(shell.position)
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
	if _ring.is_empty():
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CALIBRATION))
		_ring=data.ring
		var q:=Quaternion(Vector3.RIGHT,SEED_PITCH)
		var vertices:PackedVector3Array=seed.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in vertices:_seed_support=maxf(_seed_support,-(q*v).y)
	strands=ImmediateMesh.new()
	tendril_material=StandardMaterial3D.new()
	tendril_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tendril_material.albedo_color=TEAL
	tendril_material.emission_enabled=true;tendril_material.emission=TEAL;tendril_material.emission_energy_multiplier=.35
	tendrils=MeshInstance3D.new();tendrils.name="AttachedTealTendrils";tendrils.mesh=strands
	tendrils.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tendrils)
	loaded=true
	hover(0.,Vector3.ZERO,1.)

static func _v3(data:Array)->Vector3:return Vector3(float(data[0]),float(data[1]),float(data[2]))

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

func _ground_seed(world_scale:float,yaw:float)->void:
	_position_piece(seed,Vector3.UP*(_seed_support*SEED_SIZE+.035/maxf(.01,world_scale)),
		Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,SEED_PITCH),SEED_SIZE)

func hover(time:float,travel:Vector3,world_scale:float,load_amount:=0.,lift:=1.)->void:
	mode="drop_tell" if load_amount>0. else "hover"
	progress=load_amount;spread=0.
	var scale_factor:=maxf(.01,world_scale)
	var motion:=Vector3(travel.x,0,travel.z)
	var bank:=Quaternion.IDENTITY
	if motion.length()>.0001:bank=Quaternion(Vector3.UP.cross(motion.normalized()),clampf(motion.length()*1.8,0.,.13))
	var hover_height:=maxf(1.23,.84+scale_factor*.44)+.085*sin(time*3.6)
	# A compact upward gather before the real instantaneous ground release.
	# Never visually leave the current xz or sink into the water during windup.
	hover_height+=.22*sin(load_amount*PI)-.12*smoothstep(.7,1.,load_amount)
	var minimum:=_seed_support*SEED_SIZE*scale_factor+.035
	var hub:=Vector3.UP*(lerpf(minimum,hover_height,lift)/scale_factor)
	_position_piece(seed,hub,bank*Quaternion(Vector3.UP,.22*sin(time*1.5))*Quaternion(Vector3.RIGHT,SEED_PITCH),SEED_SIZE)
	for i in 2:
		var orbit:=time*1.42+(.14 if i==1 else -.14)+.18*sin(time*2.3+i*PI)
		var turn:=Quaternion(Vector3.UP,orbit)*Quaternion(Vector3.RIGHT,1.12+.16*sin(time*2.1+i*PI))
		var stagger:=.13 if i==1 else -.065
		var offset:=turn*rests[i]*lerpf(1.03,.87,load_amount)+Vector3.UP*(stagger/scale_factor)
		_position_piece(shells[i],hub+bank*offset,bank*turn,1.0)
	_update_tendrils(time,.23*(1.-.55*load_amount),load_amount*.30,scale_factor)

func grounded(time:float,world_scale:float,trail:Vector3=Vector3.ZERO,drop_age:=1.)->void:
	mode="drop_land" if drop_age<.33 else "ground_pause"
	progress=clampf(drop_age/.33,0.,1.);spread=.86
	var scale_factor:=maxf(.01,world_scale)
	_ground_seed(scale_factor,.06*sin(time*2.0))
	var settle:=1.-smoothstep(0.,.33,drop_age)
	var lag:=trail.limit_length(.75)*settle
	for i in 2:
		var yaw:=time*.26
		var q:=Quaternion(Vector3.UP,yaw)
		var at:=_v3(_ring[i].position)
		at.x*=spread;at.z*=spread
		at.y+=.10+settle*(.47 if i==0 else .73)
		at=q*at+lag
		_position_piece(shells[i],at/scale_factor,q*Quaternion(Vector3.RIGHT,PI*.5-.12*settle),
			float(_ring[i].scale)*spread/scale_factor)
	_update_tendrils(time,.10+settle*.12,.45,scale_factor)

## The two rigid crescents spin only inside the continuous part of the
## real eight-spot band at full extension. Their independent pivots are
## fitted against the actual source triangles, not an extra gameplay ring.
func ring(time:float,world_scale:float,heading:float,winding:bool,amount:float,total:float)->void:
	mode="ring_tell" if winding else "ring_recovery"
	progress=clampf(amount if winding else amount/maxf(.001,total),0.,1.)
	var scale_factor:=maxf(.01,world_scale)
	_ground_seed(scale_factor,heading)
	var extended:float
	var yaw:float
	if winding:
		extended=lerpf(.86,1.,smoothstep(0.,.78,amount))
		yaw=heading+.72*amount
	else:
		var age:=maxf(0.,amount)
		# A sharp low cutting spin from the accepted event, then decelerate
		# during the real recovery. No separate damage or contact timing.
		var fast:=minf(age/.42,1.)
		var settle:=clampf((age-.42)/maxf(.01,total-.42),0.,1.)
		yaw=heading+.72+TAU*1.15*fast+TAU*.42*(1.-pow(1.-settle,3.))
		extended=lerpf(1.,.86,smoothstep(.42,maxf(.43,total*.85),age))
	spread=extended
	var q:=Quaternion(Vector3.UP,yaw)
	for i in 2:
		var at:=_v3(_ring[i].position);at.x*=extended;at.z*=extended
		at.y+=.10*(1.-smoothstep(.86,1.,extended))
		_position_piece(shells[i],q*at/scale_factor,q*Quaternion(Vector3.RIGHT,PI*.5),float(_ring[i].scale)*extended/scale_factor)
	_update_tendrils(time,lerpf(.095,.018,smoothstep(.86,1.,extended)),smoothstep(.86,1.,extended),scale_factor)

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
		if _last_grounded:_lift=0.
		_lift=minf(1.,_lift+delta/.19)
		hover(time,travel,world_scale,fraction if winding and kind=="husk_drop" else 0.,smoothstep(0.,1.,_lift))
		if winding and kind=="husk_drop":mode="drop_tell"
	_last_grounded=grounded_now

func static_pose(w:float,r:float,time:float,grounded_now:bool,action:String)->void:
	if action=="husk_ring":ring(time,1.,0.,w>0.,w if w>0. else (1.-r)*1.4,1.4)
	elif grounded_now:grounded(time,1.)
	else:hover(time,Vector3.ZERO,1.,w)

func _update_tendrils(time:float,bow:float,tension:float,world_scale:float)->void:
	seed_material.set_shader_parameter("tension",tension)
	strands.clear_surfaces();starts.clear();ends.clear()
	if not tendrils.visible:return
	strands.surface_begin(Mesh.PRIMITIVE_TRIANGLES,tendril_material)
	for i in 2:
		var a:=to_local(seed_sockets[i].global_position)
		var b:=to_local(shell_sockets[i].global_position)
		starts.append(a);ends.append(b)
		var span:=b-a
		var side:=span.normalized().cross(Vector3.UP)
		if side.length_squared()<.0001:side=Vector3.RIGHT
		side=side.normalized()
		var points:=PackedVector3Array()
		for j in SEGMENTS+1:
			var f:=float(j)/SEGMENTS
			var wav:=sin(f*PI)*bow/world_scale
			points.append(a.lerp(b,f)+side*wav*sin(time*4.0+i*PI+f*4.)+Vector3.UP*wav*.44)
		var width:=.018*float(_style.get("width",1.))/world_scale
		for j in SEGMENTS:
			var start:Vector3=points[j];var end:Vector3=points[j+1]
			var axis:Vector3=(end-start).normalized()
			var normal:=axis.cross(Vector3.UP)
			if normal.length_squared()<.0001:normal=Vector3.RIGHT
			normal=normal.normalized()
			var near:=width*(.78+.22*sin(float(j)*PI/SEGMENTS))
			var far:=width*(.78+.22*sin(float(j+1)*PI/SEGMENTS))
			for side_index in SIDES:
				var x:=normal.rotated(axis,TAU*side_index/SIDES)
				var y:=normal.rotated(axis,TAU*(side_index+1)/SIDES)
				for v in [start+x*near,start+y*near,end+y*far,start+x*near,end+y*far,end+x*far]:strands.surface_add_vertex(v)
	strands.surface_end()
