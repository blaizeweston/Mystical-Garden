extends SceneTree
const Avatar := preload("res://traveller_avatar.gd")
const Weapons := preload("res://weapon_visuals.gd")
const Motion := preload("res://weapon_motion.gd")
const Field := preload("res://field_traveller.gd")
const Reviewed := preload("res://reviewed_weapon_attacks.gd")
const Talons := preload("res://graft_talon_visuals.gd")
const Snapshot := preload("res://world_snapshot.gd")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed=true
		printerr("FAIL reviewed weapons: ",message)

func _initialize() -> void: call_deferred("run")

func pose(actor: Dictionary, form: String, clip: String, phase: float, active: bool, step: int, delta := .016) -> void:
	var action := {"equipped":true,"clip":clip,"combo":step,"aim_yaw":0.0}
	Avatar.animate(actor,active,phase,form,action,delta)
	Weapons.animate(actor,form,phase,active,0,3.0,action)

func inspect(stage: Node3D, actor: Dictionary, body: int, form: String, class_id: int, weapon_id: int) -> void:
	var original_scale: Vector3=actor.model.scale
	if form=="fan":actor.model.scale.y=.92 if body==0 else 1.08
	var weapon := Weapons.build(stage,class_id,weapon_id)
	actor.visual_weapon=weapon
	weapon.reparent(actor.model,false)
	if form=="knives":
		actor.secondary_weapon=Weapons.build(stage,class_id,weapon_id,true)
		actor.secondary_weapon.reparent(actor.model,false)
	var rig: Skeleton3D=actor.field_rig.skeleton
	var contact := float(Motion.profile(form).release)
	var max_grip_error := 0.0
	var max_support_error := 0.0
	var max_release_error := 0.0
	var poses: Array[Quaternion]=[]
	for step in [1,2]:
		var clip: String=Motion.basic_variant(form,step).clip
		check(Snapshot.CLIPS.has(clip),"compact snapshot supports "+clip)
		pose(actor,form,clip,0,true,step)
		pose(actor,form,clip,0,false,step,Field.READY_HOLD_SECONDS if form=="scythe" else .50)
		var ready := weapon.global_transform.orthonormalized()
		for frame in 51:
			var phase := frame/50.0
			pose(actor,form,clip,phase,true,step)
			check(actor.field_rig.player.current_animation==clip,"visible rig plays "+clip)
			if form not in ["knives","whip"] and (form!="ring" or phase<contact*.55):
				var grip: Vector3=weapon.to_global(weapon.get_meta("handle"))
				max_grip_error=maxf(max_grip_error,grip.distance_to(Field.hand(actor,form=="bow")))
			if form in ["crossbow","scythe"]:
				max_support_error=maxf(max_support_error,weapon.to_global(weapon.get_meta("support_grip")).distance_to(Field.hand(actor,true)))
			if form=="crossbow":
				var model:Node3D=weapon.get_node("BarkArbalestModel")
				var primary:Node3D=model.find_child("GripPrimary",true,false)
				var support:Node3D=model.find_child("GripSupport",true,false)
				check(is_instance_valid(primary) and is_instance_valid(support),"prepared arbalest has actual hand attachment markers")
				if is_instance_valid(primary) and is_instance_valid(support):
					max_grip_error=maxf(max_grip_error,primary.global_position.distance_to(Field.hand(actor,false)))
					max_support_error=maxf(max_support_error,support.global_position.distance_to(Field.hand(actor,true)))
			if form=="scythe":
				var model:Node3D=weapon.get_node("HarvestScytheModel")
				var main:Node3D=model.find_child("GripPrimary",true,false);var support:Node3D=model.find_child("GripSupport",true,false);var tip:Node3D=model.find_child("WeaponTip",true,false)
				check(is_instance_valid(main) and is_instance_valid(support) and is_instance_valid(tip),"prepared Scythe includes the actual three attachment markers")
				if is_instance_valid(main) and is_instance_valid(support) and is_instance_valid(tip):
					check(main.global_position.distance_to(Field.hand(actor,false))<.024 and support.global_position.distance_to(Field.hand(actor,true))<.024 and tip.global_position.distance_to(weapon.get_node("WeaponTip").global_position)<.001,"prepared blade and grip markers remain aligned with the reviewed poses")
			if form=="knives":
				max_grip_error=maxf(max_grip_error,weapon.global_position.distance_to(Talons.mount(actor,false).origin))
				max_support_error=maxf(max_support_error,actor.secondary_weapon.global_position.distance_to(Talons.mount(actor,true).origin))
				check(weapon.global_transform.is_equal_approx(Talons.mount(actor,false)) and actor.secondary_weapon.global_transform.is_equal_approx(Talons.mount(actor,true)),"both plates follow forearm transforms")
			if form=="whip":
				var reference:=Weapons.grave_mount(actor,phase,true,Time.get_ticks_msec()/1000.0)
				max_grip_error=maxf(max_grip_error,weapon.global_position.distance_to(reference.origin))
				check(weapon.get_node("GraveGraspModel").find_child("HoverCenter",true,false).global_position.distance_to(weapon.global_position)<.002,"floating equipment follows its actual centre marker")
			if form=="bell":
				var grip:Node3D=weapon.get_node("BloomBellModel").find_child("GripPrimary",true,false)
				check(is_instance_valid(grip) and grip.global_position.distance_to(Field.hand(actor,false))<.003,"prepared Bell grip remains attached to the reviewed hand")
			if form=="censer":
				var grip:Node3D=weapon.get_node("OmenLanternModel").find_child("GripPrimary",true,false)
				check(is_instance_valid(grip) and grip.global_position.distance_to(Field.hand(actor,false))<.003,"prepared Lantern loop remains attached to the reviewed hand")
			if form=="bow" and phase>=contact*.85 and phase<contact:
				var nock: Vector3=weapon.get_node("NockedArrow").to_global(Vector3(0,.2,-.2))
				max_support_error=maxf(max_support_error,nock.distance_to(Field.hand(actor,false)))
			if frame==12: poses.append(rig.get_bone_pose_rotation(rig.find_bone("upperarm_r")))
		if form=="scythe":inspect_scythe_arc(actor,step,clip)
		pose(actor,form,clip,contact,true,step)
		if form=="censer":
			var panels:Array=weapon.get_meta("omen_panels")
			check(not panels.is_empty(),"actual Lantern emission texture is imported")
			if not panels.is_empty():
				var row:Dictionary=panels[0];var material:=row.mesh.get_active_material(row.slot) as ShaderMaterial
				var other:=Weapons.build(stage,4,1)
				var second:Dictionary=other.get_meta("omen_panels")[0]
				var independent:=second.mesh.get_active_material(second.slot) as ShaderMaterial
				check(material!=null and independent!=null and material!=independent and material.get_shader_parameter("lantern")>1.0 and is_equal_approx(independent.get_shader_parameter("lantern"),.28),"casting pulses only this Lantern, not another actor's material")
				other.free()
		if form=="fan":
			check(weapon.global_basis.get_scale().is_equal_approx(Vector3.ONE*.54),"Lyre keeps its reviewed size on tall and short travellers")
			var model:Node3D=weapon.get_node("ChorusLyreModel")
			var origin:Node3D=model.find_child("EffectOrigin",true,false)
			var offset:=Reviewed.release_offset(body,clip,actor.model.scale.y,1)
			max_release_error=maxf(max_release_error,origin.global_position.distance_to(actor.model.get_parent_node_3d().global_position+offset))
			var strings:Array=weapon.get_meta("lyre_strings")
			check(strings.size()==7 and not Reviewed.release_offset(body,clip,1.,0).is_finite(),"seven strings and a single release socket")
			var max_vibration:=0.0
			for i in strings.size():
				var row:Dictionary=strings[i]
				var upper:MeshInstance3D=row.upper;var lower:MeshInstance3D=row.lower
				var a:=upper.to_global(Vector3.DOWN*float(upper.mesh.height)*.5)
				var midpoint:=upper.to_global(Vector3.UP*float(upper.mesh.height)*.5)
				var b:=lower.to_global(Vector3.UP*float(lower.mesh.height)*.5)
				check(a.distance_to(model.find_child("StringTop%d"%(i+1),true,false).global_position)<.001 and b.distance_to(model.find_child("StringBottom%d"%(i+1),true,false).global_position)<.001,"both ends stay on the actual Lyre studs")
				check(midpoint.distance_to(lower.to_global(Vector3.DOWN*float(lower.mesh.height)*.5))<.001,"no string discontinuity during vibration")
				max_vibration=maxf(max_vibration,midpoint.distance_to(a.lerp(b,.5)))
			check(max_vibration>.001,"the imported strings visibly vibrate during the strum")
			const Models=preload("res://plant_weapon_models.gd")
			var strum:Vector3=Reviewed.mount(actor.field_rig,false)*Models.LYRE_STRUM_FIRST.lerp(Models.LYRE_STRUM_LAST,smoothstep(.23,.52,contact))
			check(Field.hand(actor,true).distance_to(strum)<.075,"free hand reaches the measured string row during the cast")
		elif Motion.is_projectile(form):
			var center := weapon.to_global(Vector3(0,.282,0)) if form=="ring" else weapon.to_global(Reviewed.sampled_point(actor.field_rig.reviewed,13)+(Vector3.UP*.02 if form=="crossbow" else Vector3.ZERO))
			var offset := Reviewed.release_offset(body,clip,actor.model.scale.y)
			max_release_error=maxf(max_release_error,center.distance_to(actor.model.get_parent_node_3d().global_position+offset))
			if form=="bow":
				check(is_equal_approx(weapon.global_basis.x.length(),1.35),"approved enlarged bow scale")
				var mesh: MeshInstance3D=weapon.get_meta("flex_mesh")
				check(mesh.get_blend_shape_value(0)>.95,"bow limbs flex at full draw")
			if form in ["bow","crossbow"]:check(not weapon.get_node("NockedArrow").visible,"one projectile at release")
			if form=="ring":check(not weapon.visible,"held disc hands off at release")
		pose(actor,form,clip,1,true,step)
		pose(actor,form,clip,0,false,step,.005)
		check(actor.field_rig.player.current_animation==clip.replace("Attack_","Recover_"),"individual recovery")
		pose(actor,form,clip,0,false,step,Field.READY_HOLD_SECONDS if form=="scythe" else .50)
		check(actor.field_rig.player.current_animation=="Ready_"+form+"_review","attack returns to ready")
		if form!="whip":check(ready.basis.get_rotation_quaternion().angle_to(weapon.global_transform.orthonormalized().basis.get_rotation_quaternion())<.01,"ready orientation recovered")
		if form=="bow":check(weapon.get_node("NockedArrow").visible,"ready arrow is nocked")
	print("Body ",body," ",form," maximum distances (metres) grip=",max_grip_error," support=",max_support_error," release=",max_release_error)
	var tolerance := .022 if form in ["knives","whip"] else .003
	check(max_grip_error<tolerance and max_support_error<tolerance,"props align with retargeted fingers on "+form)
	check(max_release_error<.006,"captured contact is near visible release on "+form)
	check(poses[0].angle_to(poses[1])>.025,"alternates have distinct upper-body poses: "+form)
	if form=="bow":
		var casting := {"equipped":true,"ability":true,"clip":"Cast"}
		Avatar.animate(actor,true,.4,form,casting,.016)
		Weapons.animate(actor,form,.4,true,0,3,casting)
		check(is_equal_approx(weapon.global_basis.x.length(),Reviewed.BOW_SCALE),"class actions keep the enlarged bow")
	if form in ["bell","censer"]: inspect_hanging(actor,form)
	if form=="scythe": inspect_scythe_handoff(actor)
	actor.model.scale=original_scale
	weapon.free()
	actor.erase("visual_weapon")
	if actor.has("secondary_weapon"):
		actor.secondary_weapon.free()
		actor.erase("secondary_weapon")

# Follow real meshes through the ready-to-relaxed transition and a full
# standing loop. Measure clearance against the carrying leg in rig space.
func inspect_hanging(actor: Dictionary, form: String) -> void:
	var weapon: Node3D = actor.visual_weapon
	var rig: Skeleton3D = actor.field_rig.skeleton
	var points := PackedVector3Array()
	for mesh: MeshInstance3D in weapon.find_children("*","MeshInstance3D",true,false):
		var local := weapon.global_transform.affine_inverse()*mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			points.append_array(local*vertices)
	var clip: String = Motion.basic_variant(form,1).clip
	var length: float = actor.field_rig.player.get_animation("Idle").length
	var min_gap := INF
	var rise := 1.
	var samples := 0
	pose(actor,form,clip,1.,true,1)
	for frame in ceili((1.+length)*30.):
		pose(actor,form,clip,0.,false,1,1./30.)
		if not actor.field_rig.at_ease: continue
		var held := rig.global_transform.affine_inverse()*weapon.global_transform
		rise = minf(rise,held.basis.y.normalized().y)
		var thigh := rig.get_bone_global_pose(rig.find_bone("thigh_r")).origin
		var knee := rig.get_bone_global_pose(rig.find_bone("calf_r")).origin
		var ankle := rig.get_bone_global_pose(rig.find_bone("foot_r")).origin
		for p in held*points:
			var near := Geometry3D.get_closest_point_to_segment(p,thigh,knee) if p.y>=knee.y else Geometry3D.get_closest_point_to_segment(p,knee,ankle)
			min_gap = minf(min_gap,p.distance_to(near))
		samples+=1
	print("CARRY ",form," frames=",samples," axis clearance=",min_gap," upright=",rise)
	check(not points.is_empty() and samples>=floori(length*30.) and min_gap>.115 and rise>.90,"hanging "+form+" clears the right leg through idle")

# The two imported attacks have opposite entry poses. Include their real
# recovery interval and the relaxed stance that a clip-only test skips.
func inspect_scythe_handoff(actor: Dictionary) -> void:
	var tip := actor.visual_weapon.get_node("WeaponTip") as Node3D
	var worst := 0.
	var jump := 0.
	var frame_of_peak := -1
	var duration := float(Motion.profile("scythe").duration)
	var previous := Vector3.ZERO
	var support := Vector3.ZERO
	var reach_step := 0.
	var low := INF
	var high := -INF
	var lift := -INF
	var cut_end := 0.
	var pickup_angle := 0.
	var windup := 0.
	for tick in range(-75,323):
		var step := clampi(1+floori(tick/58.),1,4)
		var clip: String = Motion.basic_variant("scythe",step).clip
		var elapsed := (tick-(step-1)*58)/60.
		var active := elapsed>=0. and elapsed<duration
		pose(actor,"scythe",clip,clampf(elapsed/duration,0.,1.),active,step,1./60.)
		var distance := tip.global_position.distance_to(previous)
		if tick>=0 and distance>worst:
			worst=distance
			frame_of_peak=tick
		if is_zero_approx(elapsed): jump=maxf(jump,distance)
		previous=tip.global_position
		var rig: Skeleton3D = actor.field_rig.skeleton
		if active:
			var phase := elapsed/duration
			var hook := rig.to_local(tip.global_position)
			var height := hook.y
			var angle := atan2(hook.x,hook.z)
			if step%2==1 and phase<=.69:
				cut_end=angle
			elif step%2==0:
				if is_zero_approx(elapsed):
					pickup_angle=angle
					windup=angle
					check(pickup_angle-cut_end>deg_to_rad(25.),"crossing carries past the cut and stays turned until the return")
				if phase<.2: windup=maxf(windup,angle)
				if tick-(step-1)*58==ceili(.2*duration*60.):
					check(windup-pickup_angle>deg_to_rad(10.),"return coils farther on the finishing side before reversing")
					print("SCYTHE end of cut, pickup, peak (deg) ",Vector3(cut_end,pickup_angle,windup)*180./PI)
			if is_zero_approx(elapsed):
				if step>1:
					var side := 1. if step%2==0 else -1.
					check(rig.to_local(tip.global_position).x*side>0., "follow-up begins on the side where the previous cut finished")
				low=INF
				high=-INF
			lift=maxf(lift,height)
			if phase>=.35 and phase<=.78:
				low=minf(low,height)
				high=maxf(high,height)
				check(not actor.field_rig.reviewed.has("pickup"),"windup has cleared before cutting")
				var normal := 1. if step%2==0 else -1.
				check(actor.visual_weapon.global_basis.z.normalized().y*normal>.99,"flat blade turns over before each change of direction")
			if phase>.78: check(high-low<.16 and low>.85,"stroke stays in one elevated band")
		var hand := rig.get_bone_global_pose(rig.find_bone("hand_l")).origin
		if tick>=0: reach_step=maxf(reach_step,hand.distance_to(support))
		support=hand
	print("SCYTHE tip step=",worst," at=",frame_of_peak," first frame=",jump," support hand=",reach_step)
	print("SCYTHE highest active hook=",lift)
	check(lift<1.5,"no overhead pickup between mowing strokes")
	check(reach_step<.19,"free hand reaches the shaft without snapping")
	check(jump<.08 and worst<.45,"no tip teleport from carry, between cuts or when lowering")
	check(not actor.field_rig.reviewed.has("pickup"),"finished scythe pickup cleared")
	# The next attack can be the return even after the avatar has
	# lowered the shaft. A direct spherical blend sent the hook overhead.
	check(actor.field_rig.at_ease,"paused before return")
	var scythe: Node3D = actor.visual_weapon
	var heel := scythe.to_global(Vector3(0.,1.1,0.))
	check(tip.global_position.y<heel.y-.40 and tip.global_position.y<Field.hand(actor,false).y-.20,"relaxed hook hangs below both the head and the hand")
	for tick in 15:
		pose(actor,"scythe","Attack_scythe_return",tick/(60.*duration),true,2,1./60.)
		var height: float = actor.field_rig.skeleton.to_local(tip.global_position).y
		check(height<1.5 and height>.30,"pickup clears the ground without popping overhead")
		if tick/(60.*duration)>=.35: check(height>.85,"return reaches cutting height before contact")
		check(tip.global_position.distance_to(previous)<.45,"smooth return from relaxed carry")
		previous=tip.global_position

func inspect_scythe_arc(actor: Dictionary, step: int, clip: String) -> void:
	var contact := float(Motion.profile("scythe").release)
	var variant := Motion.basic_variant("scythe",step)
	var start := 16 if step==1 else 17
	var weapon: Node3D=actor.visual_weapon
	var origin: Vector3=actor.model.global_position
	var crown:=Vector3(0,-INF,0);var outer:=Vector3(-INF,0,0)
	for mesh:MeshInstance3D in weapon.get_node("HarvestScytheModel").find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var vertices:PackedVector3Array=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var local:=weapon.to_local(mesh.to_global(vertex))
				if local.y>crown.y:crown=local
				if local.y>.6 and local.x>outer.x:outer=local
	check(crown.is_finite() and outer.is_finite(),"actual new blade geometry is sampled")
	# Measure the committed stroke on each rig. The return starts as
	# the rolled hook comes back from its coil, before it is fully flat.
	if step==2:
		pose(actor,"scythe","Attack_scythe_crossing",1.,true,1)
		pose(actor,"scythe","Attack_scythe_crossing",0.,false,1,.38)
		pose(actor,"scythe",clip,0.,true,step)
	var direction := 1. if step==1 else -1.
	var half_span := float(variant.span)*.5
	for finish in [false,true]:
		pose(actor,"scythe",clip,1. if finish else (.35 if step==1 else .21),true,step)
		var edge := weapon.to_global(crown) if not finish else (weapon.get_node("WeaponTip") as Node3D).global_position
		var boundary := float(variant.yaw_offset)+direction*(half_span if finish else -half_span)
		var angle := atan2(edge.x-origin.x,edge.z-origin.z)
		check(absf(angle-boundary)<deg_to_rad(4.),"sector follows the visible blade at both ends of "+clip)
	var previous := Vector3.ZERO
	var previous_tip := Vector3.ZERO
	var minimum := 180.0
	var maximum := -180.0
	for half_frame in range((start-1)*2,(start+8)*2+1):
		var time := half_frame/48.0
		var impact := 20/24.0
		var phase := contact*time/impact if time<=impact else contact+(1-contact)*(time-impact)/(30/24.0-impact)
		pose(actor,"scythe",clip,phase,true,step)
		var tip := weapon.get_node("WeaponTip") as Node3D
		var ray := tip.global_position-origin
		ray.y=0
		var heel := weapon.to_global(crown)-origin
		heel.y=0
		var lead := heel.signed_angle_to(ray,Vector3.UP)
		check(lead*(1 if step==1 else -1)>.18,"hook leads the back of the blade during "+clip)
		if is_equal_approx(phase,contact):
			# Contact still uses the original pose. The longer follow-through
			# shifts the sector centre away from the original contact angle.
			var axis := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(-26. if step==1 else -44.))
			check(heel.signed_angle_to(axis,Vector3.UP)*lead>0 and ray.signed_angle_to(axis,Vector3.UP)*lead<0,"blade crosses its authored direction at contact")
		if not previous.is_zero_approx():
			check(previous.signed_angle_to(ray,Vector3.UP)*(1 if step==1 else -1)>0,"sweep follows the "+clip+" direction")
			var travel := previous_tip.direction_to(tip.global_position)
			check(absf(travel.dot(weapon.global_basis.z.normalized()))<.25,"cut follows the blade plane")
		previous=ray
		previous_tip=tip.global_position
		for blade_point in [tip.global_position,weapon.to_global(crown),weapon.to_global(outer)]:
			var point: Vector3=blade_point-origin
			var angle := atan2(point.x,point.z)
			minimum=minf(minimum,rad_to_deg(angle))
			maximum=maxf(maximum,rad_to_deg(angle))
			check(absf(angle-float(variant.yaw_offset))<=float(variant.span)*.5,"cutting blade inside indicated "+clip+" sector")
	print(clip," cutting arc degrees ",minimum," to ",maximum)
	var line := preload("res://weapon_contact.gd").describe("scythe",{"pattern":"line","reach":3,"weapon_variant":clip})
	check(line.clip=="Attack_scythe_line" and line.pattern=="line" and is_zero_approx(float(line.yaw_offset)),"crafted line remains straight")

func run() -> void:
	var stage := preload("res://stage.gd").new()
	for form in ["bow","crossbow","ring","fan"]:
		for variant: Dictionary in Motion.profile(form).basic_variants:
			check(Reviewed.release_offset(1,variant.clip,1).is_finite(),"release before the remote rig loads")
	check(not Reviewed.release_offset(1,"unknown",1).is_finite(),"unknown clip has no release")
	var pivot := Node3D.new()
	root.add_child(pivot)
	var actor := Avatar.build(pivot)
	for body in 2:
		Avatar.swap(actor,body)
		actor.model.rotation.y=0
		for index in Reviewed.FORMS.size():
			var form: String=Reviewed.FORMS[index]
			inspect(stage,actor,body,form,2 if index<3 else 4 if form in ["bell","censer","fan"] else 3,index if index<3 else int({"knives":0,"scythe":1,"whip":2,"bell":0,"censer":1,"fan":2}[form]))
	stage.free()
	pivot.free()
	await process_frame
	if not failed: print("PASS: both travellers play the reviewed attacks, grips, releases and ready recoveries")
	quit(1 if failed else 0)
