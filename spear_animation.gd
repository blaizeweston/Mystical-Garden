extends RefCounted
## The approved Blender thrust/sweep, retargeted onto either visible character.
## Rotations come from imported clips; companion samples preserve authored wrist
## orientation, elbow planes and sliding contacts across different proportions.
## The extra step and arc timing are visual only. Both use the accepted action phase.
const Native = preload("res://traveller_weapon_animation.gd")
const Locomotion = preload("res://traveller_locomotion.gd")
const THRUST = preload("res://assets/characters/spear_thrust.glb")
const SWEEP = preload("res://assets/characters/spear_sweep.glb")
# Retargeting clearance, measured as a fraction of shoulder width; not combat reach.
const GUIDING_ELBOW_FORWARD_SHOULDERS := .4
static var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/spear_motion.json"))

static func add_clips(library: AnimationLibrary, visual: Node3D, skeleton: Skeleton3D) -> void:
	Native.add_from(library,visual,skeleton,THRUST,"Attack_spear")
	Native.add_from(library,visual,skeleton,SWEEP,"Attack_spear_sweep")

static func calibration(skeleton: Skeleton3D, player: AnimationPlayer, pelvis: int) -> Dictionary:
	var old: Array[Quaternion]=[]
	for bone in skeleton.get_bone_count():old.append(skeleton.get_bone_pose_rotation(bone))
	var old_hips:=skeleton.get_bone_pose_position(pelvis)
	var idle:=Locomotion.clip_pose(skeleton,player,pelvis,Locomotion.IDLE,4.0/24.0)
	var guard:=Locomotion.sample_clip(skeleton,player.get_animation("Attack_spear"),pelvis,0.0,idle.rotations)
	for bone in skeleton.get_bone_count():skeleton.set_bone_pose_rotation(bone,guard.rotations[bone])
	skeleton.set_bone_pose_position(pelvis,idle.pelvis)
	skeleton.force_update_all_bone_transforms()
	var result: Dictionary={}
	var source: Dictionary=data.clips.Attack_spear.samples[0]
	for side in ["r","l"]:
		var bone:=skeleton.find_bone("hand_"+side)
		var wrist:=skeleton.get_bone_global_pose(bone)
		var center:=Vector3.ZERO
		for finger in ["index","middle","ring","pinky"]:
			for joint in [2,3]:center+=skeleton.get_bone_global_pose(skeleton.find_bone("%s_%02d_%s"%[finger,joint,side])).origin
		var key: String="right" if side=="r" else "left"
		result[key]={"bone":bone,"point":wrist.affine_inverse()*(center/8.0),
			"alignment":Basis(quaternion(source[key])).inverse()*wrist.basis}
	for bone in skeleton.get_bone_count():skeleton.set_bone_pose_rotation(bone,old[bone])
	skeleton.set_bone_pose_position(pelvis,old_hips)
	skeleton.force_update_all_bone_transforms()
	return result

static func clip_name(motion: Dictionary) -> String:
	var name: String=motion.get("clip","")
	return name if data.clips.has(name) else "Attack_spear"

# The host still selects a line or a sector. Use the replicated pose number
# to choose a second performance of each, without another playback counter.
static func alternate(motion: Dictionary) -> bool:
	return (maxi(int(motion.get("combo",1)),1) - 1) % 4 >= 2

static func stance(motion: Dictionary, phase: float) -> Dictionary:
	var sweep := clip_name(motion) == "Attack_spear_sweep"
	var returning := alternate(motion)
	var contact := float(motion.get("contact",.42))
	var offset := phase - contact
	var load_in := smoothstep(0.,.18,phase) * (1. - smoothstep(-.24,-.07,offset))
	var push := smoothstep(-.27,-.07,offset) * (1. - smoothstep(.105,.54,offset))
	var after := smoothstep(.07,.30,offset) * (1. - smoothstep(.30,.57,offset))
	var weight := smoothstep(0.,.24,phase) * (1.-smoothstep(.19,.56,offset))
	var lean: Vector3
	var shift: Vector3
	var advance: Vector3
	if sweep:
		# Counterrotate into each sweep. The trailing shoulder catches up as
		# the leading boot takes the weight, with a mirrored return.
		var turn := (1. if not returning else -1.) * clampf(offset/.16,-1.,1.) * weight
		lean = Vector3(.065*weight + .11*push, .21*turn, -.13*turn)
		shift = Vector3(.115*turn, -.126*weight, .072*push)
		advance = Vector3(.16,0.,.105)
	else:
		# One high preparation and one low gathering motion. Both drive
		# through the same line and settle back onto the rear leg.
		var high := -1. if returning else 1.
		lean = Vector3(.25*push - .19*high*load_in + .11*high*after, -.21*load_in + .14*push, .115*high*(load_in-after))
		shift = Vector3(.036*push,-.17*push - (.14 if returning else .055)*load_in - .09*after,.215*push-.058*load_in)
		advance = Vector3(.05,0.,.37)
	var step := smoothstep(.01,.34,phase) * (1.-smoothstep(.17,.56,offset))
	return {"bend":lean, "shift":shift, "plant":weight,
		"lead":advance * step + Vector3.UP * .077 * sin(PI * step)}

# Both passes meet the same authored key on the exact release frame. Spend
# more of the brief action crossing the arc and less time resting in guard.
static func sweep_seconds(length: float, impact: float, offset: float, contact: float, reverse: bool) -> float:
	var before := offset < 0.
	var remaining := contact if before else 1. - contact
	var end := 0. if before != reverse else length
	var t := absf(offset)
	var middle := minf(.087,remaining)
	var span := absf(end - impact)
	var speed := 2.65
	var extra := maxf(0.,t-middle)
	var progress := extra / maxf(.001, remaining-middle)
	# Take up the quiet guard frames first, giving the sliding regrip
	# enough time to settle on the way into the return arc.
	if reverse and before:
		progress = lerpf(progress,smoothstep(.73,1.,progress),.095)
	var time := speed * t + (span - speed * remaining) * progress
	return impact + signf(end - impact) * time

static func seconds(player: AnimationPlayer, motion: Dictionary, phase: float, active: bool) -> float:
	if not active:return 0.0
	var name:=clip_name(motion)
	var contact:=float(motion.get("contact",.42))
	var impact:=float(data.clips[name].contact_seconds)
	if name == "Attack_spear_sweep" and int(motion.get("combo",0)) > 0:
		return sweep_seconds(player.get_animation(name).length,impact,phase-contact,contact,alternate(motion))
	return lerpf(0,impact,clampf(phase/contact,0,1)) if phase<=contact else lerpf(impact,player.get_animation(name).length,clampf((phase-contact)/(1-contact),0,1))

static func rotations(field: Dictionary, motion: Dictionary, phase: float, active: bool, baseline: Array[Quaternion]) -> Array[Quaternion]:
	var player: AnimationPlayer=field.player
	var name:=clip_name(motion)
	var time:=seconds(player,motion,phase,active)
	if player.current_animation!=name:player.play(name)
	player.seek(time,false)
	return Locomotion.sample_clip(field.skeleton,player.get_animation(name),field.pelvis,time,baseline).rotations

## Detached presentation facts. Grip coordinates are metres in the weapon model;
## elbow vectors and quaternions use the character rig's coordinate space.
static func sample(field: Dictionary, motion: Dictionary, phase: float, active: bool) -> Dictionary:
	var samples: Array=data.clips[clip_name(motion)].samples
	var frame:=clampf(seconds(field.player,motion,phase,active)*float(data.fps),0,samples.size()-1)
	var index:=floori(frame)
	var a: Dictionary=samples[index]
	var b: Dictionary=samples[mini(index+1,samples.size()-1)]
	var t:=frame-index
	var result:={"rear_grip":lerpf(a.rear_grip,b.rear_grip,t),"front_grip":lerpf(a.front_grip,b.front_grip,t)}
	for key in ["weapon","right","left"]:result[key]=Basis(quaternion(a[key]).slerp(quaternion(b[key]),t))
	for key in ["right_elbow","left_elbow"]:result[key]=vector(a[key]).lerp(vector(b[key]),t)
	result.rear_point=vector(a.rear_point).lerp(vector(b.rear_point),t)
	result.shoulder_center=vector(a.shoulder_center).lerp(vector(b.shoulder_center),t)
	result.arm_length=float(a.arm_length)
	if active and clip_name(motion)=="Attack_spear" and int(motion.get("combo",0))>0:
		# Tilt the model and both wrist frames together before fitting the hands.
		var offset := phase - float(motion.get("contact",.42))
		var windup := smoothstep(0.,.17,phase) * (1.-smoothstep(-.23,-.07,offset))
		var settle := smoothstep(.07,.27,offset) * (1.-smoothstep(.27,.56,offset))
		var sign_y := -1. if alternate(motion) else 1.
		var tilt := Basis(Vector3.RIGHT,sign_y*(-.23*windup+.17*settle))
		for key in ["weapon","right","left"]: result[key]=tilt*result[key]
		result.rear_point += Vector3(0.,.067*sign_y*windup,0.)
	return result

static func quaternion(values: Array) -> Quaternion:
	return Quaternion(values[0],values[1],values[2],values[3]).normalized()

static func vector(values: Array) -> Vector3:
	return Vector3(values[0],values[1],values[2])
