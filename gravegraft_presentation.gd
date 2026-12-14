extends Node3D
## Playback only. A captured target and the host recovery flag drive the pose.
## No corpse lookup, health test or release request originates in this rig.
const SOURCE = preload("res://assets/enemies/gravegraft_presentation/pallveil.glb")
const SKIN = preload("res://assets/shaders/gravegraft.gdshader")
const Catalog = preload("res://enemy_catalog.gd")
const KIND := 15
static var meshes := {}
static var frames := PackedFloat32Array()
static var tips := PackedVector3Array()
static var scales := PackedVector3Array()
var skin := ShaderMaterial.new()
var bloom: MeshInstance3D
var shelves: MeshInstance3D
var socket := Node3D.new()
var pending := ""
var released := -1
var duration := 0.
var pose := 1.

static func windup() -> float:
	return float(Catalog.get_kind(KIND).windup) * .001

static func recovery() -> float:
	return float(Catalog.get_kind(KIND).recovery) * .001

static func _load_surfaces() -> void:
	if not meshes.is_empty():return
	var source := SOURCE.instantiate()
	for part in source.get_children():
		if part is MeshInstance3D:meshes[part.name] = part.mesh
	var extras: Dictionary = source.get_node("TetherBloom").get_meta("extras")
	for i in extras.size():
		# The exported socket and compression are sampled with each morph.
		var row: Array = extras["pose_%02d" % i]
		frames.append(row[0])
		tips.append(Vector3(row[1],row[2],row[3]))
		scales.append(Vector3(row[4],row[5],row[6]))
	source.free()

func _piece(label: String, parent: Node3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = meshes[label]
	part.material_override = skin
	parent.add_child(part)
	return part

func install(model: Node3D) -> void:
	_load_surfaces()
	skin.shader = SKIN
	name = "FungalBody"
	model.add_child(self)
	_piece("EnemyCore",self).name = "FungalLobes"
	shelves = _piece("Shelves",self)
	# The arch already contains the sampled compression. Keep its pivot
	# on the floor so the tip and draping threads never double-transform.
	bloom = _piece("TetherBloom",model)
	bloom.custom_aabb = AABB(Vector3(-1.,0.,-.85),Vector3(2.,2.15,3.))
	socket.name = "TetherOrigin"
	bloom.add_child(socket)
	sample("",0.,-1.,0.)

func _frame(frame: float) -> void:
	pose = clampf(frame,frames[0],frames[-1])
	var hi := clampi(frames.bsearch(pose),1,frames.size()-1)
	var weight := inverse_lerp(frames[hi-1],frames[hi],pose)
	scale = scales[hi-1].lerp(scales[hi],weight)
	socket.position = tips[hi-1].lerp(tips[hi],weight)
	shelves.set_blend_shape_value(0,clampf((1.-scale.y)/.524,0.,1.))
	for i in bloom.get_blend_shape_count():
		bloom.set_blend_shape_value(i,weight if i==hi-1 else 1.-weight if i==hi-2 else 0.)

func sample(action: String, draw: float, age: float, time: float, hit := false) -> void:
	var rest := 1. + 22. * (.5 - .5*cos(time * 2.))
	var frame := rest
	var light := 0.
	var wilt := 0.
	bloom.rotation.x = 0.
	if action=="rite":
		if age < 0.:
			frame = lerpf(25.,66.,draw)
			light = smoothstep(0.,.49,draw) * (.8 + .2*cos(draw*TAU*3.))
		else:
			var phase := clampf(age/recovery(),0.,1.)
			frame = lerpf(66.,150.,phase)
			light = 1.-smoothstep(0.,.15,age)
			wilt = smoothstep(0.,.45,age) * (1.-smoothstep(.44,1.,phase))
	elif action=="lash":
		# The short self-centered fallback has no outgoing revival thread.
		var tension := draw if age<0. else 1.-smoothstep(0.,.42,age)
		frame = lerpf(rest,46.,tension)
		bloom.rotation.x = -.34*tension if age<0. else .61*sin(PI*clampf(age/.42,0.,1.))
	_frame(frame)
	skin.set_shader_parameter("flash",float(hit))
	skin.set_shader_parameter("charge",light)
	skin.set_shader_parameter("spent",wilt)

func live(cue: Dictionary, recovering: bool, now: int, hit: bool) -> void:
	var action := ""
	var draw := 0.
	var age := -1.
	if not cue.is_empty():
		action = "rite" if cue.get("mode","")=="chant" else "lash"
		var remaining := float(cue.get("remaining",0.))
		if pending!=action or released>=0:duration = windup()
		duration = maxf(duration,remaining)
		draw = 1.-clampf(remaining/duration,0.,1.)
		pending = action
		released = -1
	elif recovering and pending!="":
		if released<0:released = now
		age = maxf(0.,float(now-released)*.001)
		action = pending
	else:
		# Interrupted casts and newly observed recoveries have no local release.
		pending = ""
		released = -1
	sample(action,draw,age,float(now)*.001,hit)

static func strand_origin(stage: Node3D, event: Dictionary, fallback: Vector3) -> Vector3:
	var slot := int(event.get("actor",-1))
	if slot<0 or slot>=stage.scout_models.size():return fallback
	var actor: Dictionary = stage.scout_models[slot]
	if int(actor.get("kind",-1))!=KIND or not actor.get("botanical",false):return fallback
	var model: Node3D = actor.model
	if not model.is_visible_in_tree():return fallback
	var rig: Node3D = model.get_node("FungalBody")
	if rig.pending!="rite" or rig.released>=0:return fallback
	return rig.socket.global_position-stage.WILD_OFFSET
