extends RefCounted
## Samples the approved body pose and its matching prop pose at the same instant.
const CLIPS := preload("res://assets/characters/ranger_and_knife_attacks.glb")
const Motion := preload("res://weapon_motion.gd")
const Locomotion := preload("res://traveller_locomotion.gd")
const Native := preload("res://traveller_weapon_animation.gd")
const FORMS := ["bow", "crossbow", "ring", "knives", "whip", "scythe", "bell", "censer", "fan"]
const FPS := 48.0
const HELD_SCALE := preload("res://plant_polearms.gd").SCALE
const BOW_SCALE := HELD_SCALE*1.5
# Blender samples start with a grip offset (XYZ) and rotation (XYZW).
# Bows then store the two limb tips, nock, ammunition scale, flex and support hand.
const LOWER_TIP := 7
const UPPER_TIP := 10
const NOCK := 13
const AMMO_SCALE := 16
const FLEX := 17
const SUPPORT_HAND := 18
# The scythe stores both grips in weapon-local metres.
const SCYTHE_SUPPORT := 7
const SCYTHE_MAIN := 10
const ORACLE_GRIP := 7
const CENSER_SUSPENSION := 10
const LYRE_GRIP_OFFSET := Vector3(-.24,-.09,.36)

static func lyre_basis()->Basis:
	return Basis(Vector3.UP,-.12)*Basis(Vector3.RIGHT,.18)

static func lyre_grip_target(rig:Skeleton3D)->Vector3:
	var torso:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("spine_03")).origin)
	return torso+rig.global_basis.orthonormalized()*LYRE_GRIP_OFFSET
static var grips: Dictionary = load_grips()
static var releases: Dictionary = {}

static func load_grips() -> Dictionary:
	var result: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/ranger_and_knife_grips.json"))
	result.whip = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/root_lash_grips.json"))
	result.scythe = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/scythe_grips.json"))
	result.bell = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/bell_grips.json"))
	result.censer = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/censer_grips.json"))
	result.fan = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/fan_grips.json"))
	return result

# Local +X runs from the neck to the hook. Each clip needs the
# curved edge leading across its own sector.
static func mowing_rotation(q: Quaternion, returning: bool) -> Quaternion:
	var shaft := q*Vector3.UP
	shaft.y = 0.
	# Centre the curved part of the mesh on the contact angle.
	shaft = shaft.normalized().rotated(Vector3.UP,deg_to_rad(-6.))
	var normal := Vector3.UP if returning else Vector3.DOWN
	return Basis(shaft.cross(normal),shaft,normal).get_rotation_quaternion()

# Pick up a scythe from the pose actually on screen. A returning cut can
# start from the opposite guard, interrupted recovery or relaxed carry.
static func scythe_pickup(field: Dictionary, action: Dictionary, phase: float) -> void:
	var state: Dictionary = field.reviewed
	var id := int(action.get("combo",0))
	var clip := str(action.get("clip",""))
	if clip.is_empty(): clip = Motion.basic_variant("scythe",maxi(1,id)).clip
	if phase>=.35 or clip not in ["Attack_scythe_crossing","Attack_scythe_return"]:
		state.erase("pickup")
		return
	if state.has("pickup") and state.pickup.id==id and state.pickup.clip==clip:
		state.pickup.weight = smoothstep(0.,.35,phase)
		state.pickup.phase = phase
		return
	var rig: Skeleton3D = field.skeleton
	var from_basis: Basis
	if field.at_ease and field.carry.has("primary_mount"):
		from_basis = rig.get_bone_global_pose(field.right.bone).basis * field.carry.primary_mount.basis
	elif state.get("form","")=="scythe" and state.has("a"):
		from_basis = (rig.global_transform.affine_inverse()*mount(field,false)).basis
	else:
		return
	var bones := {}
	for i in rig.get_bone_count():
		if Native.upper_body(rig.get_bone_name(i)):
			bones[i] = rig.get_bone_pose_rotation(i)
	# Follow one fixed turn to the loaded pose. Chasing a moving key
	# across 180 degrees can flip the apparent direction in one frame.
	var impact_key := float(grips.scythe.impact_seconds)*FPS
	var load_key := roundi(impact_key*.25/float(Motion.profile("scythe").release))
	state.form = "scythe"
	state.pickup = {"relaxed":field.at_ease,"id":id,"clip":clip,"bones":bones,"weight":smoothstep(0.,.35,phase),
		"carry":float(state.get("level",0.)),
		"phase":phase,"loaded":mowing_rotation(rotation(grips.scythe.clips[clip][load_key],3),clip=="Attack_scythe_return"),
		"rotation":from_basis.orthonormalized().get_rotation_quaternion()}

static func sample(field: Dictionary, form: String, action: Dictionary, phase: float, active: bool, delta: float, ready_fraction: float) -> Array[Quaternion]:
	var player: AnimationPlayer = field.player
	var state: Dictionary = field.reviewed
	if state.get("form", "") != form:
		state.clear()
	state.form = form
	if not active: state.erase("pickup")
	var clip := "Ready_" + form + "_review"
	var time := 0.0
	if active:
		clip = action.get("clip", "")
		if not grips[form].clips.has(clip) or not clip.begins_with("Attack_"):
			clip = Motion.basic_variant(form, maxi(1, int(action.get("combo", 1)))).clip
		var length := player.get_animation(clip).length
		var contact := float(Motion.profile(form).release)
		var impact := float(grips[form].impact_seconds)
		time = lerpf(0.0, impact, clampf(phase/contact, 0, 1)) if phase <= contact else lerpf(impact, length, clampf((phase-contact)/(1.0-contact), 0, 1))
		state.recovery = clip.replace("Attack_", "Recover_")
		state.return_time = 0.0
		state.rate = length / float(Motion.profile(form).duration)
	elif state.has("recovery"):
		clip = state.recovery
		if form=="scythe":
			# A following stroke picks up on this side of the body. Only
			# return to the central guard as the ready window runs out.
			time = player.get_animation(clip).length * pow(ready_fraction,3.6 if clip=="Recover_scythe_crossing" else 3.)
		else:
			time = state.return_time + maxf(delta, 0) * float(state.rate)
		if time >= player.get_animation(clip).length:
			state.erase("recovery")
			clip = "Ready_" + form + "_review"
			time = 0.0
		else:
			state.return_time = time
	if form=="scythe":
		state.returning = clip.ends_with("_return")
		state.level = 1. if active else 0.
		if not active and state.has("recovery"):
			state.level = 1.-smoothstep(0.,1.,time/player.get_animation(clip).length)
		# Carry the shoulders and hook beyond the cutting interval. Keep
		# that pose through the first part of recovery so the next pickup
		# can coil farther on the same side before the blade comes across.
		state.sweep_turn = 0.
		if clip=="Attack_scythe_crossing":
			state.sweep_turn = .47*smoothstep(.69,1.,phase)
		elif clip=="Recover_scythe_crossing":
			state.sweep_turn = (.47+.20*smoothstep(0.,.65,ready_fraction))*float(state.level)
		elif clip=="Attack_scythe_return":
			# A lowered hook already has the full lift from idle to travel.
			var coil := lerpf(.22,.70,state.pickup.carry) if state.has("pickup") else .70
			state.sweep_turn = coil*smoothstep(0.,.15,phase)*(1.-smoothstep(.15,.35,phase))
	var keys: Array = grips[form].clips[clip]
	var cursor := clampf(time * FPS, 0, keys.size()-1)
	var index := floori(cursor)
	state.a = keys[index]
	state.b = keys[mini(index+1, keys.size()-1)]
	state.fraction = cursor-index
	if player.current_animation != clip: player.play(clip)
	player.seek(time, false)
	return Locomotion.sample_clip(field.skeleton, player.get_animation(clip), field.pelvis, time).rotations

static func point(key: Array, index: int) -> Vector3:
	return Vector3(key[index], key[index+1], key[index+2])

static func rotation(key: Array, index: int) -> Quaternion:
	return Quaternion(key[index], key[index+1], key[index+2], key[index+3]).normalized()

static func sampled_point(state: Dictionary, index: int) -> Vector3:
	return point(state.a,index).lerp(point(state.b,index),state.fraction)

static func scalar(state: Dictionary, index: int) -> float:
	return lerpf(state.a[index],state.b[index],state.fraction)

## The review grips use curled fingers. The bow draw rests on two fingertips.
static func grip_joints(rig: Skeleton3D) -> Dictionary:
	var joints := {}
	for form in FORMS:
		joints[form] = []
		for left in [false,true]:
			var suffix := "_l" if left else "_r"
			var weights := {}
			if form=="bow" and not left:
				for joint in ["index_03","middle_03"]: weights[joint]=.5
			elif form=="knives":
				for digit in ["index","middle","ring","pinky"]:
					for segment in 3: weights["%s_0%d" % [digit,segment+1]]=[.4,.15,.45][segment]*.25
			else:
				for joint in ["index_02","pinky_02","middle_03","ring_03"]: weights[joint]=.25
			var bones := {}
			for joint: String in weights: bones[rig.find_bone(joint+suffix)]=weights[joint]
			joints[form].append(bones)
	return joints

static func grip_center(field: Dictionary, form: String, left: bool, bones: Array[Transform3D]=[]) -> Vector3:
	var center := Vector3.ZERO
	var weights: Dictionary=field.review_joints[form][int(left)]
	for index: int in weights:
		var transform: Transform3D = field.skeleton.get_bone_global_pose(index) if bones.is_empty() else bones[index]
		center += transform.origin*float(weights[index])
	return center

static func mount(field: Dictionary, left: bool, index := 0) -> Transform3D:
	var state: Dictionary = field.reviewed
	var rig: Skeleton3D = field.skeleton
	var palm := grip_center(field,state.form,left)
	var q := rotation(state.a,index+3).slerp(rotation(state.b,index+3),state.fraction)
	var scale_factor := BOW_SCALE if state.form=="bow" else float(grips[state.form].get("scale",HELD_SCALE))
	if state.form=="scythe":
		var main := sampled_point(state,SCYTHE_MAIN)
		if state.level>0.:
			var flat := mowing_rotation(q,state.returning)
			var ready := rotation(grips.scythe.clips.Ready_scythe_review[0],3)
			q = flat.slerp(ready,1.-float(state.level))
		if state.has("pickup"):
			# Keep the tip on one continuous path as the blade turns over.
			var entry: Dictionary = state.pickup
			var start: Quaternion = entry.rotation
			var finish: Quaternion = entry.loaded
			var ray: Vector3 = (preload("res://plant_polearms.gd").WEAPONS.scythe.tip-main).normalized()
			var blend := lerpf(entry.phase/.35,entry.weight,.55)
			# A return after a pause can start almost across the body from
			# the new heading. Interpolate azimuth separately so the hook
			# travels around the player even when the guard was tilted.
			var a := start*ray
			var b := finish*ray
			var yaw := lerp_angle(atan2(a.x,a.z),atan2(b.x,b.z),blend)
			var height := lerpf(a.y,b.y,blend)
			var radial := sqrt(maxf(0.,1.-height*height))
			var path := Vector3(sin(yaw)*radial,height,cos(yaw)*radial)
			var arc := start.slerp(finish,blend)
			arc = Quaternion(arc*ray,path)*arc
			q = arc.slerp(q,smoothstep(.23,.35,entry.phase))
		q = Quaternion(Vector3.UP,float(state.sweep_turn))*q
		var held := Basis(q).scaled(Vector3.ONE*scale_factor)
		return rig.global_transform * Transform3D(held,palm-held*main)
	if state.form in ["bell","censer","fan"]:
		# Height changes the wrist position. The hand-held prop keeps its authored dimensions.
		var basis := (rig.global_basis.orthonormalized()*(lyre_basis() if state.form=="fan" else Basis(q))).scaled(Vector3.ONE*scale_factor)
		return Transform3D(basis,rig.to_global(palm)-basis*sampled_point(state,ORACLE_GRIP))
	return rig.global_transform * Transform3D(Basis(q).scaled(Vector3.ONE*scale_factor),palm+sampled_point(state,index))

## Resolve delayed projectile events at the original contact pose, even after the actor moves.
static func cache_releases(field: Dictionary, body: int) -> void:
	if releases.has(body): return
	var cache := {}
	for form in ["bow", "crossbow", "ring", "fan"]:
		for variant: Dictionary in Motion.profile(form).basic_variants:
			var clip: String = variant.clip
			var time := float(grips[form].impact_seconds)
			var key: Array = grips[form].clips[clip][roundi(time*FPS)]
			var transforms := Native.contact_bones(field,clip,time)
			var palm := grip_center(field,form,form=="bow",transforms)
			var center := palm + point(key,0)
			var lift := 0.0
			for sole in field.soles: lift = maxf(lift,-(transforms[sole.bone]*Vector3(sole.point)).y)
			center += Vector3.UP*lift
			if form=="fan":
				var origin:=preload("res://plant_weapon_models.gd").LYRE_EFFECT_ORIGIN
				var note:=lyre_basis()*((origin-point(key,ORACLE_GRIP))*float(grips.fan.scale))
				var torso:=transforms[field.skeleton.find_bone("spine_03")].origin as Vector3
				cache[clip]={"torso":torso+Vector3.UP*lift,"note":note}
				continue
			var scale_factor := BOW_SCALE if form=="bow" else HELD_SCALE
			var local := Vector3(0,.282,0) if form=="ring" else point(key,NOCK)-Vector3.UP*.2
			if form=="crossbow":local+=Vector3.UP*.02
			center += Basis(rotation(key,3)) * (local*scale_factor)
			cache[clip] = center
	releases[body] = cache

static func release_offset(body: int, clip: String, height: float, rim_index := 1) -> Vector3:
	if grips.fan.release_centers.has(clip):
		if rim_index!=1:return Vector3.INF
		var hand: Dictionary=releases.get(body,{}).get(clip,{})
		if not hand.is_empty():
			return Vector3(hand.torso)*Vector3(1,height,1)+LYRE_GRIP_OFFSET+Vector3(hand.note)
		var key:Array=grips.fan.clips[clip][roundi(float(grips.fan.impact_seconds)*FPS)]
		var note:=lyre_basis()*((preload("res://plant_weapon_models.gd").LYRE_EFFECT_ORIGIN-point(key,ORACLE_GRIP))*float(grips.fan.scale))
		return Vector3(0.,(1.313 if body==0 else 1.293)*height,0.)+LYRE_GRIP_OFFSET+note
	var offset: Vector3 = releases.get(body,{}).get(clip,Vector3.INF)
	if not offset.is_finite():
		# A remote release can arrive before an avatar with this body has been built.
		for form in ["bow","crossbow","ring"]:
			if grips[form].release_centers.has(clip):
				offset = point(grips[form].release_centers[clip],0)
				if form=="crossbow":
					var key:Array=grips[form].clips[clip][roundi(float(grips[form].impact_seconds)*FPS)]
					offset+=Basis(rotation(key,3))*(Vector3.UP*.02*HELD_SCALE)
				break
	return offset*Vector3(1,height,1)
