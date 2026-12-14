extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## One morph body with a fitted outer weave. All live position, turn and
## recovery inputs come from accepted world motion, never this visual.
const ART="res://assets/enemies/brambleknot_presentation/brambleknot_review.glb"
const SUPPORT="res://assets/enemies/brambleknot_presentation/brambleknot_support.json"
const CANES="res://assets/enemies/brambleknot_presentation/canes.glb"
const FPS:=30.
const STUDY_DISTANCE:=3.6
const STUDY_SIZE:=.73
const BRAKE_FRAME:=40.5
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
var weave:Node3D
var canes:MeshInstance3D
var _clip:AnimationPlayer
var _marker:Node3D
var _frame:=-1.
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
	weave=Sources.scene(CANES).instantiate()
	add_child(weave)
	_marker=weave.get_node("KnotPose")
	canes=weave.get_node("Twine/Skeleton3D/BrambleCanes")
	canes.custom_aabb=AABB(Vector3(-1.4,-.2,-1.35),Vector3(2.8,2.6,2.7))
	var bark:BaseMaterial3D=canes.get_active_material(0).duplicate()
	bark.vertex_color_use_as_albedo=true
	bark.cull_mode=BaseMaterial3D.CULL_DISABLED
	bark.albedo_color=Color(.844,.81,.824)
	canes.material_override=bark
	_clip=weave.get_node("AnimationPlayer")
	_clip.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_clip.play("Scene")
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
func _set_body(next_mode:String,morph:Vector4,turn:Quaternion,rise:=0.,stretch:=Vector3.ONE)->void:
	if not loaded:return
	mode=next_mode;weights=morph;orientation=turn.normalized()
	var active:=PackedInt32Array()
	for i in 4:
		if not is_equal_approx(body.get_blend_shape_value(indices[i]),morph[i]):body.set_blend_shape_value(indices[i],morph[i])
		if absf(morph[i])>.0001:active.append(i)
	var up_local:=(orientation.inverse()*Vector3.UP)*stretch
	var low:=INF
	for i in _base.size():
		var p:=_base[i]
		for index in active:p+=_deltas[index][i]*morph[index]
		low=minf(low,p.dot(up_local))
	grounded_height=-low
	position=Vector3.UP*(grounded_height+maxf(0.,rise))
	quaternion=orientation
	body.transform=Transform3D(Basis.from_scale(stretch),Vector3.ZERO)

# The clip has no travel. Folded vines rotate with the body at rest and
# during locomotion, without evaluating the skeleton on each walking frame.
func _seek(frame:float)->void:
	if frame==_frame:return
	_frame=frame
	_clip.seek(frame/FPS,true,true)

func sample(next_mode:String,morph:Vector4,turn:Quaternion,rise:=0.)->void:
	if not loaded:return
	_set_body(next_mode,morph,turn,rise)
	_seek(0.)
	var fold:=1.-.16*morph.x
	weave.transform=Transform3D(Basis.from_scale(Vector3.ONE*fold),-_marker.position*fold)

# Both Workbench sizes and the net use the baked body marker. Rise is
# already in the marker and vines. The exhibit supplies horizontal travel.
func study(frame:float,next_mode:String,morph:Vector4,rise:=0.)->void:
	_seek(frame)
	_set_body(next_mode,morph,_marker.quaternion,rise,_marker.scale)
	position=_marker.position
	grounded_height=position.y-rise
	weave.transform=transform.affine_inverse()

# Match the hooks to the accepted heading even if terrain cut the roll
# short. Keep the planted tips in the floor's frame while the heart rocks.
func _catch(heading:Vector3,turn:Quaternion,age:float,remaining:float)->void:
	var span:=age+remaining
	var rate:=clampf(span/1.55,.001,1.)
	var seconds:=age/rate
	if remaining<.5*rate:
		seconds=1.55-remaining/rate
	elif age>.3*rate:
		seconds=lerpf(.3,1.05,(age-.3*rate)/maxf(.001,span-.8*rate))
	_seek(minf(86.,BRAKE_FRAME+seconds*FPS))
	var opening:=smoothstep(0.,.18,age)*smoothstep(0.,.24,remaining)
	var axis:=Vector3.UP.cross(heading)
	var kick:=_marker.quaternion*Quaternion(Vector3.RIGHT,-STUDY_DISTANCE/(RADIUS*STUDY_SIZE))
	var rock:=Quaternion(axis,2.*atan2(kick.x,kick.w))
	_set_body("brake",Vector4(0,opening,0,0),rock*turn,0.,_marker.scale)
	position+=heading*_marker.position.z
	weave.transform=transform.affine_inverse()*Transform3D(Basis.looking_at(-heading),Vector3.ZERO)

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
			_catch(heading,q,maxf(age,0.),maxf(remaining,0.))
		else:
			var fold:=1.-smoothstep(0.,.42,travel)
			_set_body("roll",Vector4(fold,0,0,0),q)
			# The final turn begins peeling the hooks before the normal stop.
			_seek(22.5+18.*clampf(travel/STUDY_DISTANCE,0.,1.))
			var aligned:=Basis.looking_at(-heading)
			var correction:=q*aligned.get_rotation_quaternion()*_marker.quaternion.inverse()
			var twist:=correction.slerp(aligned.get_rotation_quaternion(),smoothstep(33.,40.,_frame))
			weave.transform=transform.affine_inverse()*Transform3D(Basis(twist),position-Basis(twist)*_marker.position)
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
