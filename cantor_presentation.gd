extends Node3D
## Three voices on one imported skin. Only the combat owner draws hit sectors.
const MODEL := "res://assets/enemies/cantor_presentation/cantor.glb"
const Sources = preload("res://enemy_scene_sources.gd")
const SURFACE = preload("res://assets/shaders/cantor.gdshader")
const STEP := .932
# Solo, high, low, principal, unison. Frame indices in the approved 24 fps study.
const GATHER := [41.,145.,178.,211.,245.]
const CALL := [77.,162.,195.,228.,294.]
const END := [144.,177.,210.,244.,360.]
const VOICE := [0,1,2,0,0]
const LENGTH := [.534,.295,.299]
const STRIDE_YAW := deg_to_rad(32.)
var skeleton: Skeleton3D
var body: MeshInstance3D
var clip: AnimationPlayer
var skin := ShaderMaterial.new()
var lips: Array[int] = []
var heads: Array[int] = []
var distance := 0.
var note := -1
var released := -1

func _ready() -> void:
	var scene := Sources.scene(MODEL).instantiate() as Node3D
	add_child(scene)
	scene.rotation.y = -STRIDE_YAW
	skeleton = scene.find_child("Skeleton3D",true,false)
	body = skeleton.get_node("CantorBody")
	skin.shader = SURFACE
	body.material_override = skin
	for voice in ["Cantor","Alto","Bass"]:
		heads.append(skeleton.find_bone(voice))
		lips.append(skeleton.find_bone(voice+"Lip"))
	clip = scene.get_node("AnimationPlayer")
	clip.play("Animation")
	clip.pause()
	sample(1.)

func sample(frame: float, index := -1, align := false) -> void:
	if not clip: return
	clip.seek(frame / 24.,true)
	var strength := Vector3.ZERO
	for i in 3:
		var draw := 0.
		var flare := 0.
		if index>=0:
			var offset: float = frame-CALL[index]
			var active: bool = index==4 or VOICE[index]==i
			var prepare := smoothstep(GATHER[index],CALL[index]-5.,frame)
			draw = prepare*(1.-smoothstep(-4.,1.,offset))
			draw *= (.94 if index==4 else .81 if index==0 else .64) if active else .12
			if active:
				flare = smoothstep(-2.,1.,offset)*(1.-smoothstep(1.,9.,offset))
				strength[i] = draw + flare*(1.6 if index==4 else 1.1)
				if align:
					# Cancel the studio fan angle as the active throat commits.
					# The stage supplies the locked aim, including on a resumed beat.
					var pose := skeleton.get_bone_global_pose(heads[i])
					var axis := pose.basis.y
					var yaw := STRIDE_YAW - atan2(axis.x,axis.z)
					# Rotate in parent space. Rewriting the full transform leaves
					# roundoff in unkeyed scales after the next animation seek.
					var parent := skeleton.get_bone_parent(heads[i])
					var up := skeleton.get_bone_global_pose(parent).basis.inverse()*Vector3.UP if parent>=0 else Vector3.UP
					var turn := Quaternion(up.normalized(),yaw*prepare*(1.-smoothstep(3.,15.,offset)))
					skeleton.set_bone_pose_rotation(heads[i],turn*skeleton.get_bone_pose_rotation(heads[i]))
		var width := 1.-.51*draw+.122*flare
		skeleton.set_bone_pose_scale(lips[i],Vector3(width,1.,width))
		skeleton.set_bone_pose_position(lips[i],Vector3.UP*LENGTH[i]*(.241*draw-.061*flare))
	skin.set_shader_parameter("breath",strength)

func walk(metres: float) -> void:
	sample(1.+39.*fposmod(metres/STEP,1.))

func live(cue: Dictionary, winding: bool, recovering: bool, motion: Vector3, now: int, hit: bool) -> void:
	if winding:
		note = 4 if cue.get("mode","") =="choir_charged" else clampi(int(cue.get("pulse",1)),1,3) if cue.get("mode","") =="choir_chain" else 0
		released = -1
		var remaining := maxf(0.,float(cue.get("remaining",0.)))
		var duration := maxf(remaining, (CALL[note]-GATHER[note])/24.)
		sample(lerpf(GATHER[note],CALL[note],1.-remaining/duration),note,true)
	elif recovering and note>=0:
		if released<0: released=now
		sample(minf(END[note],CALL[note]+maxi(0,now-released)*.024),note,true)
	else:
		# No release after an interrupted warning or on first seeing a resting actor.
		note = -1
		released = -1
		if motion.length_squared()>.000001:
			distance += motion.length()
			walk(distance)
		else:
			distance = 0.
			sample(128.+14.*sin(now*.002))
	skin.set_shader_parameter("flash",.48 if hit else 0.)
