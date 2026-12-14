extends Node3D
## In-place motion study. The host owns travel, commitment, recovery and the wave.
const MODEL := "res://assets/enemies/windfall_presentation/windfall.glb"
const Sources = preload("res://enemy_scene_sources.gd")
const BARK = preload("res://assets/shaders/windfall.gdshader")
const SIZE := .67
const STEP := 1.106 * SIZE
const SWEEP := 1.45
const SLAM := 1.75
# Center of the bound stone at frame 182, in skeleton coordinates.
const LANDING := Vector3(.332, .614167, 1.956)
var skeleton: Skeleton3D
var body: MeshInstance3D
var clip: AnimationPlayer
var skin := ShaderMaterial.new()
var stone: int
var wrist: int
var distance := 0.
var attack := ""
var mark := Vector3.INF
var released := -1
var duration := 0.

func _ready() -> void:
	var scene := Sources.scene(MODEL).instantiate() as Node3D
	add_child(scene)
	scene.scale = Vector3.ONE * SIZE
	skeleton = scene.find_child("Skeleton3D", true, false)
	body = skeleton.get_node("Windfall")
	body.name = "WindfallBody"
	skin.shader = BARK
	body.material_override = skin
	stone = skeleton.find_bone("Boulder")
	wrist = skeleton.find_bone("Wrist")
	clip = scene.get_node("AnimationPlayer")
	clip.play("Animation")
	clip.pause()
	sample(1.)

func sample(frame: float) -> void:
	if not clip: return
	clip.seek(frame / 24., true)
	var glow := smoothstep(68.,94.,frame) * (1. - smoothstep(101.,117.,frame))
	glow += smoothstep(140.,173.,frame) * (1. - smoothstep(181.,193.,frame))
	skin.set_shader_parameter("charge", glow)

func windup(slam: bool, progress: float) -> void:
	var t := clampf(progress, 0., 1.)
	if slam:
		sample(lerpf(140.,173.,t/.8) if t<.8 else lerpf(173.,182.,(t-.8)/.2))
	else:
		sample(lerpf(67.,94.,t/.8) if t<.8 else lerpf(94.,101.,(t-.8)/.2))

func recovery(slam: bool, age: float) -> void:
	if slam:
		sample(182.+minf(70.,age*24.))
	else:
		sample(101.+minf(36.,age*24.))

func walk(metres: float) -> void:
	sample(14.+52.*fposmod(metres/STEP,1.))

## Retarget the last part of the downswing, hold and pry to the committed
## point. The wrist stretches along its local Y. The rock stays rigid.
func contact(point: Vector3, weight: float) -> void:
	if weight <= 0. or not point.is_finite(): return
	var boulder := skeleton.get_bone_global_pose(stone)
	var forearm := skeleton.get_bone_global_pose(wrist)
	var before := boulder.origin - forearm.origin
	boulder.origin += (skeleton.to_local(point) - Vector3(LANDING.x,0.,LANDING.z)) * weight
	var after := boulder.origin - forearm.origin
	if before.length_squared()<.0001 or after.length_squared()<.0001: return
	forearm.basis = Basis(Quaternion(before.normalized(),after.normalized())) * forearm.basis
	forearm.basis.y *= after.length()/before.length()
	skeleton.set_bone_global_pose(wrist, forearm)
	skeleton.set_bone_global_pose(stone, boulder)

func live(cue: Dictionary, winding: bool, recovering: bool, motion: Vector3, now: int, hit: bool) -> void:
	if winding:
		var slam: bool = cue.get("mode","")=="slam"
		var remaining := float(cue.get("remaining",0.))
		var key := "slam" if slam else "sweep"
		if attack!=key or released>=0:
			duration = maxf(remaining, SLAM if slam else SWEEP)
		attack = key
		released = -1
		var t := 1.-clampf(remaining/duration,0.,1.)
		windup(slam,t)
		if slam: contact(mark,smoothstep(.8,1.,t))
	elif recovering and not attack.is_empty():
		if released<0: released=now
		var age := maxf(0.,(now-released)*.001)
		recovery(attack=="slam",age)
		if attack=="slam": contact(mark,1.-smoothstep(.86,1.56,age))
	else:
		# An interrupt or a restored recovery without a witnessed warning
		# must never play a new strike.
		attack = ""
		mark = Vector3.INF
		released = -1
		if motion.length_squared()>.000001:
			distance += motion.length()
			walk(distance)
		else:
			distance = 0.
			sample(7.+6.*sin(now*.002))
	skin.set_shader_parameter("flash", .52 if hit else 0.)
