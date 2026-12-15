extends RefCounted

const Polearms := preload("res://plant_polearms.gd")
const WeaponModels := preload("res://plant_weapon_models.gd")
const Locomotion := preload("res://traveller_locomotion.gd")
const WeaponAnimation := preload("res://traveller_weapon_animation.gd")
const WeaponPoses := preload("res://weapon_pose_catalog.gd")
const Spear := preload("res://spear_animation.gd")
const Staff := preload("res://staff_animation.gd")
const Maul := preload("res://maul_animation.gd")
const Wand := preload("res://wand_animation.gd")
const Reviewed := preload("res://reviewed_weapon_attacks.gd")
const SeedFocus := preload("res://seed_focus_animation.gd")
const Rootblade := preload("res://rootblade_animation.gd")
const Motion := preload("res://weapon_motion.gd")
const Talons := preload("res://graft_talon_visuals.gd")
const Bulwark := preload("res://living_bulwark_visuals.gd")

# Seconds the traveller stays ready for a follow-up after an attack or equipment change.
const READY_HOLD_SECONDS := 0.65

const MODELS := [
	preload("res://assets/characters/field_traveller_male.glb"),
	preload("res://assets/characters/field_traveller_female.glb"),
]
# The class animation tracks contain model-space rotations for joints on the visible
# skeleton. They overlay locomotion, including when the hips are turning.
const SKILL_POSES := [
	preload("res://assets/characters/field_skill_poses_male.res"),
	preload("res://assets/characters/field_skill_poses_female.res"),
]
static var libraries: Dictionary = {}
static var model_grips: Dictionary = {}


static func build(model: Node3D, kind: int) -> Dictionary:
	kind = clampi(kind,0,MODELS.size()-1)
	var visual := MODELS[kind].instantiate() as Node3D
	model.add_child(visual)
	var skeleton := visual.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := AnimationPlayer.new()
	visual.add_child(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if not libraries.has(kind):
		libraries[kind] = Locomotion.library(visual,skeleton)
		WeaponAnimation.add_clips(libraries[kind],visual,skeleton)
		Spear.add_clips(libraries[kind],visual,skeleton)
		Staff.add_clips(libraries[kind],visual,skeleton)
		Maul.add_clips(libraries[kind],visual,skeleton)
		Wand.add_clips(libraries[kind],visual,skeleton)
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,SeedFocus.CASTS)
		Rootblade.add_clips(libraries[kind],visual,skeleton)
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,Reviewed.CLIPS)
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,preload("res://assets/characters/root_lash_attacks.glb"))
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,preload("res://assets/characters/scythe_attacks.glb"))
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,preload("res://assets/characters/bell_attacks.glb"))
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,preload("res://assets/characters/censer_attacks.glb"))
		WeaponAnimation.add_from(libraries[kind],visual,skeleton,preload("res://assets/characters/fan_attacks.glb"))
	player.add_animation_library("", libraries[kind])
	var soles: Array = []
	for side in ["l", "r"]:
		for joint in ["foot_", "ball_"]:
			var bone := skeleton.find_bone(joint + side)
			var rest := skeleton.get_bone_global_rest(bone)
			var point := rest.origin
			point.y = 0.006
			soles.append({"bone":bone, "point":rest.affine_inverse() * point})
	var pelvis := skeleton.find_bone("pelvis")
	# Imported rest geometry is fixed for each of the two bodies. Separate each actor's mutable playback state.
	if not model_grips.has(kind):
		model_grips[kind] = {
			"spear":Spear.calibration(skeleton,player,pelvis),
			"staff":Staff.calibration(skeleton,player,pelvis),
			"maul":Maul.calibration(skeleton,player,pelvis),
			"wand":Wand.calibration(skeleton,player,pelvis),
			"review_joints":Reviewed.grip_joints(skeleton), "focus_pelvis_basis": SeedFocus.idle_hip_basis(skeleton, player),
			"rootblade":Rootblade.calibration(skeleton,player,pelvis),
		}
	var field: Dictionary={
		"scene":visual, "skeleton":skeleton, "player":player, "skill_poses":SKILL_POSES[kind], "soles":soles,
		"left":socket(skeleton,"l"), "right":socket(skeleton,"r"), "gait":0.0,
		"reviewed": {}, "focus": {}, "pelvis":pelvis, "carry": {}, "ready_elapsed": 0.0, "carry_form": "",
	}
	field.merge(model_grips[kind].duplicate(true))
	cache_staff_releases(field,kind)
	Reviewed.cache_releases(field, kind)
	SeedFocus.cache_contacts(field, kind)
	Wand.cache_releases(skeleton,player,field.pelvis,field.wand,kind)
	return field


static func socket(skeleton: Skeleton3D, side: String) -> Dictionary:
	var bone := skeleton.find_bone("hand_"+side)
	var wrist := skeleton.get_bone_global_rest(bone)
	var middle := skeleton.get_bone_global_rest(skeleton.find_bone("middle_01_"+side))
	return {"bone":bone,"point":wrist.affine_inverse()*wrist.origin.lerp(middle.origin,.57)}


static func hand(actor: Dictionary, left: bool) -> Vector3:
	var field: Dictionary = actor.field_rig
	if field.reviewed.has("form"):
		return field.skeleton.to_global(Reviewed.grip_center(field,field.reviewed.form,left))
	var grips: Dictionary=field.staff if field.get("staff_active",false) else field.maul if field.get("maul_active",false) else field.spear if field.get("spear_active",false) else field
	var anchor: Dictionary = grips.left if left else grips.right
	if not left and field.get("wand_active",false):anchor=field.wand.right
	if not left and field.get("rootblade_active",false):anchor=field.rootblade.right
	var skeleton: Skeleton3D = field.skeleton
	return skeleton.to_global(skeleton.get_bone_global_pose(anchor.bone) * anchor.point)


static func weapon_orientation(actor: Dictionary, form: String, phase: float, active: bool, yaw: float, motion: Dictionary) -> Basis:
	if form in ["wand","threadbloom"] and actor.field_rig.get("wand_active",false):
		var field: Dictionary=actor.field_rig
		var skeleton: Skeleton3D=field.skeleton
		return (skeleton.global_basis*skeleton.get_bone_global_pose(field.wand.right.bone).basis*Basis(field.wand.mount)).orthonormalized()
	if form=="staff" and actor.field_rig.get("staff_active",false):
		return (actor.field_rig.skeleton.global_basis*Basis(actor.field_rig.staff_sample.weapon)).orthonormalized()
	if form=="hammer" and actor.field_rig.get("maul_active",false):
		return (actor.field_rig.skeleton.global_basis*Basis(actor.field_rig.maul_sample.weapon)).orthonormalized()
	if form=="spear" and actor.field_rig.get("spear_active",false):
		return (actor.field_rig.skeleton.global_basis*Basis(actor.field_rig.spear_sample.weapon)).orthonormalized()
	if form=="blade" and actor.field_rig.get("rootblade_active",false):
		var field: Dictionary=actor.field_rig
		var skeleton: Skeleton3D=field.skeleton
		return (skeleton.global_basis*skeleton.get_bone_global_pose(field.rootblade.right.bone).basis*Basis(field.rootblade.mount)).orthonormalized()
	return WeaponPoses.orientation("wand" if form=="threadbloom" else form,phase,active,yaw,motion)


static func animate(actor: Dictionary, active: bool, phase: float, form: String, motion: Dictionary, delta: float) -> void:
	var field: Dictionary = actor.field_rig
	var skeleton: Skeleton3D = field.skeleton
	var carry: Dictionary = field.carry
	if active and form=="scythe" and field.carry_form==form and not motion.get("ability",false):
		Reviewed.scythe_pickup(field,motion,phase)
	if active or field.carry_form != form:
		field.carry_form = form
		field.ready_elapsed = 0.0
		carry.clear()
	else:
		field.ready_elapsed = minf(READY_HOLD_SECONDS,field.ready_elapsed+maxf(0.0,delta))
	var lower_weapon: bool = not active and (WeaponPoses.DEFINITIONS.has(form) or form=="threadbloom") and field.ready_elapsed >= READY_HOLD_SECONDS
	# Sample the final ready grip once. After that, locomotion owns the arms and
	# torso. The holding wrist and fingers keep the reviewed grip on the prop.
	field.at_ease = lower_weapon and carry.has("grip_rotations")
	pose_equipped(actor,active,phase,"" if field.at_ease else form,motion,delta)
	if lower_weapon and not field.at_ease:
		var grip_rotations := {}
		for side in ["l","r"]:
			if form!="knives" and side!=("l" if form=="bow" else "r"):
				continue
			var wrist := skeleton.find_bone("hand_"+side)
			if form in ["bell","censer"]:
				carry.ready_palm = skeleton.get_bone_global_pose(wrist).basis.orthonormalized()
			grip_rotations[wrist] = skeleton.get_bone_pose_rotation(wrist)
			var joints := skeleton.get_bone_children(wrist)
			while not joints.is_empty():
				var joint := joints[-1]
				joints.resize(joints.size()-1)
				grip_rotations[joint] = skeleton.get_bone_pose_rotation(joint)
				joints.append_array(skeleton.get_bone_children(joint))
		carry.grip_rotations = grip_rotations


static func pose_equipped(actor: Dictionary, active: bool, phase: float, form: String, motion: Dictionary, delta: float) -> void:
	var field: Dictionary = actor.field_rig
	var skeleton: Skeleton3D = field.skeleton
	var skill_rotations := {}
	if active and motion.get("ability", false):
		var library: AnimationLibrary = field.skill_poses
		var name := StringName(motion.get("clip", ""))
		var skill := library.get_animation(name if library.has_animation(name) else &"Cast")
		for track in skill.get_track_count():
			var joint := skeleton.find_bone(skill.track_get_path(track).get_subname(0))
			skill_rotations[joint] = skill.rotation_track_interpolate(track, clampf(phase, 0.0, 1.0))
	var old_pose: Array[Quaternion] = []
	var old_hips := skeleton.get_bone_pose_position(field.pelvis)
	# Weight transfer runs after gait blending. Never blend the planted pose
	# back into the next input, even on a cast or weapon swap.
	if field.has("gesture_base"):
		old_pose = field.gesture_base.rotations
		old_hips = field.gesture_base.hips
		field.erase("gesture_base")
	elif field.has("bulwark_base"):
		old_pose = field.bulwark_base.rotations
		old_hips = field.bulwark_base.hips
		field.erase("bulwark_base")
	else:
		for index in skeleton.get_bone_count():
			old_pose.append(skeleton.get_bone_pose_rotation(index))
	var locomotion := Locomotion.pose(actor,field,delta)
	var carry_grip: Dictionary = field.carry.get("grip_rotations",{})
	var spear_basic := form=="spear" and not bool(motion.get("ability",false))
	field.spear_active=spear_basic
	var staff_basic := form=="staff" and not bool(motion.get("ability",false))
	field.staff_active=staff_basic
	if not staff_basic:Staff.clear(field)
	var wand_basic := form in ["wand","threadbloom"] and not bool(motion.get("ability",false))
	field.wand_active=wand_basic
	if not wand_basic:Wand.clear(field)
	var reviewed_basic: bool = form in Reviewed.FORMS and not bool(motion.get("ability",false)) and motion.get("clip","") not in ["Attack_knives_line","Attack_whip_sweep","Attack_scythe_line","Attack_bell_line","Attack_bell_sweep","Attack_censer_line"]
	if not reviewed_basic: field.reviewed.clear()
	var focus_basic := form == "orb" and not bool(motion.get("ability", false))
	if not focus_basic: field.focus.clear()
	var maul_basic := form=="hammer" and not bool(motion.get("ability",false))
	field.maul_active=maul_basic
	if not maul_basic:Maul.clear(field)
	var rootblade_basic := form=="blade" and not bool(motion.get("ability",false))
	var bulwark_basic := form=="bulwark" and not bool(motion.get("ability",false))
	field.rootblade_active=rootblade_basic
	var basic_stance := not bool(motion.get("ability",false)) and WeaponPoses.procedural_stance(form)
	var constrained_pose := not bool(motion.get("ability",false)) and WeaponPoses.DEFINITIONS.has(form) and (active or not WeaponPoses.relaxed_carry(form))
	var body_pose := WeaponPoses.body_pose(form,phase,active) if not bool(motion.get("ability",false)) else Vector2.ZERO
	var native_action: Array[Quaternion] = []
	if reviewed_basic:
		native_action = Reviewed.sample(field,form,motion,phase,active,delta,field.ready_elapsed/READY_HOLD_SECONDS)
		body_pose = Vector2.ZERO
	if focus_basic:
		native_action = SeedFocus.sample(field, motion, phase, active, delta)
	var wand_pose: Dictionary={}
	if wand_basic:
		var tethering:bool=form=="threadbloom" and motion.get("maintaining",false)
		var wand_phase:=phase
		var wand_attacking:=active
		if tethering:
			field.threadbloom_lift=move_toward(float(field.get("threadbloom_lift",0.0)),float(Wand.Motion.profile("wand").release),maxf(0.0,delta)*3.0)
			wand_phase=float(field.threadbloom_lift)
		else:
			field.erase("threadbloom_lift")
			if form=="threadbloom" and motion.has("maintaining") and motion.get("delivery","")=="tether":wand_attacking=false
		wand_pose=Wand.pose(field,motion,wand_phase,wand_attacking,delta)
		native_action=wand_pose.rotations
		body_pose=Vector2.ZERO
	var rootblade_pose: Dictionary={}
	if rootblade_basic:
		rootblade_pose=Rootblade.pose(field,motion,phase,active,delta,locomotion.rotations)
		native_action=rootblade_pose.rotations
	else:
		Rootblade.clear(field)
	if active and not bool(motion.get("ability",false)) and not reviewed_basic and not focus_basic and not wand_basic and not maul_basic and not spear_basic and not rootblade_basic and not staff_basic and not bulwark_basic:
		native_action=WeaponAnimation.pose(field,form,phase,int(motion.get("combo",0)),locomotion.rotations,str(motion.get("clip","")))
	if spear_basic:
		native_action=Spear.rotations(field,motion,phase,active,locomotion.rotations)
		body_pose=Vector2.ZERO
	if maul_basic:
		native_action=Maul.rotations(field,motion,phase,active,locomotion.rotations,delta)
		body_pose=Vector2.ZERO
	if staff_basic:
		native_action=Staff.rotations(field,motion,phase,active,locomotion.rotations,delta)
		body_pose=Vector2.ZERO
	var global_bases: Array[Basis] = []
	var pose_blend := 1.0-exp(-20.0*maxf(delta,0))
	skeleton.set_bone_pose_position(field.pelvis,old_hips.lerp(locomotion.pelvis,pose_blend))
	# Imported attacks replace upper-body rotations only; locomotion keeps the legs.
	var action_weight := smoothstep(0.0,.16,phase)*(1.0-smoothstep(.78,1.0,phase)) if active else 0.0
	if wand_basic:action_weight=float(wand_pose.weight)
	if rootblade_basic:action_weight=float(rootblade_pose.weight)
	for index in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(index)
		var parent_basis := global_bases[parent] if parent>=0 else Basis.IDENTITY
		var rotation: Quaternion = locomotion.rotations[index]
		if index==int(field.pelvis):
			var turn := parent_basis.inverse()*Basis(Vector3.UP,float(locomotion.yaw))*parent_basis
			rotation = turn.get_rotation_quaternion()*rotation
		var bone_name := skeleton.get_bone_name(index)
		var native_bone := not native_action.is_empty() and WeaponAnimation.upper_body(bone_name)
		# Constrained grips solve these joints below. Imported arm twists would fight
		# that solution; retain native torso/free-arm motion and locomotion wrists.
		var grip_joint := not reviewed_basic and not wand_basic and not maul_basic and not spear_basic and not staff_basic and constrained_pose and grip_controls_joint(form,bone_name)
		var has_action := action_weight>0.0 and not basic_stance and not grip_joint and (native_bone or skill_rotations.has(index))
		if has_action:
			var action_pose: Quaternion
			if native_bone:
				action_pose=native_action[index]
			else:
				var goal: Basis = Basis(skill_rotations[index])
				action_pose=(parent_basis.inverse()*goal).orthonormalized().get_rotation_quaternion()
			rotation = rotation.slerp(action_pose,action_weight)
		var body_weight := .45 if bone_name=="spine_01" else .55 if bone_name=="spine_03" else -1.0 if bone_name=="neck_01" else 0.0
		if body_weight!=0.0 and not body_pose.is_zero_approx():
			var adjustment := Basis(Vector3.UP,body_pose.x*body_weight)*Basis(Vector3.RIGHT,body_pose.y*body_weight)
			rotation=(parent_basis.inverse()*adjustment*parent_basis).get_rotation_quaternion()*rotation
		# IK needs a fresh input pose, never a blend containing last frame's IK
		# rotations. Feeding that result back accumulates wrist twist.
		rotation = native_action[index] if (spear_basic or maul_basic or staff_basic) and WeaponAnimation.upper_body(bone_name) else rotation.normalized() if grip_joint else old_pose[index].slerp(rotation,lerpf(pose_blend,1.0,action_weight) if has_action else pose_blend).normalized()
		if rootblade_basic and WeaponAnimation.upper_body(bone_name) and bone_name.ends_with("_r"):
			var target: Quaternion=field.rootblade.ready[index].slerp(native_action[index],action_weight)
			rotation=old_pose[index].slerp(target,lerpf(pose_blend,1.0,action_weight)).normalized()
		if (maul_basic or staff_basic) and bone_name=="spine_01":
			# Keep the reviewed torso/grip direction while locomotion turns the hips.
			rotation=(parent_basis.inverse()*(field.staff if staff_basic else field.maul).pelvis_basis*Basis(rotation)).orthonormalized().get_rotation_quaternion()
		if wand_basic and WeaponAnimation.upper_body(bone_name) and bone_name.ends_with("_r"):
			var target: Quaternion=field.wand.ready[index].slerp(native_action[index],action_weight)
			rotation=old_pose[index].slerp(target,pose_blend if form=="threadbloom" else lerpf(pose_blend,1.0,action_weight)).normalized()
		if (focus_basic or reviewed_basic) and WeaponAnimation.upper_body(bone_name):
			rotation = native_action[index]
		if (wand_basic or focus_basic or reviewed_basic) and bone_name=="spine_01":
			rotation=(parent_basis.inverse()*(field.focus_pelvis_basis if focus_basic or reviewed_basic else field.wand.pelvis_basis)*Basis(rotation)).orthonormalized().get_rotation_quaternion()
		if reviewed_basic and field.reviewed.has("pickup") and field.reviewed.pickup.bones.has(index):
			var entry: Dictionary = field.reviewed.pickup
			rotation = Quaternion(entry.bones[index]).slerp(rotation,entry.weight)
		if reviewed_basic and form=="scythe" and bone_name=="spine_01":
			# Start on the previous shoulder pose, then turn with the hands.
			var turn := Basis(Vector3.UP,.64*float(field.reviewed.sweep_turn))
			rotation = (parent_basis.inverse()*turn*parent_basis*Basis(rotation)).orthonormalized().get_rotation_quaternion()
		if field.at_ease and field.carry_form=="scythe" and WeaponAnimation.upper_body(bone_name):
			rotation = old_pose[index].slerp(locomotion.rotations[index],1.-exp(-8.*maxf(delta,0.))).normalized()
		if field.at_ease and carry_grip.has(index):rotation=carry_grip[index]
		skeleton.set_bone_pose_rotation(index,rotation)
		global_bases.append(parent_basis*Basis(rotation))
	skeleton.force_update_all_bone_transforms()
	# With one hand free, let the curved head hang under the shaft.
	# Turn the holding wrist so the grip stays fixed through locomotion.
	if field.at_ease and field.carry_form=="scythe" and field.carry.has("primary_mount"):
		var wrist: int = field.right.bone
		var rest := skeleton.get_bone_global_pose(wrist)
		var grip: Basis = field.carry.primary_mount.basis.orthonormalized()
		var shaft := (rest.basis*grip).y
		shaft.y = clampf(shaft.y*.4,.06,.24)
		shaft = shaft.normalized()
		var down := Vector3.DOWN.slide(shaft).normalized()
		var palm := Basis(down,shaft,down.cross(shaft))*grip.transposed()
		field.carry.lowering = minf(1.,float(field.carry.get("lowering",0.))+delta/.28)
		set_world_rotation(skeleton,wrist,rest.basis.orthonormalized().slerp(palm,smoothstep(0.,1.,field.carry.lowering)))
		skeleton.force_update_all_bone_transforms()
	# Keep the actual grip rigid. Relax the elbow outside the thigh and let
	# the weight under the handle swing slightly with the walking arm.
	if field.at_ease and field.carry_form in ["bell","censer"] and field.carry.has("primary_mount"):
		for index in skeleton.get_bone_count():
			old_pose[index] = skeleton.get_bone_pose_rotation(index)
		field.gesture_base = {"rotations":old_pose,"hips":skeleton.get_bone_pose_position(field.pelvis)}
		var wrist: int = field.right.bone
		var rest := skeleton.get_bone_global_pose(wrist)
		var grip: Transform3D = field.carry.primary_mount
		var swing := clampf(rest.origin.z*.84,-.27,.31)
		var axis := Basis(Vector3.RIGHT,swing)*Basis(Vector3.FORWARD,.105)
		# Keep the ready grip's yaw, avoiding a twist about the loop.
		var palm: Basis = field.carry.ready_palm
		var hanging := (palm*grip.basis).y.normalized()
		var goal := Basis(Quaternion(hanging,axis.y))*palm
		set_world_rotation(skeleton,wrist,goal)
		var point := rest.origin
		point.x = minf(point.x,-.42)
		point.y += .035
		point.z += .13
		pose_hand(skeleton,{"bone":wrist,"point":Vector3.ZERO},skeleton.to_global(point),Vector3(-.6,-.23,-1.),1.,true)
		skeleton.force_update_all_bone_transforms()
	if bulwark_basic:
		var pressing: bool = active and motion.get("maintaining",true) and motion.get("equipped",true)
		var elapsed := maxf(delta, 0.0)
		var amount := move_toward(float(field.get("bulwark_present",0.0)), float(pressing), elapsed / (.15 if pressing else .26))
		field.bulwark_present = amount
		# Release unwinds the last visible push, never a new phase from a
		# pending swing. Fade the stance out separately when taking a stride.
		if pressing:
			field.bulwark_phase = phase
			field.bulwark_step = maxi(1, int(motion.get("combo",1)))
		if amount > 0.0:
			var still := 1.0 - smoothstep(.10, 1.35, float(actor.get("speed",0.0)))
			field.bulwark_plant = move_toward(float(field.get("bulwark_plant",still)), still, elapsed * 7.0)
			for index in skeleton.get_bone_count():
				old_pose[index] = skeleton.get_bone_pose_rotation(index)
			field.bulwark_base = {"rotations":old_pose, "hips":skeleton.get_bone_pose_position(field.pelvis)}
			pose_bulwark(actor, smoothstep(0.,1.,amount), field.bulwark_phase)
			skeleton.force_update_all_bone_transforms()
		else:
			field.erase("bulwark_phase")
			field.erase("bulwark_step")
			field.erase("bulwark_plant")
	elif field.has("bulwark_present"):
		field.erase("bulwark_present")
		field.erase("bulwark_phase")
		field.erase("bulwark_step")
		field.erase("bulwark_plant")
	var hand_travel := Vector3.ZERO
	if active and not bulwark_basic and not motion.get("ability",false) and motion.get("equipped",true):
		hand_travel = accent_attack(actor,form,phase,motion,old_pose)
	var lowest := INF
	for sole in field.soles:
		lowest = minf(lowest,(skeleton.get_bone_global_pose(sole.bone)*sole.point).y)
	# Keep the authored flight phase. Ground correction only lifts a penetrating sole.
	var penetration := maxf(0.0,-lowest*actor.model.scale.y)
	field.floor_lift=maxf(penetration,move_toward(float(field.get("floor_lift",0.0)),0.0,3.5*delta))
	actor.model.position.y=field.floor_lift
	if bulwark_basic: return
	if reviewed_basic and form=="knives" and active and motion.get("equipped",true):
		Talons.lead_swipe(actor,phase,motion)
	if not WeaponPoses.DEFINITIONS.has(form) or (active and bool(motion.get("ability",false))):
		return
	if staff_basic:
		pose_staff_hands(skeleton,field,hand_travel)
		return
	if maul_basic:
		pose_maul_hands(skeleton,field)
		return
	if spear_basic:
		pose_spear_hands(skeleton,field,motion,phase,active)
		return
	if rootblade_basic:
		return
	if reviewed_basic and form in ["bow","crossbow","scythe"]:
		# Preserve the reviewed elbow plane and finger rotations. Correct only the
		# small reach difference between the mannequin and the two traveller rigs.
		var support_left := form!="bow"
		var wrist: int=field.left.bone if support_left else field.right.bone
		var support := Reviewed.grip_center(field,form,support_left)
		var socket_point := skeleton.get_bone_global_pose(wrist).affine_inverse()*support
		var mount := Reviewed.mount(field,not support_left)
		var local: Vector3
		if form=="scythe":
			local = Reviewed.sampled_point(field.reviewed,Reviewed.SCYTHE_SUPPORT)
		else:
			var prop_scale := Reviewed.BOW_SCALE if form=="bow" else Reviewed.HELD_SCALE
			local = Reviewed.sampled_point(field.reviewed,Reviewed.SUPPORT_HAND)/prop_scale
		var target := mount * local
		# A relaxed scythe is carried one-handed. Let the other hand
		# close on the shaft as it comes up, ahead of the cutting interval.
		var support_weight := 1.
		if form=="scythe" and field.reviewed.has("pickup") and field.reviewed.pickup.relaxed:
			support_weight = smoothstep(0.,.28,phase)
		if form=="scythe" and field.reviewed.returning:
			# Let the moving hand yield as the rear arm nears full extension.
			# Translate the rigid shaft with it, keeping both grips on the wood.
			var elbow := skeleton.get_bone_parent(wrist)
			var pivot := skeleton.get_bone_global_pose(skeleton.get_bone_parent(elbow)).origin
			var joint := skeleton.get_bone_global_pose(elbow).origin
			var hand := skeleton.get_bone_global_pose(wrist)
			var reach := pivot.distance_to(joint)+joint.distance_to(hand.origin)-.005
			var offset := skeleton.to_local(target)-hand.basis*socket_point-pivot
			if offset.length()>reach:
				var primary: int = field.right.bone
				var point := skeleton.get_bone_global_pose(primary).origin+offset.limit_length(reach)-offset
				pose_hand(skeleton,{"bone":primary,"point":Vector3.ZERO},skeleton.to_global(point),Vector3.ZERO,support_weight,true)
				target = Reviewed.mount(field,false)*local
		pose_hand(skeleton,{"bone":wrist,"point":socket_point},target,Vector3.ZERO,support_weight,true)
	if reviewed_basic and form=="fan" and active:
		# Retarget the reviewed arm motion to a forward, upright instrument
		# so the free hand can sweep the strings without crossing the torso.
		var amount:=smoothstep(.08,.28,phase)*(1.0-smoothstep(.54,.94,phase))
		var right:int=field.right.bone
		var right_socket:=skeleton.get_bone_global_pose(right).affine_inverse()*Reviewed.grip_center(field,form,false)
		pose_hand(skeleton,{"bone":right,"point":right_socket},Reviewed.lyre_grip_target(skeleton),Vector3.ZERO,amount,true)
		var wrist:int=field.left.bone
		var left_socket:=skeleton.get_bone_global_pose(wrist).affine_inverse()*Reviewed.grip_center(field,form,true)
		var mount:=Reviewed.mount(field,false)
		var strum:=smoothstep(.23,.52,phase)
		var target:=mount*WeaponModels.LYRE_STRUM_FIRST.lerp(WeaponModels.LYRE_STRUM_LAST,strum)
		pose_hand(skeleton,{"bone":wrist,"point":left_socket},target,Vector3.ZERO,amount,true)
	if wand_basic or focus_basic or reviewed_basic:return
	pose_weapon_hands(actor,skeleton,field,form,phase,active,motion,action_weight)


static func pose_maul_hands(skeleton: Skeleton3D, field: Dictionary) -> void:
	var sample: Dictionary=field.maul_sample
	var grips: Dictionary=field.maul
	for side in ["right","left"]:
		set_world_rotation(skeleton,grips[side].bone,Basis(sample[side])*Basis(grips[side].alignment))
	var wrist: int=grips.right.bone
	var elbow:=skeleton.get_bone_parent(wrist)
	var shoulder:=skeleton.get_bone_parent(elbow)
	var arm_length:=skeleton.get_bone_global_rest(shoulder).origin.distance_to(skeleton.get_bone_global_rest(elbow).origin)+skeleton.get_bone_global_rest(elbow).origin.distance_to(skeleton.get_bone_global_rest(wrist).origin)
	var center:=shoulder_position(skeleton,grips.right).lerp(shoulder_position(skeleton,grips.left),.5)
	var offset: Vector3=(Vector3(sample.right_point)-Vector3(sample.shoulder_center))*arm_length/float(sample.arm_length)
	var palm:=center+skeleton.global_basis*offset
	var separation: Vector3=skeleton.global_basis*Basis(sample.weapon).y*(float(sample.left_grip)-float(sample.right_grip))*Polearms.SCALE
	# Use the reviewed elbow planes, including the low, forward-pointing left
	# forearm in the sweep return. Do not borrow the spear's extra guiding offset.
	hold_pair(skeleton,grips,palm,separation,1.0,sample.right_elbow,sample.left_elbow)


static func pose_spear_hands(skeleton: Skeleton3D, field: Dictionary, motion: Dictionary, phase: float, active: bool) -> void:
	var sample:=Spear.sample(field,motion,phase,active)
	field.spear_sample=sample
	var grips: Dictionary=field.spear
	for side in ["right","left"]:
		set_world_rotation(skeleton,grips[side].bone,Basis(sample[side])*Basis(grips[side].alignment))
	# Fit the authored palm path to the target arm length. Local rotation
	# retargeting alone distorts the regrip on the differently proportioned rigs.
	var wrist: int=grips.right.bone
	var elbow:=skeleton.get_bone_parent(wrist)
	var shoulder:=skeleton.get_bone_parent(elbow)
	var arm_length:=skeleton.get_bone_global_rest(shoulder).origin.distance_to(skeleton.get_bone_global_rest(elbow).origin)+skeleton.get_bone_global_rest(elbow).origin.distance_to(skeleton.get_bone_global_rest(wrist).origin)
	var center:=shoulder_position(skeleton,grips.right).lerp(shoulder_position(skeleton,grips.left),.5)
	var shoulder_width:=shoulder_position(skeleton,grips.right).distance_to(shoulder_position(skeleton,grips.left))
	var offset: Vector3=Vector3(sample.rear_point)-Vector3(sample.shoulder_center)
	offset*=arm_length/float(sample.arm_length)
	var rear: Vector3=center+skeleton.global_basis*offset
	var separation: Vector3=skeleton.global_basis*Basis(sample.weapon).y*(float(sample.front_grip)-float(sample.rear_grip))*Polearms.SCALE
	# The guiding arm crosses to the shaft. Preserve its authored bend while
	# allowing the broader game torso the extra clearance the mannequin lacks.
	var left_pole: Vector3=sample.left_elbow+Vector3.BACK*shoulder_width*Spear.GUIDING_ELBOW_FORWARD_SHOULDERS
	hold_pair(skeleton,grips,rear,separation,1.0,sample.right_elbow,left_pole)


static func grip_controls_joint(form: String, bone: String) -> bool:
	if form in ["blade","knives"]:
		return false
	if not (bone.begins_with("clavicle_") or bone.begins_with("upperarm_") or bone.begins_with("lowerarm_") or bone.begins_with("hand_")):
		return false
	return bone.ends_with("_r") or form in ["spear","hammer","scythe","orb","bow","crossbow"]


static func pose_weapon_hands(actor: Dictionary, skeleton: Skeleton3D, field: Dictionary, form: String, phase: float, active: bool, motion: Dictionary, action_weight: float) -> void:
	if not active and WeaponPoses.relaxed_carry(form):
		return
	var yaw := float(motion.get("aim_yaw",actor.model.rotation.y))
	var aim := Basis(Vector3.UP,yaw)
	var center := shoulder_position(skeleton,field.left).lerp(shoulder_position(skeleton,field.right),.5)
	var orientation := WeaponPoses.orientation(form,phase,active,yaw,motion)
	if form=="bow":
		var release := float(motion.get("contact",.55))
		var draw := smoothstep(0.0,release,phase) if active and phase<release else 1.0-smoothstep(release,release+.08,phase) if active else 0.0
		# Bow and draw hand share the same string plane, including the ready pose.
		var bow_hand := center+aim*WeaponPoses.BOW_DRAW
		var string_offset := orientation*Vector3(0,0,-.20-.25*draw)*Polearms.SCALE
		hold_pair(skeleton,field,bow_hand+string_offset,-string_offset,action_weight,Vector3(-1,-.1,-.35),Vector3(1,-.15,.55))
	elif form=="crossbow":
		var rear := center+aim*Vector3(-.075,-.20,.18)
		hold_pair(skeleton,field,rear,orientation*WeaponModels.ARBALEST_SUPPORT*Polearms.SCALE,1.0)
	elif Polearms.WEAPONS.has(form):
		hold_polearm(actor,skeleton,field,form,phase,active,motion,action_weight if WeaponPoses.relaxed_carry(form) else 1.0)
	elif form in ["staff","wand"]:
		var profile: Dictionary = preload("res://weapon_motion.gd").profile(form)
		var ground: Vector3 = actor.model.get_parent_node_3d().global_position
		var emitter := ground+aim*Vector3(0,float(profile.height),float(profile.muzzle_forward))
		var target: Vector3 = emitter-orientation*WeaponModels.SPELL_TIPS[form]*Polearms.SCALE
		pose_hand(skeleton,field.right,(center+aim*WeaponPoses.CARRY_RIGHT).lerp(target,WeaponPoses.pulse(form,phase,active)),Vector3(-1,-.7,-.2),1.0)
	elif form in ["ring","whip","bell","censer","fan"]:
		var target := center+aim*WeaponPoses.hand_offset(form,phase,active,int(motion.get("combo",0)))
		pose_hand(skeleton,field.right,target,Vector3(-1,-.2,.6),action_weight)
	else:
		if not WeaponPoses.relaxed_carry(form):
			pose_hand(skeleton,field.right,center+aim*WeaponPoses.CARRY_RIGHT,Vector3(-1,-.65,-.2),1.0-action_weight)
	if form not in ["bow","crossbow","orb","spear","hammer","scythe"] and not WeaponPoses.relaxed_carry(form):
		pose_hand(skeleton,field.left,center+aim*WeaponPoses.CARRY_LEFT,Vector3(1,-.65,-.2),1.0-action_weight)


static func hold_polearm(actor: Dictionary, skeleton: Skeleton3D, field: Dictionary, form: String, phase: float, active: bool, motion: Dictionary, weight: float) -> void:
	var yaw := float(motion.get("aim_yaw",actor.model.rotation.y))
	var pose := WeaponPoses.orientation(form,phase,active,yaw,motion)
	var separation := pose.y*Polearms.SCALE*Polearms.support_distance(form,phase,active,motion)
	var middle := shoulder_position(skeleton,field.right).lerp(shoulder_position(skeleton,field.left),.5)
	var desired := middle+Polearms.grip_target(form,phase,active,yaw)
	# Keep some of the authored strike's hand travel while the paired grips share one shaft.
	if form in ["spear","scythe"]:
		hold_pair(skeleton,field,desired,separation,weight,Vector3(-1,-.35,-.3),Vector3(.6,-.4,.7))
	else:
		hold_pair(skeleton,field,desired,separation,weight)


static func hold_pair(skeleton: Skeleton3D, field: Dictionary, desired: Vector3, separation: Vector3, weight: float, right_elbow := Vector3(-1,-.78,-.24), left_elbow := Vector3(1,-.78,-.24)) -> void:
	var offset := skeleton.global_basis.inverse()*separation
	var rear:=WeaponAnimation.fit_grip_pair(skeleton.to_local(desired),offset,palm_reach(skeleton,field.right),palm_reach(skeleton,field.left))
	pose_hand(skeleton,field.right,skeleton.to_global(rear),right_elbow,weight)
	pose_hand(skeleton,field.left,skeleton.to_global(rear+offset),left_elbow,weight)


static func palm_reach(skeleton: Skeleton3D, palm: Dictionary) -> Vector4:
	var elbow := skeleton.get_bone_parent(palm.bone)
	var shoulder := skeleton.get_bone_parent(elbow)
	var a := skeleton.get_bone_global_pose(shoulder)
	var b := skeleton.get_bone_global_pose(elbow)
	var c := skeleton.get_bone_global_pose(palm.bone)
	var center: Vector3 = a.origin+c.basis*palm.point
	var reach := a.origin.distance_to(b.origin)+b.origin.distance_to(c.origin)-.025
	return Vector4(center.x,center.y,center.z,reach)


static func shoulder_position(skeleton: Skeleton3D, palm: Dictionary) -> Vector3:
	var upper_arm := skeleton.get_bone_parent(skeleton.get_bone_parent(palm.bone))
	return skeleton.to_global(skeleton.get_bone_global_pose(upper_arm).origin)

# Each clip carries two approaches and recoveries. Keep the replicated clip's
# handedness even when an intervening cast advances the pose sequence.
# A pair of spine angles per pass (pitch, twist, bank in radians), and the
# stationary lead step (width, forward distance in rig metres). Negative
# width takes the step on the other boot.
const ATTACK_ACCENTS := {
	"Attack_maul_overhead": [
		Vector3(-.23,.15,.08), Vector3(.24,.08,-.08),
		Vector3(-.35,-.15,-.14), Vector3(.34,-.16,.11), Vector2.ZERO],
	"Attack_maul_sweep": [
		Vector3(.03,.31,.12), Vector3(.15,-.24,-.12),
		Vector3(.18,.44,-.10), Vector3(.03,-.41,.10), Vector2.ZERO],
	"Attack_staff_forward": [
		Vector3(-.16,-.17,-.08), Vector3(.18,.13,.11),
		Vector3(.09,.21,.15), Vector3(-.14,-.13,-.12), Vector2.ZERO],
	"Attack_staff_side": [
		Vector3(.08,-.29,-.14), Vector3(.08,.33,.16),
		Vector3(-.20,-.12,.14), Vector3(.21,.13,-.14), Vector2.ZERO],
	"Attack_focus_push": [
		Vector3(.24,.11,-.05), Vector3(-.15,.16,-.07),
		Vector3(-.17,.18,-.09), Vector3(.25,-.15,.14), Vector2(.05,.14)],
	"Attack_focus_gather": [
		Vector3(-.20,-.19,.14), Vector3(.17,-.19,-.16),
		Vector3(.22,-.26,.12), Vector3(-.17,-.10,.12), Vector2(-.08,.10)],
	"Attack_bow_upright": [
		Vector3(.12,-.23,-.05), Vector3(-.14,.11,-.09),
		Vector3(.23,.11,-.18), Vector3(-.04,-.21,.13), Vector2(.12,.08)],
	"Attack_bow_canted": [
		Vector3(-.09,-.15,.22), Vector3(.14,.15,-.17),
		Vector3(.17,-.27,.09), Vector3(-.17,.04,.11), Vector2(.09,.14)],
	"Attack_crossbow_raised": [
		Vector3(.09,.17,-.11), Vector3(-.20,-.15,-.06),
		Vector3(.18,-.14,.10), Vector3(-.11,.12,.14), Vector2(.06,.12)],
	"Attack_crossbow_low": [
		Vector3(.19,-.15,-.14), Vector3(-.11,.20,.13),
		Vector3(.12,.15,.16), Vector3(-.22,-.07,-.17), Vector2(.11,.08)],
	"Attack_ring_sidearm": [
		Vector3(.10,-.43,-.18), Vector3(.14,.40,.19),
		Vector3(-.13,-.31,.12), Vector3(.27,.27,-.10), Vector2(.10,.19)],
	"Attack_ring_rising": [
		Vector3(.29,-.19,.15), Vector3(-.24,.25,-.12),
		Vector3(.14,-.39,-.19), Vector3(-.13,.39,.14), Vector2(.07,.21)],
	"Attack_knives_right": [
		Vector3(.09,-.20,-.15), Vector3(.19,.27,.11),
		Vector3(-.06,-.31,.11), Vector3(.09,.34,-.12), Vector2(-.06,.23)],
	"Attack_knives_left": [
		Vector3(.09,.20,.15), Vector3(.19,-.27,-.11),
		Vector3(-.06,.31,-.11), Vector3(.09,-.34,.12), Vector2(.06,.23)],
	"Attack_scythe_crossing": [
		Vector3(.07,-.26,-.04), Vector3(.07,.13,.025),
		Vector3(.13,-.39,-.03), Vector3(.03,.235,.01), Vector2(.095,.095)],
	"Attack_scythe_return": [
		Vector3(.07,.26,.04), Vector3(.07,-.13,-.025),
		Vector3(.13,.39,.03), Vector3(.03,-.235,-.01), Vector2(-.095,.095)],
	"Attack_whip_forehand": [
		Vector3(-.13,-.26,-.16), Vector3(.23,.27,.12),
		Vector3(.18,-.15,.09), Vector3(-.12,.15,-.13), Vector2(.04,.18)],
	"Attack_whip_backhand": [
		Vector3(.14,.30,.12), Vector3(-.10,-.31,-.12),
		Vector3(-.17,.19,-.18), Vector3(.19,-.26,.10), Vector2(-.08,.13)],
	"Attack_bell_lift": [
		Vector3(.26,-.09,-.11), Vector3(-.23,.14,.14),
		Vector3(.14,.22,.19), Vector3(.18,-.16,-.09), Vector2(.04,.11)],
	"Attack_bell_outward": [
		Vector3(-.17,.21,.11), Vector3(.19,-.24,-.12),
		Vector3(.15,-.17,-.18), Vector3(-.09,.26,.13), Vector2(.12,.06)],
	"Attack_censer_forward": [
		Vector3(-.16,-.30,.17), Vector3(.22,.21,-.14),
		Vector3(.19,-.19,-.10), Vector3(-.18,.29,.10), Vector2(.04,.17)],
	"Attack_censer_diagonal": [
		Vector3(.19,.29,.21), Vector3(-.15,-.30,-.18),
		Vector3(-.16,.21,-.11), Vector3(.16,-.16,.15), Vector2(-.12,.06)],
	"Attack_fan_forehand": [
		Vector3(.10,-.22,-.16), Vector3(-.12,.19,.19),
		Vector3(-.12,-.11,.13), Vector3(.13,.27,-.12), Vector2(.08,.04)],
	"Attack_fan_backhand": [
		Vector3(-.11,.22,.17), Vector3(.15,-.22,-.12),
		Vector3(.18,.14,-.13), Vector3(-.09,-.26,.16), Vector2(-.08,.04)],
}

# Weight arrives ahead of the hands. Stay planted through release, then
# unwind as the foot returns. Never drive actor displacement from the rig.
static func attack_stance(form: String, clip: String, phase: float, second: bool) -> Dictionary:
	var style: Array = ATTACK_ACCENTS.get(clip,[])
	if style.is_empty(): return {}
	var contact := float(Motion.profile(form).release)
	var offset := phase-contact
	var prepare := contact * (.57 if second else .43)
	var loaded := smoothstep(0.,prepare,phase) * (1.-smoothstep(prepare,contact-.07,phase))
	var settle := .40
	match form:
		"hammer","censer": settle = .54
		"crossbow": settle = .21
		"bow","knives": settle = .30
	var tail := lerpf(contact,1.,settle)
	var follow := smoothstep(contact+.07,tail,phase)*(1.-smoothstep(tail,1.,phase))
	if form=="scythe":
		# Frames 15–25 of the 30-frame clip sweep the authored cutting
		# plane. Transfer the weight before and after that entire interval.
		loaded = smoothstep(0.,.16,phase)*(1.-smoothstep(.16,.36,phase))
		follow = smoothstep(.75,.87,phase)*(1.-smoothstep(.87,1.,phase))
	var index := 2 if second else 0
	var bend: Vector3 = style[index]*loaded + style[index+1]*follow
	var plant := smoothstep(0.,contact*.78,phase)*(1.-smoothstep(tail,1.,phase))
	var step: Vector2 = style[4]
	var shift := Vector3(-.22*bend.z,-.08*loaded-.06*follow,.27*bend.x)
	var turn := smoothstep(-.19,.19,offset)*2.-1.
	match form:
		"staff":
			# Draw the flower out to one side or lift it before the push.
			# Translate both palms together to keep the reviewed upright shaft.
			var side_cast := clip=="Attack_staff_side"
			var lift := .19 if side_cast == second else -.10
			var spread := -.23 if side_cast else .08
			return {"bend":bend,"grip":Vector3(spread,lift,.075)*loaded + Vector3(-spread*.65,-lift*.55,.08)*follow}
		"hammer":
			# Carry the weight through the strike instead of pulling up early.
			if clip=="Attack_maul_overhead":
				bend.x += .24*smoothstep(-.20,.04,offset)*(1.-smoothstep(.04,.45,offset))
			elif clip=="Attack_maul_sweep":
				bend += Vector3(.12,-.21*turn,-.09*turn)*plant
			return {"bend":bend}
		"scythe":
			# Settle into the starting leg, then carry the weight across
			# ahead of the hands. Keep the knees flexed on both sides.
			plant = smoothstep(0.,.21,phase)*(1.-smoothstep(.78,1.,phase))
			var across := smoothstep(.18,.69,phase)*2.-1.
			shift = Vector3(.115*signf(step.x)*across,-.115,.065)*plant
		"knives":
			var side := signf(step.x)
			bend += Vector3(.24,side*turn*-.21,-side*.14)*plant
			shift += Vector3(side*.085,-.115,.135)*plant
		"whip":
			bend.x += .19*plant
			shift += Vector3(.04,-.072,.125)*plant
		"bell":
			shift.y -= .10*loaded
		"orb":
			shift += Vector3(-.10 if clip=="Attack_focus_gather" else .035,-.065,0.)*loaded
		"ring":
			shift.z += .10*(follow-loaded)
		"crossbow","bow":
			shift.z -= (.105 if form=="crossbow" else .045)*follow
	var advance := Vector3(step.x,0.,step.y)*plant
	advance.y = .05*sin(PI*plant)
	return {"bend":bend,"plant":plant,"shift":shift,"lead":advance,"right":step.x<0.}

static func accent_attack(actor: Dictionary, form: String, phase: float, motion: Dictionary, old_pose: Array[Quaternion]) -> Vector3:
	var sequence := int(motion.get("combo",0))
	var field: Dictionary = actor.field_rig
	var rig: Skeleton3D = field.skeleton
	var bend := Vector3.ZERO
	var gesture := Vector3.ZERO
	var gather := 0.
	var stride := {}
	if form == "spear":
		if sequence <= 0 or not Spear.data.clips.has(motion.get("clip","")): return Vector3.ZERO
		stride = Spear.stance(motion,phase)
		bend = stride.bend
	elif form == "threadbloom":
		if not motion.get("maintaining",false): return Vector3.ZERO
		# Draw in a loop, lift the strand, then pluck it low. Each gesture
		# returns to the same hand position at the pulse boundary.
		var wave := sin(PI * phase)
		var amount := wave * wave
		match posmod(sequence-1,3):
			0:
				bend = Vector3(.16,-.30,-.11) * amount
				gesture = Vector3(.35,-.16,.34)
			1:
				bend = Vector3(-.26,.14,.21) * amount
				gesture = Vector3(-.12,.23,.39)
			2:
				bend = Vector3(.24,.29,-.14) * amount
				gesture = Vector3(.07,-.34,.35)
		gather = amount
		stride = {"plant":amount,"lead":Vector3.ZERO,
			"shift":Vector3(-bend.z*.23,-maxf(0.,bend.x)*.42,bend.x*.27)}
	else:
		if sequence<=0: return Vector3.ZERO
		stride = attack_stance(form,motion.get("clip",""),phase,(sequence-1)%4>=2)
		if stride.is_empty(): return Vector3.ZERO
		bend = stride.bend
		if form in ["ring","whip","bell","censer"]:
			# A free arm counterbalances the cast. Let the authored hand
			# take over before release, including the disc's return.
			var contact := float(Motion.profile(form).release)
			var pull := smoothstep(0.,contact*.5,phase)*(1.-smoothstep(contact*.5,contact-.07,phase))
			var reach := smoothstep(contact+.07,contact+.22,phase)*(1.-smoothstep(contact+.22,1.,phase))
			gather = maxf(pull,reach)
			match form:
				"ring": gesture = Vector3(.31,-.10,.33) if pull>reach else Vector3(.38,-.20,-.19)
				"whip": gesture = Vector3(.24,.08,.24) if pull>reach else Vector3(.12,-.06,.49)
				"bell": gesture = Vector3(.11,-.27,.26) if pull>reach else Vector3(.31,.10,.29)
				"censer": gesture = Vector3(.16,.01,.28) if pull>reach else Vector3(.38,-.24,.01)

	for index in rig.get_bone_count():
		old_pose[index] = rig.get_bone_pose_rotation(index)
	field.gesture_base = {"rotations":old_pose, "hips":rig.get_bone_pose_position(field.pelvis)}
	# A planted step offsets the animated ankle. Leave a moving gait alone.
	var planted := 1.-smoothstep(.1,1.35,float(actor.get("speed",0.)))
	if stride.has("lead") and planted > 0.:
		var left := rig.find_bone("foot_l")
		var right := rig.find_bone("foot_r")
		var a := rig.get_bone_global_pose(left).origin
		var b := rig.get_bone_global_pose(right).origin
		if stride.get("right",false):
			b += stride.lead * planted
		else:
			a += stride.lead * planted
		var shift: Vector3 = stride.shift * planted
		var leg_weight := smoothstep(0.,.08,stride.plant*planted)
		var local := rig.get_bone_global_pose(rig.get_bone_parent(field.pelvis)).basis.inverse() * shift
		rig.set_bone_pose_position(field.pelvis, field.gesture_base.hips + local)
		pose_hand(rig, {"bone":left, "point":Vector3.ZERO}, rig.to_global(a), Vector3(.25,0,1), leg_weight, true)
		pose_hand(rig, {"bone":right, "point":Vector3.ZERO}, rig.to_global(b), Vector3(-.55 if form=="spear" else -.25,0,1), leg_weight, true)
	var spine := rig.find_bone("spine_01")
	var neck := rig.find_bone("neck_01")
	var gaze := rig.get_bone_global_pose(neck).basis
	set_world_rotation(rig,spine,Basis.from_euler(bend) * rig.get_bone_global_pose(spine).basis)
	set_world_rotation(rig,neck,gaze)
	if gather > 0.:
		var wrist: int = field.left.bone
		var elbow := rig.get_bone_parent(wrist)
		var anchor := rig.get_bone_global_pose(rig.get_bone_parent(elbow)).origin
		var destination := anchor + gesture
		pose_hand(rig, {"bone":wrist, "point":Vector3.ZERO}, rig.to_global(destination), Vector3(1,-.5,.1), gather, true)
	rig.force_update_all_bone_transforms()
	return stride.get("grip",Vector3.ZERO)


## A short plant at the start of a hold, then transfer weight over the same
## planted boots. While travelling, leave both legs to the locomotion clips.
static func pose_bulwark(actor: Dictionary, weight: float, phase: float) -> void:
	var field: Dictionary = actor.field_rig
	var rig: Skeleton3D = field.skeleton
	# Lead with the knee, then the shoulder, then the forearm. Sample the
	# same normalized phase on both peers, including at higher attack rates.
	var load_leg := Bulwark.pulse(phase + .115)
	var drive := Bulwark.pulse(phase + .055)
	var reach := Bulwark.pulse(phase)
	# Drive, lift the roots, then pull them across the body. Use the replicated
	# pulse number so a late frame or guest can go straight to the right pose.
	# Anticipate the next push during the previous recovery.
	var beat := float((int(field.bulwark_step) - 1) % 3) + phase
	var rise := smoothstep(.84,1.27,beat) * (1.0 - smoothstep(1.32,1.85,beat))
	var cross_pull := smoothstep(1.80,2.28,beat) * (1.0 - smoothstep(2.32,2.85,beat))
	var planted: float = weight * field.bulwark_plant
	if planted > 0.0:
		var lead := rig.find_bone("foot_l")
		var rear := rig.find_bone("foot_r")
		var step := rig.get_bone_global_pose(lead).origin
		var pivot := rig.get_bone_global_pose(rear).origin
		step += Vector3(.055, 0.0, .195) * planted
		step.y += .072 * sin(PI * weight) * float(field.bulwark_plant)
		var shift := Vector3(.032 + .026 * load_leg, -.112 - .051 * load_leg, .042 + .078 * load_leg) * planted
		shift += (Vector3(.018,.097,-.066)*rise + Vector3(-.084,-.032,.032)*cross_pull) * planted
		var parent := rig.get_bone_parent(field.pelvis)
		var local := rig.get_bone_global_pose(parent).basis.inverse() * shift
		rig.set_bone_pose_position(field.pelvis, rig.get_bone_pose_position(field.pelvis) + local)
		# Solve the chains to the animated ankle anchors, retaining boot rotation.
		pose_hand(rig, {"bone":lead, "point":Vector3.ZERO}, rig.to_global(step), Vector3(.17,0,1), 1.0, true)
		pose_hand(rig, {"bone":rear, "point":Vector3.ZERO}, rig.to_global(pivot), Vector3(-.64,0,1), 1.0, true)

	# Roll the left shoulder forward and keep the gaze over the rim. Only the
	# visible skeleton leans. The stage and damage sector retain the actor origin.
	var twist := (-.17 - .34 * drive) * weight
	var pitch := (.165 + .17 * drive) * weight
	twist += (.63*rise + .31*cross_pull) * weight
	pitch += (-.29*rise + .098*cross_pull) * weight
	var bank := (.14*rise - .13*cross_pull) * weight
	var brace := Basis(Vector3.BACK,bank) * Basis(Vector3.RIGHT,pitch) * Basis(Vector3.UP,twist)
	var spine := rig.find_bone("spine_01")
	var neck := rig.find_bone("neck_01")
	var gaze := rig.get_bone_global_pose(neck).basis
	set_world_rotation(rig,spine,brace * rig.get_bone_global_pose(spine).basis)
	set_world_rotation(rig,neck,Basis(Vector3.RIGHT,.065 * weight) * gaze)

	# The free fist draws back to the ribs as the seed pushes out.
	var back := Vector3(-.065 - .125 * reach, -.195 - .10 * drive, .235 - .235 * reach)
	var shield := Vector3(-.185, -.054 - .054 * drive, .224 + .135 * reach)
	# Open the free arm to balance the lift, then tuck it under the low press.
	shield += Vector3(.18,.25,-.042)*rise + Vector3(-.108,-.115,-.028)*cross_pull
	back += Vector3(-.16,.14,.14)*rise + Vector3(.185,.061,.30)*cross_pull
	bulwark_arm(rig, field.right, back, Vector3(-.55,-.65,-.88 + .67 * cross_pull), weight, false)
	bulwark_arm(rig, field.left, shield, Vector3(1,-.75,.20), weight, true)


static func bulwark_arm(rig: Skeleton3D, hand_socket: Dictionary, offset: Vector3, pole: Vector3, weight: float, shield: bool) -> void:
	var hand_bone: int = hand_socket.bone
	var forearm := rig.get_bone_parent(hand_bone)
	var shoulder := rig.get_bone_parent(forearm)
	var target := rig.get_bone_global_pose(shoulder).origin + offset
	var wrist := rig.get_bone_pose_rotation(hand_bone)
	pose_hand(rig, {"bone":hand_bone, "point":Vector3.ZERO}, rig.to_global(target), pole, weight, true)
	if shield:
		# Keep the seed facing down the attack direction as the elbow bends.
		var pose := rig.get_bone_global_pose(forearm).basis.orthonormalized()
		var outward := Vector3.BACK.slide(pose.y).normalized()
		if not outward.is_zero_approx():
			var goal := Basis(-outward, pose.y, (-outward).cross(pose.y))
			set_world_rotation(rig,forearm,pose.slerp(goal,weight))
	rig.set_bone_pose_rotation(hand_bone,wrist)


static func pose_hand(skeleton: Skeleton3D, socket_data: Dictionary, target: Vector3, preferred_elbow: Vector3, weight: float, preserve_roll := false) -> void:
	var wrist: int = socket_data.bone
	var elbow := skeleton.get_bone_parent(wrist)
	var shoulder := skeleton.get_bone_parent(elbow)
	var previous_shoulder := skeleton.get_bone_pose_rotation(shoulder)
	var previous_elbow := skeleton.get_bone_pose_rotation(elbow)
	var previous_wrist := skeleton.get_bone_pose_rotation(wrist)
	var a := skeleton.get_bone_global_pose(shoulder)
	var b := skeleton.get_bone_global_pose(elbow)
	var c := skeleton.get_bone_global_pose(wrist)
	var desired: Vector3 = skeleton.to_local(target)-c.basis*socket_data.point
	var upper := a.origin.distance_to(b.origin)
	var fore := b.origin.distance_to(c.origin)
	var ray := desired-a.origin
	var axis := ray.normalized()
	if axis.is_zero_approx():
		return
	var span := clampf(ray.length(),absf(upper-fore)+.005,upper+fore-.005)
	var current := b.origin-a.origin
	var pole := current if preferred_elbow.is_zero_approx() else preferred_elbow
	var bend := (pole-axis*pole.dot(axis)).normalized()
	if bend.is_zero_approx():
		bend = axis.cross(Vector3.FORWARD).normalized()
	if bend.is_zero_approx():
		bend = Vector3.UP
	var along := (upper*upper-fore*fore+span*span)/(2.0*span)
	var joint := a.origin+axis*along+bend*sqrt(maxf(0,upper*upper-along*along))
	var endpoint := a.origin+axis*span
	var rest_a := skeleton.get_bone_global_rest(shoulder)
	var rest_b := skeleton.get_bone_global_rest(elbow)
	var rest_c := skeleton.get_bone_global_rest(wrist)
	var rest_normal := (rest_b.origin-rest_a.origin).cross(rest_c.origin-rest_b.origin).normalized()
	var normal := (joint-a.origin).cross(endpoint-joint).normalized()
	var upper_pose := segment_rotation(rest_a,rest_b.origin-rest_a.origin,rest_normal,joint-a.origin,normal)
	if preserve_roll:
		upper_pose=Basis(Quaternion((b.origin-a.origin).normalized(),(joint-a.origin).normalized()))*a.basis
	set_world_rotation(skeleton,shoulder,upper_pose)
	var posed_elbow := skeleton.get_bone_global_pose(elbow)
	var fore_pose := segment_rotation(rest_b,rest_c.origin-rest_b.origin,rest_normal,endpoint-posed_elbow.origin,normal)
	if preserve_roll:
		var posed_wrist := skeleton.get_bone_global_pose(wrist)
		fore_pose=Basis(Quaternion((posed_wrist.origin-posed_elbow.origin).normalized(),(endpoint-joint).normalized()))*posed_elbow.basis
	set_world_rotation(skeleton,elbow,fore_pose)
	set_world_rotation(skeleton,wrist,c.basis)
	if weight<1.0:
		skeleton.set_bone_pose_rotation(shoulder,previous_shoulder.slerp(skeleton.get_bone_pose_rotation(shoulder),weight))
		skeleton.set_bone_pose_rotation(elbow,previous_elbow.slerp(skeleton.get_bone_pose_rotation(elbow),weight))
		skeleton.set_bone_pose_rotation(wrist,previous_wrist.slerp(skeleton.get_bone_pose_rotation(wrist),weight))
	skeleton.force_update_all_bone_transforms()


static func segment_rotation(rest: Transform3D, rest_direction: Vector3, rest_normal: Vector3, direction: Vector3, normal: Vector3) -> Basis:
	# Match both the segment direction and elbow plane. A shortest-arc rotation
	# alone inherits changing source twist and can flip near an opposed pose.
	var local_axis := (rest.basis.inverse()*rest_direction).normalized()
	var local_normal := (rest.basis.inverse()*rest_normal).normalized()
	var target_axis := direction.normalized()
	var local_frame := Basis(local_axis,local_normal.cross(local_axis).normalized(),local_normal)
	var target_frame := Basis(target_axis,normal.cross(target_axis).normalized(),normal)
	return target_frame*local_frame.transposed()


static func set_world_rotation(skeleton: Skeleton3D, bone: int, rotation: Basis) -> void:
	# Only write the rotation. Reapplying full transforms can accumulate drift in joint length.
	var parent := skeleton.get_bone_parent(bone)
	var parent_rotation := skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	var local := parent_rotation.transposed()*rotation.orthonormalized()
	skeleton.set_bone_pose_rotation(bone,local.get_rotation_quaternion().normalized())


static func pose_staff_hands(skeleton: Skeleton3D, field: Dictionary, travel := Vector3.ZERO) -> void:
	var sample: Dictionary=field.staff_sample
	var grips: Dictionary=field.staff
	for side in ["right","left"]:
		set_world_rotation(skeleton,grips[side].bone,Basis(sample[side])*Basis(grips[side].alignment))
	var wrist: int=grips.right.bone
	var elbow:=skeleton.get_bone_parent(wrist)
	var shoulder:=skeleton.get_bone_parent(elbow)
	var arm_length:=skeleton.get_bone_global_rest(shoulder).origin.distance_to(skeleton.get_bone_global_rest(elbow).origin)+skeleton.get_bone_global_rest(elbow).origin.distance_to(skeleton.get_bone_global_rest(wrist).origin)
	var center:=shoulder_position(skeleton,grips.right).lerp(shoulder_position(skeleton,grips.left),.5)
	var palm: Vector3=center+skeleton.global_basis*travel+skeleton.global_basis*(Vector3(sample.right_point)-Vector3(sample.shoulder_center))*arm_length/float(sample.arm_length)
	# Weapons keep their model size when character height changes. Fit to that
	# world-space shaft, not a stretched copy of the skeleton's Y axis.
	var orientation: Basis=(skeleton.global_basis*Basis(sample.weapon)).orthonormalized()
	var separation:=orientation.y*(float(sample.left_grip)-float(sample.right_grip))*Polearms.SCALE
	hold_pair(skeleton,grips,palm,separation,1.0,sample.right_elbow,sample.left_elbow)


static func cache_staff_releases(field: Dictionary, body: int) -> void:
	if Staff.release_layouts.has(body):return
	var skeleton: Skeleton3D=field.skeleton
	var player: AnimationPlayer=field.player
	var old: Array[Quaternion]=[]
	for bone in skeleton.get_bone_count():old.append(skeleton.get_bone_pose_rotation(bone))
	var hips:=skeleton.get_bone_pose_position(field.pelvis)
	var idle:=Locomotion.clip_pose(skeleton,player,field.pelvis,Locomotion.IDLE,4.0/24.0)
	var layouts: Dictionary={}
	for clip in ["Attack_staff_forward","Attack_staff_side"]:
		var time:=float(Staff.data.clips[clip].contact_seconds)
		var pose:=Locomotion.sample_clip(skeleton,player.get_animation(clip),field.pelvis,time,idle.rotations)
		for bone in skeleton.get_bone_count():skeleton.set_bone_pose_rotation(bone,pose.rotations[bone])
		skeleton.set_bone_pose_position(field.pelvis,idle.pelvis)
		skeleton.force_update_all_bone_transforms()
		var sample:=Staff.sample_at(clip,time)
		var grips: Dictionary=field.staff
		for side in ["right","left"]:set_world_rotation(skeleton,grips[side].bone,Basis(sample[side])*Basis(grips[side].alignment))
		var wrist: int=grips.right.bone
		var elbow:=skeleton.get_bone_parent(wrist)
		var shoulder:=skeleton.get_bone_parent(elbow)
		var length:=skeleton.get_bone_global_rest(shoulder).origin.distance_to(skeleton.get_bone_global_rest(elbow).origin)+skeleton.get_bone_global_rest(elbow).origin.distance_to(skeleton.get_bone_global_rest(wrist).origin)
		var center:=skeleton.to_local(shoulder_position(skeleton,grips.right).lerp(shoulder_position(skeleton,grips.left),.5))
		var lowest:=INF
		for sole in field.soles:lowest=minf(lowest,(skeleton.get_bone_global_pose(sole.bone)*sole.point).y)
		layouts[clip]={"weapon":Basis(sample.weapon),"desired":center+(Vector3(sample.right_point)-Vector3(sample.shoulder_center))*length/float(sample.arm_length),
			"right":palm_reach(skeleton,grips.right),"left":palm_reach(skeleton,grips.left),"right_grip":sample.right_grip,"grip_distance":sample.left_grip-sample.right_grip,"lowest":lowest}
	for bone in skeleton.get_bone_count():skeleton.set_bone_pose_rotation(bone,old[bone])
	skeleton.set_bone_pose_position(field.pelvis,hips)
	skeleton.force_update_all_bone_transforms()
	Staff.release_layouts[body]=layouts
