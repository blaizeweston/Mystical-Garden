extends Node3D
## The emergence and lash are different commitments. Never infer the second
## from the first, or replay a release on first seeing an actor in recovery.
const SCENE = preload("res://assets/enemies/seamroot_presentation/copper_plum.glb")
const SKIN = preload("res://assets/shaders/seamroot.gdshader")
const Definitions = preload("res://mob_sim/definitions/definition_loader.gd")
const SECTOR := Vector2(2.8,2.35) # Authored pose dimensions, before encounter adjustments.
enum Pose { REST, BREAK, RISE, CURL, LOOSE, GATHER, TWINE, LIFT, CROWN, LEAN,
	START, CROSS, CENTER, PASS, END, RECOIL, UNWIND, FOLD }
const BREACH := [0.,.125,.42,.88,1.28]
const WIND := [0.,.28,.48,.80,.96,1.]
const SWING := [0.,.083,.125,.167,.25,.49,.79,1.17,1.45]
const Catalog = preload("res://enemy_catalog.gd")
var burrow := Definitions.shared().ability("seamroot_burrow")
var lash := Definitions.shared().ability("seamroot_root_arc")
var surface := ShaderMaterial.new()
var body: MeshInstance3D
var pending := false
var lashing := false
var released := -1
var held_heading := 0.
var landing := Vector3.ZERO
var fit := Vector2.ONE
var stride := 0.

func windup(arc: bool) -> float:
	return (lash.windup_ms if arc else float(Catalog.get_kind(13).windup)+burrow.windup_bonus_ms)*.001

func recovery_time(arc: bool) -> float:
	return (lash.recovery_ms if arc else float(Catalog.get_kind(13).recovery)+burrow.recovery_bonus_ms)*.001

func install(parent: Node3D) -> void:
	name = "RootBundle"
	parent.add_child(self)
	var source := SCENE.instantiate()
	add_child(source)
	body = source.get_node("SeamrootBody")
	surface.shader = SKIN
	body.material_override = surface
	body.custom_aabb = AABB(Vector3(-3.8,-.5,-1.4), Vector3(7.6,3.,5.2))

func _pose(first: int, times: Array, t: float, finish: int) -> void:
	var n := 1
	while n < times.size()-1 and times[n] < t:
		n += 1
	var weight := clampf(inverse_lerp(times[n-1],times[n],t),0.,1.)
	var a := first+n-1
	var b := finish if n==times.size()-1 else first+n
	for i in body.get_blend_shape_count():
		body.set_blend_shape_value(i,(1.-weight if i+1==a else 0.)+(weight if i+1==b else 0.))

func sample(arc: bool, draw: float, age: float, time: float, walking := 0., flash := false) -> void:
	var tension := 0.
	var sweep := 0.
	position.y = 0.
	if age >= 0.:
		if arc:
			_pose(Pose.START,SWING,age,Pose.REST)
			sweep = 1.-smoothstep(.25,.49,age)
			tension = 1.-smoothstep(.25,.79,age)
		else:
			_pose(Pose.BREAK,BREACH,age,Pose.REST)
			tension = .83*(1.-smoothstep(.125,.75,age))
	elif arc and draw>0.:
		_pose(Pose.GATHER,WIND,draw,Pose.START)
		tension = smoothstep(.04,.86,draw)
		sweep = smoothstep(.96,1.,draw)
	else:
		_pose(Pose.REST,[0.,1.],0.,Pose.REST)
		# Leave a low, targetable knot at the origin until the real relocation.
		position.y = -.30*smoothstep(.33,.89,draw)
		tension = .57*draw
	surface.set_shader_parameter("seconds",time)
	surface.set_shader_parameter("stride",stride)
	surface.set_shader_parameter("walking",walking)
	surface.set_shader_parameter("tension",tension)
	surface.set_shader_parameter("sweep",sweep)
	surface.set_shader_parameter("sector_fit",fit)
	surface.set_shader_parameter("flashing",1. if flash else 0.)

func live(cue: Dictionary, at: Vector3, recovery: bool, motion: Vector3, pace: float, now: int, flash: bool) -> void:
	var model: Node3D = get_parent()
	var draw := 0.
	var age := -1.
	if cue.has("seam_origin"):
		lashing = cue.has("seam_sector")
		var direction: Vector3 = cue.target-cue.seam_origin
		held_heading = atan2(direction.x,direction.z)
		landing = cue.seam_origin if lashing else cue.target
		draw = clampf(1.-float(cue.remaining)/maxf(.001,float(cue.get("total",windup(lashing)))),.001,1.)
		fit = Vector2.ONE
		if lashing:
			fit = Vector2(cue.seam_sector)/SECTOR
			fit.x /= model.global_basis.get_scale().x
		pending = true
		released = -1
	elif recovery:
		if pending and at.distance_to(landing)<.15:
			released = now
		pending = false
		if released>=0 and now>=released:age = float(now-released)*.001
	else:
		pending = false
		released = -1
		fit = Vector2.ONE
	if pending or age>=0.:model.rotation.y = held_heading
	var walking := 0.
	if not pending and not recovery:
		stride = fposmod(stride+motion.length()*9.,TAU)
		walking = clampf(pace,0.,1.)
	sample(lashing,draw,age,now*.001,walking,flash)
