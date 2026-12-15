extends SceneTree
const Avatar=preload("res://traveller_avatar.gd")
const Weapons=preload("res://weapon_visuals.gd")
const Bulwark=preload("res://living_bulwark_visuals.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
const Contact=preload("res://weapon_contact.gd")
const Clock=preload("res://combat_clock.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Events=preload("res://combat_action_events.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:failed=true;printerr("FAIL Living Bulwark: ",label)

func run()->void:
	if OS.get_environment("MYSTICAL_VALIDATION_RUN").is_empty() or not DirAccess.dir_exists_absolute("user://release-fixtures"):
		printerr("FAIL: disposable validation profile required");quit(2);return
	for body in 2:
		inspect_model(body)
		inspect_weight_transfer(body)
		inspect_cycle(body)
	await inspect_combat()
	if not failed:print("PASS: Living Bulwark forearm fit, seed-to-crescent roots, terrain clipping, three pulse poses, six direct contacts, pulse timing, moving aim, Form receipts, input identity, cancellation and rollback")
	quit(int(failed))

func inspect_model(body:int)->void:
	var parent:=Node3D.new();root.add_child(parent)
	var actor:=Avatar.build(parent,body)
	actor.visual_weapon=Weapons.build(parent,0,0);actor.visual_weapon.reparent(actor.model,false)
	for height:float in [.92,1.0,1.08]:
		actor.model.scale=Vector3(1,height,1)
		for bracers in [false,true]:
			actor.bulwark_bracers=bracers
			for speed:float in [0.0,3.5,7.0]:
				actor.speed=speed;actor.pace=1.0 if speed>0.0 else 0.0
				for step in 24:
					actor.gait_travel=speed/60.0;actor.gait_vector=Vector3.BACK*actor.gait_travel
					var active:=step>=3 and step<18
					var action:Dictionary={"equipped":true,"maintaining":active,"aim_yaw":0.0}
					Avatar.animate(actor,active,step/24.0,"bulwark",action,1.0/60.0)
					Weapons.animate(actor,"bulwark",step/24.0,active,0.0,1.7,action)
					var prop:Node3D=actor.visual_weapon
					var marker:Node3D=prop.find_child("ForearmMount",true,false)
					var expected:=Bulwark.forearm_transform(actor)
					check(prop.global_transform.is_finite() and marker!=null and marker.global_position.distance_to(expected.origin)<.001,"calibrated forearm mount on both bodies/heights")
					if active and step in [3,12,17]:
						Bulwark.update_front(actor,Vector3.ZERO,Vector3.BACK,1.7,step/24.0,true)
						var seed:=prop.find_child("EffectOrigin",true,false) as Node3D
						for lane:MeshInstance3D in prop.get_node("MaintainedRootFront").get_children():
							var source:Vector3=lane.get_instance_shader_parameter("seed")
							var limits:Vector4=lane.get_instance_shader_parameter("front")
							check(lane.to_global(source).distance_to(seed.global_position)<.001,"each strand follows the actual moving shield seed")
							check(lane.custom_aabb.has_point(source) and lane.material_override==Bulwark.root_material,"bounds include seed and lanes reuse the shared material")
							check(is_equal_approx(limits.x,.85) and is_equal_approx(limits.y,1.7),"visible feet use the real crescent")
							check(limits.w<1.0 if step==3 else is_equal_approx(limits.w,1.0),"roots extend once and remain connected through subsequent pulses")
					if step==17:check(prop.global_basis.z.normalized().dot(Vector3.BACK)>.45,"presented shield faces the actual forward aim")
	Bulwark.update_front(actor,Vector3.ZERO,Vector3.BACK,1.7,.1,true)
	var front:Node3D=actor.visual_weapon.get_node("MaintainedRootFront")
	var seed_glow:MeshInstance3D=actor.visual_weapon.find_child("BulwarkSeedGlow",true,false)
	check(seed_glow!=null and seed_glow.visible and seed_glow.get_parent().name=="EffectOrigin","seed accent uses authored emission marker")
	check(front.visible and front.get_child_count()==Bulwark.CLUMPS,"bounded shared root-front geometry")
	for i in 24:Bulwark.update_front(actor,Vector3(i*.01,0,0),Vector3.RIGHT,1.7,.3,true)
	check(front.get_child_count()==Bulwark.CLUMPS and front.global_position.distance_to(Vector3(.23,0,0))<.001,"front follows movement without growing resources")
	Bulwark.update_front(actor,Vector3.ZERO,Vector3.BACK,1.7,.1,false)
	check(not front.visible and not seed_glow.visible,"front and seed accent hide immediately on release")
	parent.free()

## Match an unarmed twin on the same gait clock. The new weight transfer
## belongs to the visible rig only and must never leak into the next pose.
func inspect_weight_transfer(body:int)->void:
	var parent:=Node3D.new()
	root.add_child(parent)
	var actor:=Avatar.build(parent,body)
	var twin:=Avatar.build(parent,body)
	var rig:Skeleton3D=actor.field_rig.skeleton
	var reference:Skeleton3D=twin.field_rig.skeleton
	var hips:=rig.find_bone("pelvis")
	var lead:=rig.find_bone("foot_l")
	var rear:=rig.find_bone("foot_r")
	var head:=rig.find_bone("Head")
	var start:Transform3D=actor.model.transform
	var push:=Vector3.ZERO
	var feet:=[]
	for tick in range(-20,96):
		var held:=tick>=0 and tick<68
		var phase:=fposmod(tick/27.0,1.0)
		Avatar.animate(actor,held,phase,"bulwark",{"maintaining":held},1./60.)
		Avatar.animate(twin,false,0.0,"bulwark",{"maintaining":false},1./60.)
		var mount:=Bulwark.forearm_transform(actor)
		if tick==31:
			push=mount.origin
			check(rig.get_bone_global_pose(hips).origin.y<reference.get_bone_global_pose(hips).origin.y-.10,"committed hold sinks through the hips")
			check(rig.get_bone_global_pose(lead).origin.z>reference.get_bone_global_pose(lead).origin.z+.15,"lead boot steps toward the front")
			check(rig.get_bone_global_pose(rear).origin.distance_to(reference.get_bone_global_pose(rear).origin)<.012,"rear boot anchors the weight shift")
			check(rig.get_bone_global_pose(head).origin.y>push.y+.16,"gaze stays above the raised forearm")
			feet=[rig.get_bone_global_pose(lead).origin,rig.get_bone_global_pose(rear).origin]
		if tick==47:
			check(push.z-mount.origin.z>.15,"forearm drives and yields within each real pulse")
			check(rig.get_bone_global_pose(lead).origin.distance_to(feet[0])<.022 and rig.get_bone_global_pose(rear).origin.distance_to(feet[1])<.022,"held pulses do not repeatedly step")
		check(actor.model.position.z==start.origin.z and actor.model.position.x==start.origin.x and actor.model.basis==start.basis,"no horizontal root motion or heading change")
	for i in rig.get_bone_count():
		check(rig.get_bone_global_pose(i).is_equal_approx(reference.get_bone_global_pose(i)),"release restores underlying gait without residual IK")
	for tick in 60:
		for sample in [actor,twin]:
			sample.speed=3.5
			sample.pace=1.0
			sample.gait_travel=3.5/60.
			sample.gait_vector=Vector3.RIGHT*sample.gait_travel
		Avatar.animate(actor,true,tick/60.,"bulwark",{"maintaining":true},1./60.)
		Avatar.animate(twin,false,0.,"bulwark",{},1./60.)
		for foot in [lead,rear]:
			check(rig.get_bone_global_pose(foot).is_equal_approx(reference.get_bone_global_pose(foot)),"strafe keeps both boots on the imported gait")
	for sample in [actor,twin]:
		Avatar.animate(sample,true,.34,"bulwark",{"ability":true,"clip":"Cast"},1./60.)
	check(not actor.field_rig.has("bulwark_base") and not actor.field_rig.has("bulwark_present"),"cast interrupts the pose without leaving a held action")
	for i in rig.get_bone_count():
		check(rig.get_bone_global_pose(i).is_equal_approx(reference.get_bone_global_pose(i)),"cast starts on the same underlying pose after a hold")
	parent.free()

func inspect_cycle(body:int)->void:
	var parent:=Node3D.new()
	root.add_child(parent)
	var actor:=Avatar.build(parent,body)
	var rig:Skeleton3D=actor.field_rig.skeleton
	actor.visual_weapon=Weapons.build(parent,0,0)
	actor.visual_weapon.reparent(actor.model,false)
	var feet:=[rig.find_bone("foot_l"),rig.find_bone("foot_r")]
	var boots:=[Vector3.ZERO,Vector3.ZERO]
	var peaks:Array[Vector3]=[]
	var previous:=Vector3.ZERO
	var seed:=actor.visual_weapon.find_child("EffectOrigin",true,false) as Node3D
	for tick in range(-20,217):
		var held:=tick>=0
		var phase:=fposmod(tick/54.,1.)
		var motion:={"maintaining":held,"combo":1+floori(tick/54.)}
		Avatar.animate(actor,held,phase,"bulwark",motion,1./120.)
		Weapons.animate(actor,"bulwark",phase,held,0.,1.7,motion)
		Bulwark.update_front(actor,Vector3.ZERO,Vector3.BACK,1.7,phase,held)
		if tick==25:
			for i in 2:boots[i]=rig.get_bone_global_pose(feet[i]).origin
		if tick>=25:
			for i in 2:check(boots[i].distance_to(rig.get_bone_global_pose(feet[i]).origin)<.022,"pulse cycle keeps boots planted")
			check(seed.global_position.distance_to(previous)<.09,"smooth connection through changes of pose")
		if tick%54==15:peaks.append(seed.global_position)
		previous=seed.global_position
	check(peaks[1].y>peaks[0].y+.21,"second pulse lifts the Bulwark")
	check(peaks[2].y<peaks[0].y-.055 and peaks[2].x<peaks[0].x-.045,"third pulse drives low across the body")
	check(peaks[3].distance_to(peaks[0])<.055,"fourth pulse returns to the original push")
	# A guest can join partway through a hold without playing every earlier beat.
	for sequence in [17,18,19]:
		Avatar.animate(actor,true,15./54.,"bulwark",{"maintaining":true,"combo":sequence},1./120.)
		Weapons.animate(actor,"bulwark",15./54.,true,0.,1.7,{})
		check(seed.global_position.distance_to(peaks[(sequence-1)%3])<.06,"pose follows the received sequence")
	Avatar.animate(actor,false,0.,"bulwark",{"maintaining":false},.3)
	check(not actor.field_rig.has("bulwark_step"),"release clears the stored pose")
	parent.free()

func inspect_combat()->void:
	var world:Node=load("res://world.tscn").instantiate()
	var path:="res://.godot/bulwark-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1]
	Expedition.set_membership(world,actor,true)
	actor.frame=0;actor.weapon_kind=0;actor.weapon=0;actor.secondary=0;actor.catalyst=0
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.mouse_aim=true;actor.aim_direction=Vector3.BACK
	actor[Actions.STATE]=Actions.State.new();Terrain.walls(world.battlefield,[])
	world.tactics.position=Vector3(20,0,20);world.encounter.set_hp(-1,10000);world.encounter.clear_scouts()
	var targets:Array[int]=[]
	for i in 6:
		var at:=Vector3.BACK.rotated(Vector3.UP,lerpf(-.5,.5,i/5.0))*1.28
		var target:int=world.encounter.register_scout(world.make_scout(0,at,i+1))
		world.encounter.set_hp(target,1000);targets.append(target)
	var behind:int=world.encounter.register_scout(world.make_scout(0,Vector3(0,0,-1.3),8));world.encounter.set_hp(behind,1000)
	var center:int=world.encounter.register_scout(world.make_scout(0,Vector3.ZERO,9));world.encounter.set_hp(center,1000)
	var moved:int=world.encounter.register_scout(world.make_scout(0,Vector3(4.3,0,0),10));world.encounter.set_hp(moved,1000)
	var stats:Dictionary=world.combat_build(actor).basic_stats()
	check(stats.name=="Living Bulwark" and is_equal_approx(float(stats.damage),.5) and int(stats.interval)==450,"provisional 5 HP and 450 ms baseline")
	var shape:=Contact.describe("bulwark",stats)
	check(shape.pattern=="crescent" and Contact.outline(shape,Vector3.ZERO,Vector3.BACK).size()==66,"same annular sector for contact and outline")
	check(not Contact.accepts(world,center,Vector3.ZERO,Vector3.BACK,"bulwark",stats),"inner excluded area is real")
	Terrain.add_wall(world.battlefield,Rect2(-.22,.45,.44,.15))
	var offset:=Vector3(80,0,20)
	var holder:=Node3D.new()
	world.add_child(holder)
	holder.position=offset
	var rig:=Avatar.build(holder,0)
	rig.visual_weapon=Weapons.build(holder,0,0)
	Bulwark.update_front(rig,offset,Vector3.BACK,1.7,.1,true,world.battlefield,offset)
	var wall_front:Node3D=rig.visual_weapon.get_node("MaintainedRootFront")
	var middle:=wall_front.get_child(Bulwark.CLUMPS>>1) as MeshInstance3D
	check(not middle.visible and wall_front.get_child(0).visible,"near wall clips the blocked branches and leaves open lanes")
	Terrain.walls(world.battlefield,[])
	Terrain.add_wall(world.battlefield,Rect2(-.22,1.15,.44,.15))
	Bulwark.update_front(rig,offset,Vector3.BACK,1.7,.1,true,world.battlefield,offset)
	var clipped:Vector4=middle.get_instance_shader_parameter("front")
	check(middle.visible and clipped.y>.85 and clipped.y<=1.15,"roots end at the presentation terrain in the active sector")
	holder.free()
	Terrain.walls(world.battlefield,[])
	Terrain.add_wall(world.battlefield,Rect2(-.22,.45,.44,.15))
	check(not Contact.accepts(world,targets[2],Vector3.ZERO,Vector3.BACK,"bulwark",stats),"terrain blocks actual contact")
	Terrain.walls(world.battlefield,[])
	var key:String=world.ActionIdentity.current_stamp(world,actor)
	check(not key.is_empty(),"valid owner identity")
	var now:=Clock.now()+1000
	var protection=actor[world.Protection.STATE]
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,1),"press",key,1,now)
	check(world.weapon_attacks.has_maintained(1) and world.weapon_attacks.pending_count()==0,"first accepted press commits one immediate pulse")
	var first:Array=targets.map(func(t):return world.encounter.hp(t))
	check(first.all(func(h):return h>=993 and h<=997),"all six eligible enemies receive the same bounded direct roll")
	check(world.encounter.hp(behind)==1000 and world.encounter.hp(center)==1000 and world.encounter.hp(moved)==1000,"rear, hole and distant victims excluded")
	check(actor[world.Protection.STATE]==protection,"holding the shield does not grant protection")
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,1),"press",key,1,now+1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+1)
	check(targets.map(func(t):return world.encounter.hp(t))==first,"duplicate press and same-time advance cannot repeat a pulse")
	world.mouse_controls.receive(world,1,Vector2(0,1),false,now+10,0)
	check(world.weapon_attacks.has_maintained(1),"older heartbeat cannot cancel newer held action")
	world.mouse_controls.receive(world,1,Vector2(0,1),true,now+230,1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+449)
	check(targets.map(func(t):return world.encounter.hp(t))==first,"no early pulse")
	actor.pos=Vector3(3,0,0)
	world.mouse_controls.receive(world,1,Vector2(1,0),true,now+450,1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+450)
	check(world.encounter.hp(moved)<1000 and targets.map(func(t):return world.encounter.hp(t))==first,"pulse follows moved actor and retargeted aim")
	var moved_before:int=world.encounter.hp(moved)
	world.encounter.scout(moved).pos=Vector3(4.3,0,0)
	world.mouse_controls.receive(world,1,Vector2(1,0),true,now+1800,1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+1800)
	check(moved_before-world.encounter.hp(moved) in range(3,8),"missed simulation deadlines cannot burst catch-up damage")
	var held:Dictionary=world.weapon_attacks.savepoint()
	check(held.maintained.has(1) and world.weapon_attacks.suspension_savepoint().maintained.is_empty(),"rollback retains channel; suspension discards physical holds")
	world.weapon_attacks.cancel_held(1);world.weapon_attacks.restore_savepoint(held)
	check(world.weapon_attacks.has_maintained(1),"verified rollback can restore the live hold")
	world.mouse_controls.receive(world,1,Vector2(1,0),false,now+1801,1)
	moved_before=world.encounter.hp(moved)
	world.mouse_controls.receive_charge_edge(world,1,Vector2(1,0),"release",key,1,now+1802)
	world.weapon_attacks.advance(world.weapon_attack_world,now+3000)
	check(not world.weapon_attacks.has_maintained(1) and world.encounter.hp(moved)==moved_before,"release, duplicated release and future advances cannot leave damage")
	# Actual Form uses the existing direct-contact identity once per victim per pulse.
	actor.pos=Vector3.ZERO;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	actor.secondary=world.Parts.index_of("plant:ember_fern")
	for i in targets.size():world.encounter.scout(targets[i]).pos=Vector3.BACK.rotated(Vector3.UP,lerpf(-.5,.5,i/5.0))*1.28
	var contacts:Array=[]
	world.set_meta(Events.RECORD,func(row):
		if row.kind=="weapon_contact":contacts.append(row))
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,1),"press",key,2,now+3100)
	check(contacts.size()==6 and contacts.all(func(row):return row.primary_affinity=="fire" and row.activation==contacts[0].activation),"one Form activation per pulse, six distinct direct receipts")
	world.mouse_controls.tick(world,now+3400)
	world.weapon_attacks.advance(world.weapon_attack_world,now+4000)
	check(not world.weapon_attacks.has_maintained(1) and contacts.size()==6,"stale held input stops before next pulse")
	world.remove_meta(Events.RECORD)
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,1),"press",key,3,now+4100)
	actor.cast_until=now+5000
	world.weapon_attacks.advance(world.weapon_attack_world,now+4550)
	check(not world.weapon_attacks.has_maintained(1),"class cast cancels active channel")
	actor.cast_until=0;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,1),"press",key,4,now+5100)
	check(world.weapon_attacks.has_maintained(1),"new hold accepted after class cast")
	var before_dodge:Vector3=actor.pos
	world.dodge_player(1,Vector2(1,0))
	check(actor.pos.distance_to(before_dodge)>.1 and not world.weapon_attacks.has_maintained(1),"actual accepted dodge cancels the front")
	actor.pos=Vector3.ZERO;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,1),"press",key,5,now+5600)
	check(world.weapon_attacks.has_maintained(1),"new hold after dodge")
	Expedition.set_world(world,{"combat_epoch":world.participation.epoch()+1})
	world.weapon_attacks.advance(world.weapon_attack_world,now+6050)
	check(not world.weapon_attacks.has_maintained(1),"floor identity change cancels channel")
	world.free();await process_frame
