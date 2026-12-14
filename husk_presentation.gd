extends Node3D
## Each living roster slot has its own in-place skin. Only the encounter
## admits children, certifies landings and moves their world positions.
const MODEL := "res://assets/enemies/husk_presentation/husk.glb"
const RUNNER := "res://assets/enemies/husk_presentation/stalkling.glb"
const Sources = preload("res://enemy_scene_sources.gd")
const SURFACE = preload("res://assets/shaders/husk.gdshader")
var runner := false
var skeleton: Skeleton3D
var body: MeshInstance3D
var clip: AnimationPlayer
var skin := ShaderMaterial.new()
var distance := 0.
var released := -1
var preparing := false

func _ready() -> void:
	var scene := Sources.scene(RUNNER if runner else MODEL).instantiate() as Node3D
	add_child(scene)
	# Align the study's diagonal strides to the stage's forward axis.
	scene.rotation.y = -atan2(1.,.137) if runner else -atan2(.85,.525)
	skeleton = scene.find_child("Skeleton3D",true,false)
	body = skeleton.get_node("StalklingBody" if runner else "HuskBody")
	skin.shader = SURFACE
	body.material_override = skin
	clip = scene.get_node("AnimationPlayer")
	clip.play("Animation")
	clip.pause()
	sample(136. if runner else 1.)

func sample(frame: float) -> void:
	if not clip: return
	clip.seek(frame / 24.,true)
	var peak := 201. if runner else 109.
	var strength := smoothstep(peak-(17. if runner else 26.),peak,frame)*(1.-smoothstep(peak,peak+13.,frame))
	skin.set_shader_parameter("swell",strength)

func walk(metres: float) -> void:
	if runner:
		sample(149.+11.4*fposmod(metres/.433,1.))
	else:
		sample(29.+16.3*fposmod(metres/.68,1.))

func static_pose(warning: float, recovery: float, roll: float) -> void:
	if warning>0.:
		sample(lerpf(181.,200.,warning) if runner else lerpf(73.,109.,warning))
	elif recovery>0.:
		sample(lerpf(215.,225.,recovery) if runner else lerpf(109.,120.,recovery))
	elif roll!=0.:
		walk(roll)
	else:
		sample(136. if runner else 1.)

func live(cue: Dictionary, winding: bool, recovering: bool, motion: Vector3, now: int, hit: bool) -> void:
	skin.set_shader_parameter("flash",.24 if hit else 0.)
	if winding:
		preparing = true
		released = -1
		var remaining := float(cue.get("remaining",0.))
		var total := maxf(.001,float(cue.get("total",.85 if runner else 1.5)))
		var t := clampf(1.-remaining/total,0.,1.)
		# The lunge resolves in one simulation step. Coil at the source
		# until release and play the compression at the confirmed destination.
		sample(lerpf(181.,200.,t)+6.*smoothstep(.89,1.,t) if runner else lerpf(73.,109.,t))
		return
	if preparing:
		released = now if recovering else -1
		preparing = false
	var age := (now-released)*.024
	if released>=0 and recovering and age<(29. if runner else 42.):
		sample((215. if runner else 109.)+age)
	elif motion.length_squared()>.000001:
		distance += motion.length()
		walk(distance)
	else:
		sample(248.+14.*sin(now*.0019) if runner else 218.+31.*sin(now*.00084))
