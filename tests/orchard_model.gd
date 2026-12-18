extends SceneTree
## Sample the imported rig through the same owner used in live gameplay.
const Model=preload("res://orchard_model.gd")
const Motion=preload("res://orchard_motion.gd")
const Rules=preload("res://orchard_moves.gd")
var failed:=false

func check(ok:bool,message:String)->void:
	if not ok:failed=true;printerr("FAIL Orchard model: ",message)
	else:print("PASS ",message)

func _initialize()->void:call_deferred("run")

func check_pulses(actor:Dictionary,position:Vector3)->void:
	var state:Dictionary=actor.orchard_motion
	var rig:Skeleton3D=state.island.rig
	var seen:Dictionary={}
	var previous:=0.
	for number in range(1,4):
		var cue:={"mode":"orchard_slam_small" if number==1 else "orchard_wave_small","target":position+Vector3.BACK*3.,"total":1.3 if number==1 else 1.,"elapsed":.95 if number==1 else -.35,"pulse":number}
		Model.pose(actor,cue,position,Vector3.ZERO,.016)
		var raised:=rig.to_global(rig.get_bone_global_pose(state.body).origin)
		var braced:=0
		for chain in state.roots:
			var tip:int=chain.joints.back()
			var at:=rig.to_global(rig.get_bone_global_pose(tip).origin)
			var rest:Vector3=actor.model.to_global(state.island.bones[tip].rest_model.origin)
			if at.distance_to(rest)<.01:braced+=1
			elif at.y>rest.y+1.:seen[tip]=true
		check(braced==4 and seen.size()==2*number,"pulse %d lifts its own pair with four feet braced"%number)
		check(not state.earth.visible,"no premature ground impact on pulse %d"%number)
		cue.mode="orchard_wave_small";cue.elapsed=0.;cue.total=1.
		Model.pose(actor,cue,position,Vector3.ZERO,.016)
		var planted:=rig.to_global(rig.get_bone_global_pose(state.body).origin)
		check(raised.y>previous and raised.y-planted.y>.92 and planted.y<.25 and planted.distance_to(position)<.25,"pulse %d travels down to the existing wave center on release"%number)
		check(state.earth.visible and state.dust.mesh.get_surface_count()==1,"one soil wake on pulse %d"%number)
		previous=raised.y
		cue.elapsed=.45
		Model.pose(actor,cue,position,Vector3.ZERO,.016)
		check(not state.earth.visible and rig.get_bone_pose(state.body).is_equal_approx(state.island.bones[state.body].rest),"pulse %d settles without lingering into the next warning"%number)

func run()->void:
	var carrier:=Node3D.new();root.add_child(carrier)
	var model:Node3D=Model.make();carrier.add_child(model)
	var finishes:Dictionary={}
	var isolated:=true
	for tree:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var imported:=tree.mesh.surface_get_material(0) as StandardMaterial3D
		var finish:=tree.get_active_material(0) as StandardMaterial3D
		if imported==null or finish==null or imported==finish or imported.albedo_texture!=finish.albedo_texture:
			isolated=false
			continue
		if finishes.has(imported) and finishes[imported]!=finish:isolated=false
		finishes[imported]=finish
	check(isolated and finishes.size()==4,"ten crowns and one island share four local finishes without editing imported maps")
	var actor:Dictionary={"model":model,"orchard_phase":0,"phase":0.0}
	Model.pose(actor,{},Vector3.ZERO,Vector3.ZERO,.016)
	var state:Dictionary=actor.orchard_motion
	var player:AnimationPlayer=state.player
	check(state.rigs.size()==11,"one island rig and ten independent tree rigs")
	check(state.rigs.filter(func(entry):return entry.island).size()==1,"one island rig")
	var island:Skeleton3D=state.rigs.filter(func(entry):return entry.island)[0].rig
	check(island.get_bone_count()==25,"six four-joint roots and island body")
	check(player.has_animation(Motion.SPIN) and player.has_animation(Motion.SLAM) and player.has_animation(Motion.WALK),"three separately sampled authored takes")
	var body:=island.find_bone("Island body")
	var rest_height:=island.to_global(island.get_bone_global_pose(body).origin).y
	var cue:Dictionary={"mode":"orchard_slam","target":Vector3.BACK*3.0,"total":Rules.SLAM_WINDUP_MS*.001,"elapsed":Rules.SLAM_WINDUP_MS*.001*48.0/61.0}
	Model.pose(actor,cue,Vector3.ZERO,Vector3.ZERO,.016)
	var airborne:=island.to_global(island.get_bone_global_pose(body).origin).y
	cue.elapsed=cue.total;Model.pose(actor,cue,Vector3.ZERO,Vector3.ZERO,.016)
	var contact:=island.to_global(island.get_bone_global_pose(body).origin).y
	print("BODY Y rest=",rest_height," hang=",airborne," contact=",contact)
	check(airborne>rest_height+1.0 and contact<airborne-1.0,"airborne island and body-contact frame")
	check(is_equal_approx(player.current_animation_position,Motion.SLAM_HIT),"heavy wave uses authored frame 62")
	check_pulses(actor,Vector3.ZERO)
	var spin:Dictionary={"mode":"orchard_spin","target":Vector3.BACK*3.0,"total":Rules.SPIN_WINDUP_MS*.001,"elapsed":Rules.SPIN_WINDUP_MS*.001}
	Model.pose(actor,spin,Vector3.ZERO,Vector3.ZERO,.016)
	check(is_equal_approx(player.current_animation_position,Motion.SPIN_HIT),"circle strike uses flare frame 65")
	var plant:=island.find_bone("Front Left root 04")
	var strike_tip:=island.get_bone_global_pose(plant)
	var grit:MeshInstance3D=state.earth
	check(grit.visible and grit.mesh.get_surface_count()==1 and state.dust.mesh.get_surface_count()==1,"spin throws one batched earth wake and one dust surface")
	spin.elapsed=1.5
	Model.pose(actor,spin,Vector3.ZERO,Vector3.ZERO,.016)
	var load_pose:=island.global_transform*island.get_bone_global_pose(body)
	check(load_pose.basis.get_euler().y<-.53 and Vector3.UP.angle_to(load_pose.basis.y)>.09 and not grit.visible,"island loads weight across the rim before release")
	spin.elapsed=spin.total
	Model.pose(actor,spin,Vector3.ZERO,Vector3.ZERO,.016)
	check(island.get_bone_global_pose(plant).is_equal_approx(strike_tip) and state.earth==grit and grit.mesh.get_surface_count()==1,"resampling the same hit restores the same tip and replaces the wake")
	Model.pose(actor,{"mode":"orchard_spin_recover","target":Vector3.BACK,"total":2.3,"elapsed":2.3},Vector3.ZERO,Vector3.ZERO,.016)
	check(player.current_animation_position>4.8,"complete brake and replant sampled")
	var reset:=island.to_global(island.get_bone_global_pose(body).origin)
	check(reset.distance_to(Vector3.UP*rest_height)<.01 and not grit.visible and grit.mesh.get_surface_count()==0,"roots brake back onto the hit center without a lingering trail")
	Model.pose(actor,{},Vector3.ZERO,Vector3.ZERO,.016)
	carrier.position=Vector3.BACK*.35
	Model.pose(actor,{},carrier.position,Vector3.ZERO,.016)
	check(state.clip==Motion.WALK and is_equal_approx(float(state.gait),.35/Rules.WALK_STRIDE),"gait advances by actual movement distance")
	var gait:float=state.gait
	Model.pose(actor,{},carrier.position,Vector3.ZERO,.016)
	check(is_equal_approx(float(state.gait),gait),"stopping does not advance the walking cycle")
	actor.orchard_phase=Rules.CAGED_PHASE
	var anchored:=carrier.position
	Model.pose(actor,{"mode":"root_sweep","target":Vector3.RIGHT*3.0,"total":1.5,"elapsed":1.5},anchored,Vector3.ZERO,.016)
	var yaw:=model.rotation.y
	check_pulses(actor,anchored)
	var tip:=island.find_bone("Front Left root 04")
	var fixed_tip:Vector3=(model.global_transform*state.rigs.filter(func(entry):return entry.island)[0].bones[tip].rest_model).origin
	Model.pose(actor,{"mode":"orchard_wave_finisher","target":Vector3.FORWARD*3.0,"total":1.0,"elapsed":-.46},anchored,Vector3.ZERO,.016)
	check(island.to_global(island.get_bone_global_pose(tip).origin).distance_to(fixed_tip)<.02,"anchored finisher keeps root tip grounded during the lift")
	Model.pose(actor,{"mode":"orchard_wave_finisher","target":Vector3.FORWARD*3.0,"total":1.0,"elapsed":0.0},anchored,Vector3.ZERO,.016)
	check(carrier.position==anchored and is_equal_approx(model.rotation.y,yaw),"anchored final pose preserves actor position and orientation")
	carrier.queue_free();await process_frame
	if not failed:print("PASS: Orchard imported motion, frame markers and anchored pose")
	quit(1 if failed else 0)
