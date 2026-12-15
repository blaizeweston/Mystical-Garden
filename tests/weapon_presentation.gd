extends SceneTree
## Visible carry/strike regressions. Combat timing is covered by weapon_actions.
const Avatar = preload("res://traveller_avatar.gd")
const Appearance = preload("res://character_appearance.gd")
const Classes = preload("res://class_catalog.gd")
const Field = preload("res://field_traveller.gd")
const Motion = preload("res://weapon_motion.gd")
const Poses = preload("res://weapon_pose_catalog.gd")
const Native = preload("res://traveller_weapon_animation.gd")
const Weapons = preload("res://weapon_visuals.gd")
const Locomotion = preload("res://traveller_locomotion.gd")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed=true
		printerr("FAIL weapon presentation: ",message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var stage := preload("res://stage.gd").new()
	var parent := Node3D.new()
	root.add_child(parent)
	for body in 2:
		var actor := Avatar.build(parent)
		var look := Appearance.DEFAULT.duplicate()
		look[5]=body
		Appearance.apply(actor,look)
		var twin := Avatar.build(parent, body)
		check(twin.field_rig.rootblade == actor.field_rig.rootblade, "same body has the same calibrated grip")
		twin.field_rig.rootblade.last_clip = "test-only"
		check(not actor.field_rig.rootblade.has("last_clip"), "actor playback state is independent")
		twin.model.free()
		inspect_library(actor)
		inspect_sampling_independence(actor)
		for class_id in 5:
			for weapon_id in 3:
				var form: String=Classes.DEFINITIONS[class_id].weapons[weapon_id].visual
				actor.visual_weapon=Weapons.build(stage,class_id,weapon_id)
				check(not actor.visual_weapon.has_node("CoreSeed"),"weapon has no decorative Core marker: "+form)
				if form=="fan":
					check(actor.visual_weapon.scale.is_equal_approx(Vector3.ONE*.54),"Fan has its reviewed size on equip")
				inspect_finish(actor.visual_weapon,form)
				actor.visual_weapon.reparent(actor.model,false)
				if form=="knives":
					actor.secondary_weapon=Weapons.build(stage,class_id,weapon_id,true)
					actor.secondary_weapon.reparent(actor.model,false)
					check(not actor.secondary_weapon.has_node("CoreSeed"),"off-hand knife has no decorative Core marker")
				for moving in [false,true]:
					actor.pace=.65 if moving else 0.0
					actor.speed=3.5 if moving else 0.0
					pose(actor,form,0.0,false)
					inspect_carry(actor,form)
				actor.pace=0.0
				actor.speed=0.0
				inspect_variations(parent,body,class_id,weapon_id,form)
				inspect_attack(actor,form)
				inspect_continuity(actor,form)
				inspect_body_clearance(actor,form)
				inspect_relaxed_locomotion(actor,form)
				if form=="fan":
					var cast := {"equipped":true,"ability":true,"clip":"Cast"}
					Avatar.animate(actor,true,.4,form,cast,.016)
					Weapons.animate(actor,form,.4,true,0,3.0,cast)
					check(actor.visual_weapon.global_basis.get_scale().is_equal_approx(Vector3.ONE*.54),"class casts keep the reviewed Fan size")
				actor.visual_weapon.free()
				actor.erase("visual_weapon")
				if actor.has("secondary_weapon"):
					actor.secondary_weapon.free()
					actor.erase("secondary_weapon")
		actor.model.queue_free()
	parent.queue_free()
	stage.free()
	await process_frame
	if not failed:
		print("PASS: 30 weapon/body pairs, moving carries, elevated focus, bow string, cutting planes, attack variations with matched contact, utility sweeps and fixed release markers")
	quit(1 if failed else 0)

func pose(actor: Dictionary, form: String, phase: float, active: bool, combo := 0, delta := 1.0) -> void:
	var action := {"equipped":true,"aim_yaw":0.0,"contact":Motion.profile(form).release,"combo":combo}
	if form=="threadbloom":action.merge({"maintaining":active,"delivery":"tether","clip":"Attack_wand_forward"},true)
	actor.model.rotation.y=0.0
	Avatar.animate(actor,active,phase,form,action,delta)
	Weapons.animate(actor,form,phase,active,0.0,3.0,action)

func inspect_relaxed_locomotion(actor: Dictionary, form: String) -> void:
	var field: Dictionary=actor.field_rig
	var weapon: Node3D=actor.visual_weapon
	var combat_phase:=float(Motion.profile(form).release)
	# A rigid forearm prop has no held wrist grip or follow-up sword stance.
	# Verify its independent lowering and locomotion attachment instead.
	if form=="bulwark":
		pose(actor,form,combat_phase,true)
		check(float(field.get("bulwark_present",0.0))>.99,"shield can be raised")
		for frame in 30:pose(actor,form,0,false,0,1.0/30.0)
		check(is_zero_approx(float(field.get("bulwark_present",1.0))),"shield lowers completely after release")
		for speed:float in [2.0,6.0]:
			actor.pace=1.0;actor.speed=speed
			for step in 12:
				actor.gait_phase=step/12.0;actor.gait_travel=speed*.09
				pose(actor,form,0,false,0,.09)
				check(weapon.global_transform.is_equal_approx(preload("res://living_bulwark_visuals.gd").forearm_transform(actor)),"forearm mount follows relaxed arm locomotion")
		actor.speed=0.0;actor.pace=0.0
		return
	pose(actor,form,combat_phase,true)
	var action:={"equipped":true,"aim_yaw":0.0}
	var frame_time:=1.0/30.0
	for frame in 5:
		Avatar.animate(actor,false,0,form,action,frame_time)
		Weapons.animate(actor,form,0,false,0,3.0,action)
	check(not field.at_ease,"short pauses keep the follow-up ready: "+form)
	pose(actor,form,combat_phase,true)
	for frame in 30:
		Avatar.animate(actor,false,0,form,action,frame_time)
		Weapons.animate(actor,form,0,false,0,3.0,action)
	check(field.at_ease and field.player.current_animation=="Idle","standing lowers the weapon after the last attack: "+form)
	if form=="whip":
		for speed:float in [2.0,6.0]:
			actor.pace=1.0;actor.speed=speed
			for step in 12:
				actor.gait_phase=step/12.0
				pose(actor,form,0.,false,0,.09)
				check(weapon.global_position.distance_to(Weapons.grave_mount(actor,0.,false,Time.get_ticks_msec()/1000.).origin)<.004,"Grave focus follows the actual shoulder through relaxed locomotion")
		pose(actor,form,combat_phase,true)
		check(not field.at_ease,"Grave focus raises for the next cast")
		actor.speed=0.0;actor.pace=0.0
		return
	var left: bool=form in ["bow","bulwark"]
	var mount:=preload("res://living_bulwark_visuals.gd").forearm_transform(actor).affine_inverse()*weapon.global_transform if form=="bulwark" else preload("res://graft_talon_visuals.gd").mount(actor,false).affine_inverse()*weapon.global_transform if form=="knives" else Weapons.wrist_frame(field,left).affine_inverse()*weapon.global_transform
	var offhand_mount:=Transform3D.IDENTITY
	if form=="knives":offhand_mount=preload("res://graft_talon_visuals.gd").mount(actor,true).affine_inverse()*actor.secondary_weapon.global_transform
	var rig: Skeleton3D=field.skeleton
	var shoulder:=rig.find_bone("upperarm_l" if left else "upperarm_r")
	for speed: float in [2.0,6.0]:
		actor.pace=1.0
		actor.speed=speed
		var max_swing:=0.0
		var max_turn:=0.0
		var start:=weapon.global_transform
		var shoulder_start:=rig.get_bone_pose_rotation(shoulder)
		var shoulder_swing:=0.0
		for step in 12:
			actor.gait_phase=step/12.0
			Avatar.animate(actor,false,0,form,action,.09)
			Weapons.animate(actor,form,0,false,0,3.0,action)
			var wrist:=preload("res://living_bulwark_visuals.gd").forearm_transform(actor) if form=="bulwark" else preload("res://graft_talon_visuals.gd").mount(actor,false) if form=="knives" else Weapons.wrist_frame(field,left)
			shoulder_swing=maxf(shoulder_swing,shoulder_start.angle_to(rig.get_bone_pose_rotation(shoulder)))
			if form=="knives":check((preload("res://graft_talon_visuals.gd").mount(actor,true)*offhand_mount).is_equal_approx(actor.secondary_weapon.global_transform),"left plate follows its own forearm")
			check((wrist*mount).is_equal_approx(weapon.global_transform),"carried weapon follows the gripping hand: "+form)
			max_swing=maxf(max_swing,start.origin.distance_to(weapon.global_position))
			max_turn=maxf(max_turn,start.basis.orthonormalized().get_rotation_quaternion().angle_to(weapon.global_basis.orthonormalized().get_rotation_quaternion()))
		check(max_swing>.09 and max_turn>.12 and shoulder_swing>.20,"carrying shoulder and weapon swing with walking and running: "+form)
	pose(actor,form,combat_phase,true)
	check(not field.at_ease and field.carry.is_empty(),"next attack immediately regains its authored grip: "+form)
	actor.speed=0.0
	actor.pace=0.0

func inspect_library(actor: Dictionary) -> void:
	var player: AnimationPlayer=actor.field_rig.player
	var skeleton: Skeleton3D=actor.field_rig.skeleton
	for definition: Dictionary in Poses.DEFINITIONS.values():
		for name: String in definition.clips+definition.get("recoveries",[]):
			check(player.has_animation(name),"native clip imported: "+name)
			var animation := player.get_animation(name)
			for track in animation.get_track_count():
				var path := animation.track_get_path(track)
				check(animation.track_get_type(track)==Animation.TYPE_ROTATION_3D and Native.upper_body(path.get_subname(0)),"weapon clips cannot move roots, legs, bone positions or scales")
	var hand := skeleton.find_bone("upperarm_r")
	var first := Native.pose(actor.field_rig,"blade",float(Motion.profile("blade").release),0)
	var second := Native.pose(actor.field_rig,"blade",float(Motion.profile("blade").release),1)
	check(first[hand].angle_to(second[hand])>.1,"alternating attacks use distinct original A/B poses")

func inspect_carry(actor: Dictionary, form: String) -> void:
	var weapon: Node3D=actor.visual_weapon
	var right := Field.hand(actor,false)
	var left := Field.hand(actor,true)
	var expected := Weapons.grave_mount(actor,0.,false,Time.get_ticks_msec()/1000.).origin if form=="whip" else preload("res://living_bulwark_visuals.gd").forearm_transform(actor).origin if form=="bulwark" else preload("res://graft_talon_visuals.gd").mount(actor,false).origin if form=="knives" else left if form=="bow" else preload("res://seed_focus_animation.gd").held_center(actor.field_rig) if form=="orb" else right
	check(weapon.to_global(weapon.get_meta("handle",Vector3.ZERO)).distance_to(expected)<(.022 if form in ["knives","ring","whip"] else .001),"carry follows its actual equipment mount: "+form)
	if form=="orb":
		var rig: Skeleton3D=actor.field_rig.skeleton
		var pelvis := rig.to_global(rig.get_bone_global_pose(actor.field_rig.pelvis).origin)
		check(weapon.to_global(weapon.get_meta("handle")).y>pelvis.y+.15,"focus is above the pelvis while standing and moving")
	if form=="blade":
		check(weapon.global_basis.y.normalized().z>.30,"carry leans forward: "+form)
	if form in ["blade","hammer"]:
		var correction := Poses.orientation(form,0.0,false,0.0,{})
		check(absf(correction.z.dot(Vector3.BACK))<.001,"authored broad-face plane corrected by 90 degrees: "+form)
	if form=="bow":
		check(weapon.get_node("NockedArrow").visible and right.distance_to(left)>.15,"resting bow has an arrow seated between the hands")
	if form=="ring":
		check(weapon.to_global(Vector3(0,.282,0)).y<right.y,"ring hangs below the relaxed hand rather than in the face")
	if form=="scythe":
		var tip:Vector3=weapon.get_node("WeaponTip").global_position
		var blade_root := weapon.to_global(Vector3(0,1.20,0))
		check(tip.y<blade_root.y-.2,"the scythe blade points down from its head")
		check(weapon.to_global(weapon.get_meta("support_grip")).distance_to(left)<.003,"the rear hand stays on the scythe shaft")
	if form=="spear":
		check(absf(weapon.global_basis.y.normalized().y)<.1,"spear stays level instead of lowering from a rifle pose")
		check(right.x<-.14,"spear rear grip stays beside the body")

func inspect_finish(weapon: Node3D, form: String) -> void:
	# Check the actual held GLB on both travellers, including the five unchanged finishes.
	var model: Node3D = weapon.get_child(0)
	var mesh := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var original := mesh.mesh.surface_get_material(0) as StandardMaterial3D
	var live := mesh.get_active_material(0)
	var soft := {"spear":Color("#d6bba2"),"bell":Color("#e3cfb7"),"fan":Color("#e3cfb7")}
	var palettes := {"bulwark":0,"staff":1,"threadbloom":1,"orb":1,"crossbow":2,"ring":2,"censer":3}
	check(original!=null and original.albedo_texture!=null,"textured source preserved: "+form)
	if soft.has(form):
		var material := live as StandardMaterial3D
		check(material!=null and material!=original and material.albedo_color.is_equal_approx(original.albedo_color*soft[form]),"soft tint on a separate material: "+form)
		check(material!=null and is_equal_approx(material.normal_scale,original.normal_scale*.67) and is_equal_approx(material.metallic_specular,.25),"soft relief and shine: "+form)
	elif palettes.has(form):
		var material := live as ShaderMaterial
		check(material!=null and material.shader==preload("res://assets/weapons/botanical_finish.gdshader") and material.get_shader_parameter("palette")==palettes[form],"approved botanical palette: "+form)
		check(material!=null and material.get_shader_parameter("pigment")==original.albedo_texture and material.get_shader_parameter("veins")==original.normal_texture and material.get_shader_parameter("surface_map")==original.roughness_texture,"botanical uses the original maps: "+form)
	else:
		check(live==original,"original finish: "+form)
	if form in ["crossbow","ring"]:
		var extra := weapon.get_node("NockedArrow" if form=="crossbow" else "AwayDisc")
		for piece:MeshInstance3D in extra.find_children("*","MeshInstance3D",true,false):
			check(piece.get_active_material(0)==piece.mesh.surface_get_material(0),"secondary mesh keeps its own material: "+form)

func inspect_attack(actor: Dictionary, form: String) -> void:
	var contact := float(Motion.profile(form).release)
	pose(actor,form,contact*.45,true)
	var windup := Field.hand(actor,false)
	pose(actor,form,contact,true)
	var hand := Field.hand(actor,false)
	if form=="censer":
		check(hand.distance_to(windup)>.24,"utility attack travels forward rather than shrugging: "+form)
	if form=="fan":
		var strum:=WeaponModelStrum(actor,contact)
		check(Field.hand(actor,true).distance_to(strum)<.075 and hand.distance_to(Field.Reviewed.lyre_grip_target(actor.field_rig.skeleton))<.025,"the Lyre has separate supporting and strumming hands")
	if form=="spear":
		pose(actor,form,0.0,false)
		var start := Field.hand(actor,false)
		pose(actor,form,contact,true)
		var thrust := Field.hand(actor,false)-start
		check(thrust.z>.15 and absf(thrust.y)<.15 and absf(actor.visual_weapon.global_basis.y.normalized().y)<.10,"reviewed spear thrust drives forward with a level shaft")
	if form=="bell":
		check(hand.y>windup.y+.15,"the Bell rises in the holding hand")
	if form=="censer":
		var weapon: Node3D=actor.visual_weapon
		var model:Node3D=weapon.get_node("OmenLanternModel")
		var source:Node3D=model.find_child("EffectOrigin",true,false)
		check(source.global_position.y<hand.y-.30 and weapon.global_basis.y.normalized().y>.85,"the rigid Lantern hangs below the actual carrying loop")
		var panels:Array=weapon.get_meta("omen_panels")
		check(not panels.is_empty(),"the Lantern has a source-derived panel emission mask")
		if not panels.is_empty():
			var row:Dictionary=panels[0];var mask:=row.mesh.get_active_material(row.slot) as ShaderMaterial
			var source_panel:StandardMaterial3D=row.mesh.mesh.surface_get_material(row.slot)
			check(source_panel.emission_texture!=null and mask!=null and mask.get_shader_parameter("panel")==source_panel.emission_texture and mask.get_shader_parameter("lantern")>1.0,"the real pane brightens at the cast release")
			pose(actor,form,0.0,false,0,.50)
			check(mask!=null and is_equal_approx(mask.get_shader_parameter("lantern"),.28),"the panel pulse returns to its idle baseline")
	if form=="bow":
		pose(actor,form,contact-.001,true)
		check(actor.visual_weapon.get_node("NockedArrow").to_global(Vector3(0,.2,-.2)).distance_to(Field.hand(actor,false))<.035,"attack draw stays on the nock")
	if form in ["wand","threadbloom"]:
		check(actor.visual_weapon.global_basis.y.normalized().y>.8 and actor.visual_weapon.global_basis.y.normalized().z>.15,"approved wand points up and forward")
		check(absf(Field.hand(actor,false).x)<.5,"wand hand stays drawn in beside the torso")
	var primary: Node3D=actor.visual_weapon
	pose(actor,form,0.0,false,0,.50)
	var ready := primary.global_basis.get_rotation_quaternion()
	pose(actor,form,1.0,true)
	pose(actor,form,0.0,false,0,.50)
	if form=="bulwark":
		check(is_zero_approx(float(actor.field_rig.get("bulwark_present",1.0))) and primary.global_transform.is_equal_approx(preload("res://living_bulwark_visuals.gd").forearm_transform(actor)),"released shield returns to the relaxed forearm without residual raised pose")
	elif form not in ["wand","blade","threadbloom"]:
		check(ready.angle_to(primary.global_basis.get_rotation_quaternion())<.001,"action and its recovery return to the follow-up ready orientation: "+form)

func inspect_continuity(actor: Dictionary, form: String) -> void:
	var skeleton: Skeleton3D=actor.field_rig.skeleton
	var joints: Array[int]=[]
	for side in ["l","r"]:
		for name in ["upperarm_","lowerarm_","hand_"]:
			joints.append(skeleton.find_bone(name+side))
	for combo in 2:
		for warmup in 25:pose(actor,form,0.0,false,combo)
		var previous: Array[Quaternion]=[]
		var largest := 0.0
		for step in 121:
			var phase := step/120.0
			var action := {"equipped":true,"aim_yaw":0.0,"combo":combo}
			if form=="threadbloom":action.merge({"maintaining":true,"delivery":"tether","clip":"Attack_wand_forward"},true)
			Avatar.animate(actor,true,phase,form,action,1.0/120.0)
			for index in joints.size():
				var rotation := skeleton.get_bone_pose_rotation(joints[index])
				if step>0:largest=maxf(largest,previous[index].angle_to(rotation))
				if step==0:previous.append(rotation)
				else:previous[index]=rotation
		check(largest<.36,"native arms remain continuous through contact/recovery: "+str([form,combo,largest]))

func bone_point(skeleton: Skeleton3D, name: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(name)).origin

func inspect_body_clearance(actor: Dictionary, form: String) -> void:
	if form not in ["spear","bow","scythe","bell","censer","fan"]:return
	var skeleton: Skeleton3D=actor.field_rig.skeleton
	var nearest := INF
	for step in 121:
		var phase := step/120.0
		Avatar.animate(actor,true,phase,form,{"equipped":true,"aim_yaw":0.0},1.0/120.0)
		if phase<.1 or phase>.78:continue
		for side in ["l","r"]:
			var closest := Geometry3D.get_closest_points_between_segments(bone_point(skeleton,"lowerarm_"+side),bone_point(skeleton,"hand_"+side),bone_point(skeleton,"spine_01"),bone_point(skeleton,"spine_03"))
			nearest=minf(nearest,closest[0].distance_to(closest[1]))
	check(nearest>.14,"forearms remain outside the conservative torso capsule throughout the attack: "+str([form,nearest]))

func WeaponModelStrum(actor:Dictionary,phase:float)->Vector3:
	var models=preload("res://plant_weapon_models.gd")
	return Field.Reviewed.mount(actor.field_rig,false)*models.LYRE_STRUM_FIRST.lerp(models.LYRE_STRUM_LAST,smoothstep(.23,.52,phase))

# Compare the actual equipped rig and prop with the same authored clip. Only
# the pose sequence differs. Release and hand placement must stay matched.
func inspect_variations(parent: Node3D, body: int, class_id: int, weapon_id: int, form: String) -> void:
	if form=="bulwark": return # Full three-pulse walk, plant and late join in living_bulwark.
	var weapon: Dictionary=Classes.DEFINITIONS[class_id].weapons[weapon_id]
	var profile := Motion.profile(form)
	var held := form=="threadbloom"
	var peaks: Array[Vector3]=[]
	for variant in (1 if held else 2):
		var pair := [Avatar.build(parent,body),Avatar.build(parent,body)]
		var actions: Array[Dictionary]=[]
		for side in 2:
			var actor: Dictionary=pair[side]
			actor.visual_weapon=Weapons.build(actor.model,class_id,weapon_id)
			if form=="knives": actor.secondary_weapon=Weapons.build(actor.model,class_id,weapon_id,true)
			var seq := 1+variant+2*side
			var action := Motion.basic_variant(form,seq)
			action.merge({"clip":profile.clip,"equipped":true,"combo":seq,"aim_yaw":0.,"delivery":profile.delivery,"contact":profile.release,"maintaining":held})
			actions.append(action)
		var rig: Skeleton3D=pair[0].field_rig.skeleton
		var other: Skeleton3D=pair[1].field_rig.skeleton
		var spine := rig.find_bone("spine_01")
		var windup := 0.
		var follow := 0.
		var error := 0.
		var accents := [0.,0.]
		var lead_travel := 0.
		var peak_gather := 0.
		for tick in range(-12,181 if held else 61):
			var phase := fposmod(tick/60.,1.) if held else clampf(tick/60.,0.,1.)
			for side in 2:
				if held: actions[side].combo=1+floori(tick/60.)
				# The return sweep crosses the same arc in reverse. Compare
				# matching points either side of the same exact contact key.
				var sample := phase
				if side==1 and actions[side].clip=="Attack_spear_sweep" and absf(phase-profile.release)<.06:
					sample=2.*float(profile.release)-phase
				Avatar.animate(pair[side],tick>=0,sample,form,actions[side],1./120.)
				Weapons.animate(pair[side],form,sample,tick>=0,0.,weapon.reach,actions[side])
				if tick<0 or form=="spear": continue
				var field: Dictionary = pair[side].field_rig
				var skeleton: Skeleton3D = field.skeleton
				var base: Dictionary = field.gesture_base
				accents[side] = maxf(accents[side],skeleton.get_bone_pose_rotation(spine).angle_to(base.rotations[spine]))
				var transfer := skeleton.get_bone_pose_position(field.pelvis).distance_to(base.hips)
				lead_travel = maxf(lead_travel,transfer)
				if held:
					peak_gather = maxf(peak_gather,bone_point(skeleton,"hand_l").y-bone_point(skeleton,"upperarm_l").y)
			if tick<0: continue
			if held:
				if tick%60==30: peaks.append(pair[0].visual_weapon.get_node("WeaponTip").global_position)
				continue
			var rotation := rig.get_bone_global_pose(spine).basis.get_rotation_quaternion()
			var difference := rotation.angle_to(other.get_bone_global_pose(spine).basis.get_rotation_quaternion())
			if absf(phase-float(profile.release))<.06 or (form=="scythe" and phase>=.36 and phase<=.74):
				var prop: Transform3D=pair[0].visual_weapon.global_transform
				var alt: Transform3D=pair[1].visual_weapon.global_transform
				error=maxf(error,maxf(prop.origin.distance_to(alt.origin),difference))
				error=maxf(error,prop.basis.get_rotation_quaternion().angle_to(alt.basis.get_rotation_quaternion()))
				for bone in [rig.find_bone("hand_l"),rig.find_bone("hand_r")]:
					error=maxf(error,rig.get_bone_global_pose(bone).origin.distance_to(other.get_bone_global_pose(bone).origin))
			elif phase<profile.release: windup=maxf(windup,difference)
			else: follow=maxf(follow,difference)
		if form!="spear":
			check(minf(accents[0],accents[1])>.15,"both passes carry through the torso "+str([form,body,accents]))
			if form not in ["hammer","staff"]:
				check(lead_travel>.05,"stationary weight transfer "+str([form,body,lead_travel]))
			for side in 2:
				var actor: Dictionary=pair[side]
				actor.speed=3.5
				actor.pace=1.
				Avatar.animate(actor,true,.20,form,actions[side],1./120.)
				var field: Dictionary=actor.field_rig
				var skeleton: Skeleton3D=field.skeleton
				var base: Dictionary=field.gesture_base
				check(skeleton.get_bone_pose_position(field.pelvis).is_equal_approx(base.hips),"running hips kept "+form)
				for joint in ["thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r"]:
					var bone := skeleton.find_bone(joint)
					check(skeleton.get_bone_pose_rotation(bone).is_equal_approx(base.rotations[bone]),"running gait kept "+form+" "+joint)
		if held:
			check(peak_gather>.12,"Threadbloom free hand lifts visibly above the shoulder")
			for i in 3: check(peaks[i].distance_to(peaks[(i+1)%3])>.09,"three distinct Threadbloom beats")
		else:
			check(windup>.075 and follow>.075,"distinct attack load and recovery "+actions[0].clip)
			check(error<.002,"contact pose and mounted release "+str([actions[0].clip,body,error]))
		for actor in pair:
			Avatar.animate(actor,false,0.,form,{"maintaining":false},.2)
			check(not actor.field_rig.has("gesture_base"),"released pose cleared "+form)
			actor.model.free()

func inspect_sampling_independence(actor: Dictionary) -> void:
	var field: Dictionary=actor.field_rig
	var skeleton: Skeleton3D=field.skeleton
	var expected := Locomotion.clip_pose(skeleton,field.player,field.pelvis,"Idle",.5)
	for bone in skeleton.get_bone_count():
		skeleton.set_bone_pose_rotation(bone,Quaternion(Vector3.UP,.7)*skeleton.get_bone_pose_rotation(bone))
	var actual := Locomotion.clip_pose(skeleton,field.player,field.pelvis,"Idle",.5)
	for bone in skeleton.get_bone_count():
		check(expected.rotations[bone].angle_to(actual.rotations[bone])<.001,"omitted animation tracks resolve from neutral data, independent of previous attacks: "+skeleton.get_bone_name(bone))
