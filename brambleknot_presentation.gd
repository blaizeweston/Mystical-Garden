extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## One compatible skinned-by-morph surface. All live position, turn and
## recovery inputs come from accepted world motion, never this visual.
const ART="res://assets/enemies/brambleknot_presentation/brambleknot_review.glb"
const SUPPORT="res://assets/enemies/brambleknot_presentation/brambleknot_support.json"
const RADIUS:=.48
const MORPHS:=["Tighten","Brake","Unwind","Bow"]
const BARK:=Color(.84,.80,.72)
static var _base:=PackedVector3Array()
static var _deltas:Array[PackedVector3Array]=[]
var body:MeshInstance3D
var surface:BaseMaterial3D
var indices:=PackedInt32Array()
var orientation:=Quaternion.IDENTITY
var roll_phase:=0.
var mode:="idle"
var weights:=Vector4.ZERO
var grounded_height:=0.
var loaded:=false
var _load_start:=Quaternion.IDENTITY

func _ready()->void:
	var imported:Node3D=Sources.scene(ART).instantiate()
	add_child(imported)
	body=imported.find_children("*","MeshInstance3D",true,false)[0]
	body.name="BrambleBody"
	surface=body.get_active_material(0).duplicate()
	surface.albedo_color=BARK
	body.material_override=surface
	var mesh:ArrayMesh=body.mesh
	for name in MORPHS:
		var index:=-1
		for i in mesh.get_blend_shape_count():
			if str(mesh.get_blend_shape_name(i))==name:index=i;break
		assert(index>=0,"Missing compatible Brambleknot morph "+name)
		indices.append(index)
	_load_support()
	loaded=true
	sample("idle",Vector4.ZERO,Quaternion.IDENTITY)

static func _vec(values:Array)->Vector3:return Vector3(float(values[0]),float(values[1]),float(values[2]))

static func _load_support()->void:
	if not _base.is_empty():return
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SUPPORT))
	assert(data.morphs==MORPHS and is_equal_approx(float(data.radius),RADIUS))
	for _i in 4:_deltas.append(PackedVector3Array())
	for point:Array in data.samples:
		_base.append(_vec(point[0]))
		for i in 4:_deltas[i].append(_vec(point[i+1]))

## Sample the same mesh for any pose; never allocate or substitute a body.
## The baked extremal support points keep odd hooks close to the ground
## while turning and widening, without a collision shape or all-vertex scan.
func sample(next_mode:String,morph:Vector4,turn:Quaternion,rise:=0.)->void:
	if not loaded:return
	mode=next_mode;weights=morph;orientation=turn.normalized()
	var active:=PackedInt32Array()
	for i in 4:
		if not is_equal_approx(body.get_blend_shape_value(indices[i]),morph[i]):body.set_blend_shape_value(indices[i],morph[i])
		if absf(morph[i])>.0001:active.append(i)
	var up_local:=orientation.inverse()*Vector3.UP
	var low:=INF
	for i in _base.size():
		var p:=_base[i]
		for index in active:p+=_deltas[index][i]*morph[index]
		low=minf(low,p.dot(up_local))
	grounded_height=-low
	position=Vector3.UP*(grounded_height+maxf(0.,rise))
	quaternion=orientation

func static_pose(wind:float,brake:float,angle:float)->void:
	roll_phase=angle
	sample("brake" if brake>0. else "load" if wind>0. else "idle",Vector4(wind*(1.-brake),brake,0,0),Quaternion(Vector3.RIGHT,angle))

func live_pose(winding:bool,cue:Dictionary,rendered:Vector3,motion:Vector3,body_scale:float,recovering:bool,brace:float,hit:bool)->void:
	if not loaded:return
	surface.albedo_color=Color(1.25,1.15,.99) if hit else BARK
	var radius:=RADIUS*maxf(.01,body_scale)
	var phase:String=cue.get("mode","")
	if winding:
		if mode!="load":_load_start=orientation
		var progress:=1.-clampf(float(cue.get("remaining",0.))/maxf(.001,float(cue.get("total",.75))),0.,1.) if phase=="bramble_roll" else brace
		var tighten:=smoothstep(0.,.85,progress)
		# Tighten into a repeatable winding pose before the captured roll.
		var q:=_load_start.slerp(Quaternion.IDENTITY,smoothstep(0.,.84,progress))
		sample("load",Vector4(tighten if phase=="bramble_roll" else tighten*.4,0,0,0),q)
	elif phase in ["bramble_travel","bramble_brake"] and cue.has("origin") and cue.has("point"):
		var origin:Vector3=cue.origin
		var point:Vector3=cue.point
		var heading:Vector3=Vector3(cue.target)-origin;heading.y=0.;heading=heading.normalized()
		if heading.is_zero_approx():heading=Vector3.BACK
		var accepted:=maxf(0.,(point-origin).dot(heading))
		var travel:=clampf((rendered-origin).dot(heading),0.,accepted)
		roll_phase=travel/radius
		var q:=Quaternion(Vector3.UP.cross(heading),roll_phase)
		if phase=="bramble_brake":
			var remaining:float=cue.get("remaining",0.)
			var age:=float(cue.get("total",remaining))-remaining
			var opening:=smoothstep(0.,.18,age)*smoothstep(0.,.24,remaining)
			sample("brake",Vector4(0,opening,0,0),q)
		else:
			sample("roll",Vector4(1.-smoothstep(0.,.42,travel),0,0,0),q)
	elif recovering:
		# Legacy/cancelled practice cues retain the stationary opening.
		sample("brake",Vector4(0,1.,0,0),orientation)
	else:
		var travel:=Vector3(motion.x,0,motion.z)
		var distance:=travel.length()
		var q:=orientation
		if distance>.0001:
			roll_phase+=distance/radius
			q=Quaternion(Vector3.UP.cross(travel.normalized()),distance/radius)*q
		sample("free_roll" if distance>.0001 else "idle",Vector4.ZERO,q)
