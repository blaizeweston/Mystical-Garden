extends Node3D
## Devil's Purse. The roster owns carrying. A local transition can animate
## the pickup, but never create a trophy or replay one after joining mid-chase.
const SOURCE = preload("res://assets/enemies/hookthief_presentation/devils_purse.glb")
const SKIN = preload("res://assets/shaders/hookthief.gdshader")
const Catalog = preload("res://enemy_catalog.gd")
const WALK_START := 14
const STRIDE := .975
const GRAB_SECONDS := .68
const HOLD := Vector3(0.,.30,-.105)
static var meshes := {}
static var frames := PackedFloat32Array()
static var bodies: Array[Transform3D] = []
static var cargo := PackedVector3Array()
var skin := ShaderMaterial.new()
var roots: MeshInstance3D
var hooks: MeshInstance3D
var socket := Node3D.new()
var pending := ""
var released := -1
var previous_sample := -1
var distance := 0.
var reach := 1.072
var duration := 0.

static func _surfaces() -> void:
	if not meshes.is_empty():return
	var scene := SOURCE.instantiate()
	for node in scene.get_children():
		if node is MeshInstance3D:meshes[node.name] = node.mesh
	var poses: Dictionary = scene.get_node("WalkingRoots").get_meta("extras")
	for i in poses.size():
		var p: Array = poses["pose_%02d"%i]
		frames.append(p[0])
		var axes := Basis(Vector3(p[4],p[5],p[6]),Vector3(p[7],p[8],p[9]),Vector3(p[10],p[11],p[12]))
		bodies.append(Transform3D(axes,Vector3(p[1],p[2],p[3])))
		cargo.append(Vector3(p[13],p[14],p[15]))
	scene.free()

func _piece(label: String, parent: Node3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = meshes[label]
	piece.material_override = skin
	parent.add_child(piece)
	return piece

func install(model: Node3D) -> void:
	_surfaces()
	skin.shader = SKIN
	name = "LowBody"
	model.add_child(self)
	_piece("EnemyCore",self).name = "SeedCase"
	hooks = _piece("GrabClaw",self)
	hooks.position = Vector3(0.,-.027,.29)
	hooks.custom_aabb = AABB(Vector3(-.75,-.6,-.46),Vector3(1.5,1.65,2.8))
	# The foot poses already include lean. Their parent stays on the floor.
	roots = _piece("WalkingRoots",model)
	roots.custom_aabb = AABB(Vector3(-.82,0.,-1.),Vector3(1.64,.84,2.))
	socket.name = "CarrySocket"
	add_child(socket)
	_piece("Resin",socket)
	sample("",0.,-1.,false,0.)

static func _blend(mesh: MeshInstance3D, a: int, b: int, t: float) -> void:
	# Index zero is the undeformed mesh. Only update changed influences.
	for i in mesh.get_blend_shape_count():
		var w := 1.-t if i+1==a else t if i+1==b else 0.
		if not is_equal_approx(mesh.get_blend_shape_value(i),w):
			mesh.set_blend_shape_value(i,w)

func sample(action: String, draw: float, age: float, carrying: bool, time: float,
		stride := -1., target_distance := 1.072, hit := false) -> void:
	var frame := 25.
	var lift := 0.
	var adjust := 0.
	var tossed := false
	if action=="grab":
		if age<0.:
			frame = lerpf(25.,47.,draw)
		elif carrying:
			frame = minf(72.,47.+age*24.)
			tossed = frame<66.
		else:
			frame = lerpf(47.,25.,smoothstep(0.,.28,age))
		# Keep the stems folded in front when the drop lies under the pod.
		adjust = (maxf(.55,target_distance)-1.072)*smoothstep(38.,47.,frame)*(1.-smoothstep(50.,57.,frame))
	elif action=="rake":
		if age<0.:
			frame = lerpf(101.,114.,draw)
			lift = -.46
		else:
			frame = minf(134.,114.+age*48.)
			lift = -.46*(1.-smoothstep(114.,120.,frame))
	elif carrying:
		frame = 72.
	# Frames 101 and 134 share the stowed/resting end of the walk.
	var hi := 1
	while hi<WALK_START-1 and frames[hi]<frame:hi+=1
	var lo := hi-1
	var mix_weight := inverse_lerp(101. if hi==10 else frames[lo],frames[hi],frame)
	# The host can start the chase while the hooks are still tossing the
	# trophy. Keep the feet on their distance cycle under the upper pose.
	if stride>=0.:
		var wheel := fposmod(stride,1.)*9.
		var step := floori(wheel)
		var next := WALK_START+(step+1)%9
		transform = bodies[WALK_START+step].interpolate_with(bodies[next],wheel-step)
		_blend(roots,WALK_START+step,next,wheel-step)
	else:
		_blend(roots,lo,hi,mix_weight)
	if action!="" or stride<0.:
		transform = bodies[lo].interpolate_with(bodies[hi],mix_weight)
		if action=="":position.y+=.007*sin(time*4.)
	_blend(hooks,lo,hi,mix_weight)
	hooks.rotation.x = lift
	socket.visible = carrying
	socket.position = HOLD
	if tossed:
		var point := cargo[lo].lerp(cargo[hi],mix_weight)
		point.z+=adjust
		socket.position = transform.affine_inverse()*point
	socket.rotation.x = TAU*smoothstep(50.,65.,frame) if tossed else 0.
	skin.set_shader_parameter("reach_offset",adjust)
	skin.set_shader_parameter("flash",float(hit))

func live(cue: Dictionary, winding: bool, recovering: bool, carrying: bool,
		at: Vector3, travel: Vector3, size: float, now: int, hit: bool) -> void:
	var age := -1.
	var draw := 0.
	var stride := -1.
	# An already loaded actor seen after a visibility gap enters the carry pose.
	if previous_sample<0 or now<previous_sample or now-previous_sample>300:
		pending = ""
		released = -1
	previous_sample = now
	if winding:
		var action := "grab" if cue.get("mode","")=="trophy_grab" else "rake"
		var seconds := GRAB_SECONDS if action=="grab" else float(Catalog.get_kind(16).windup)*.001
		var remaining := float(cue.get("remaining",seconds))
		if pending!=action or released>=0:duration = seconds
		duration = maxf(duration,remaining)
		draw = clampf(1.-remaining/duration,0.,1.)
		var dir: Vector3 = cue.get("target",cue.get("to",at))-at
		dir.y = 0.
		if dir.length_squared()>.0001:get_parent().rotation.y = atan2(dir.x,dir.z)
		reach = dir.length()/size
		pending = action
		released = -1
	elif pending!="":
		if released<0:released = now
		age = float(now-released)*.001
		if pending=="grab":
			if age>=(.80 if carrying else .28) or (socket.visible and not carrying):pending = ""
		elif not recovering or age>=.42:
			pending = ""
	if not winding and (pending=="" or pending=="grab") and travel.length_squared()>.000002:
		distance = fposmod(distance+travel.length()/size,STRIDE)
		stride = distance/STRIDE
	sample(pending,draw,age,carrying,float(now)*.001,stride,reach,hit)
