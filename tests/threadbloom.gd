extends SceneTree
const Avatar=preload("res://traveller_avatar.gd")
const Weapons=preload("res://weapon_visuals.gd")
const Field=preload("res://field_traveller.gd")
const Visual=preload("res://threadbloom_visuals.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Events=preload("res://combat_action_events.gd")
const Clock=preload("res://combat_clock.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,message:String)->void:
	if not ok:failed=true;printerr("FAIL Threadbloom: ",message)

func run()->void:
	if OS.get_environment("MYSTICAL_VALIDATION_RUN").is_empty() or not DirAccess.dir_exists_absolute("user://release-fixtures"):
		printerr("FAIL: disposable validation profile required");quit(2);return
	for body in 2:inspect_fit(body)
	await inspect_combat()
	if not failed:print("PASS: Threadbloom grip, source marker, one selected contact, moving tether, retarget cadence, Form, terrain/range/aim/occupant breaks and cleanup")
	quit(int(failed))

func inspect_fit(body:int)->void:
	var parent:=Node3D.new();root.add_child(parent)
	var actor:=Avatar.build(parent,body)
	actor.visual_weapon=Weapons.build(parent,1,1);actor.visual_weapon.reparent(actor.model,false)
	var prop:Node3D=actor.visual_weapon
	var marker:=prop.get_node("WeaponTip") as Node3D
	var authored:=prop.find_child("EffectOrigin",true,false) as Node3D
	for height:float in [.92,1.0,1.08]:
		actor.model.scale=Vector3(1,height,1)
		for speed:float in [0.0,3.5,7.0]:
			actor.speed=speed;actor.pace=1.0 if speed>0 else 0.0
			for step in 34:
				var active:=step>=3 and step<25
				var motion:Dictionary={"equipped":true,"maintaining":active,"clip":"Attack_wand_forward","delivery":"tether","combo":1,"aim_yaw":0.0}
				actor.gait_travel=speed/60.0;actor.gait_vector=Vector3.BACK*actor.gait_travel
				Avatar.animate(actor,active,step/34.0,"threadbloom",motion,1.0/60.0)
				Weapons.animate(actor,"threadbloom",step/34.0,active,0,3.3,motion)
				check(prop.global_transform.is_finite() and prop.global_position.distance_to(Field.hand(actor,false))<.003,"closed-fist grip remains attached")
				check(authored!=null and marker.global_position.distance_to(authored.global_position)<.001,"filament origin is the actual authored bloom marker")
	Visual.update(prop,Vector3(0,0,3),.1,true)
	var connection:Node3D=prop.get_node("ThreadbloomConnection")
	check(connection.visible and connection.get_child_count()==Visual.SEGMENTS*2+1,"bounded reusable filaments and one pulse")
	for i in 20:
		Visual.update(prop,Vector3(i*.03,0,3),i/20.0,true)
	check(connection.get_child_count()==Visual.SEGMENTS*2+1 and Vector3(connection.get_meta("endpoint")).is_equal_approx(Vector3(.57,.58,3)),"moving endpoint without accumulating nodes")
	Visual.apply_sight(prop,Vector3(-10,0,0),6.8);check(not connection.visible,"hidden target is not revealed")
	Visual.update(prop,Vector3(0,0,3),.2,true);Visual.update(prop,Vector3.ZERO,0,false)
	check(not connection.visible,"severed filament disappears")
	parent.free()

func aim_at(actor:Dictionary,point:Vector3)->Vector2:
	var delta:=Vector2(point.x-actor.pos.x,point.z-actor.pos.z)
	return delta.normalized()*(delta.length()+2.0)

func inspect_combat()->void:
	var world:Node=load("res://world.tscn").instantiate()
	var path:="res://.godot/threadbloom-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1]
	Expedition.set_membership(world,actor,true)
	actor.frame=1;actor.weapon_kind=1;actor.weapon=0;actor.secondary=0;actor.catalyst=0
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.mouse_aim=true;actor.aim_direction=Vector3.BACK
	actor[Actions.STATE]=Actions.State.new();Terrain.walls(world.battlefield,[])
	world.encounter.set_hp(-1,10000);world.tactics.position=Vector3(20,0,20);world.encounter.clear_scouts()
	var a:int=world.encounter.register_scout(world.make_scout(0,Vector3(0,0,2.8),1))
	var bystander:int=world.encounter.register_scout(world.make_scout(0,Vector3(0,0,1.35),2))
	var b:int=world.encounter.register_scout(world.make_scout(0,Vector3(2,0,1.8),3))
	for target in [a,b,bystander]:world.encounter.set_hp(target,1000)
	var stats:Dictionary=world.combat_build(actor).basic_stats()
	check(stats.name=="Threadbloom" and stats.interval==480 and is_equal_approx(float(stats.reach),3.3),"stable Weaver slot and provisional original per-hit/cadence values")
	var key:String=world.ActionIdentity.current_stamp(world,actor)
	var now:=Clock.now()+1000
	var aim:=aim_at(actor,world.enemy_position(a))
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,1,now)
	var first:int=world.encounter.hp(a)
	check(world.weapon_attacks.has_maintained(1) and first>=989 and first<=991 and world.encounter.hp(bystander)==1000 and world.encounter.hp(b)==1000,"cursor explicitly selects distant body; crossing bystander untouched")
	var pose:Dictionary=world.attack_animation_snapshot(actor,now)
	check(pose.get("maintaining",false) and pose.get("tether_pulsed",false) and pose.get("tether_point",Vector3.INF).is_equal_approx(world.enemy_position(a)),"authoritative projected endpoint and admitted pulse")
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,1,now+1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+1)
	check(world.encounter.hp(a)==first,"duplicate press cannot add a pulse")
	# Target and caster move independently. The same occupant remains linked.
	actor.pos=Vector3(.1,0,0);world.encounter.scout(a).pos=Vector3(.35,0,2.8)
	aim=aim_at(actor,world.enemy_position(a))
	world.mouse_controls.receive(world,1,aim,true,now+240,1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+479)
	check(world.encounter.hp(a)==first,"no early second pulse")
	world.mouse_controls.receive(world,1,aim,true,now+480,1)
	world.weapon_attacks.advance(world.weapon_attack_world,now+480)
	check(world.encounter.hp(a)<first and world.encounter.hp(bystander)==1000,"moving caster and target retain one selected contact")
	first=world.encounter.hp(a)
	# Move cursor to a different valid body; deadline is unchanged.
	aim=aim_at(actor,world.enemy_position(b))
	world.mouse_controls.receive(world,1,aim,true,now+600,1);world.weapon_attacks.advance(world.weapon_attack_world,now+600)
	var redirect_pose:Dictionary=world.attack_animation_snapshot(actor,now+600)
	check(world.encounter.hp(b)==1000 and redirect_pose.tether_point.is_equal_approx(world.enemy_position(b)) and not redirect_pose.tether_pulsed,"explicit redirect updates endpoint without an early pulse or pulse cue")
	world.mouse_controls.receive(world,1,aim,true,now+960,1);world.weapon_attacks.advance(world.weapon_attack_world,now+960)
	check(world.encounter.hp(a)==first and world.encounter.hp(b)<1000,"next due pulse reaches only redirected enemy")
	var hit:int=world.encounter.hp(b)
	world.mouse_controls.receive(world,1,aim,true,now+2400,1);world.weapon_attacks.advance(world.weapon_attack_world,now+2400)
	check(hit-world.encounter.hp(b) in range(9,12),"no catch-up burst")
	var hold:Dictionary=world.weapon_attacks.savepoint()
	check(hold.maintained[1].tether.id==b and world.weapon_attacks.suspension_savepoint().maintained.is_empty(),"rollback contains lock, suspension omits physical hold")
	world.weapon_attacks.cancel_held(1);world.weapon_attacks.restore_savepoint(hold)
	world.mouse_controls.receive_charge_edge(world,1,aim,"release",key,1,now+2401)
	hit=world.encounter.hp(b);world.weapon_attacks.advance(world.weapon_attack_world,now+3400)
	check(not world.weapon_attacks.has_maintained(1) and world.encounter.hp(b)==hit,"release cannot leave a pending hit")
	# Real Form contacts use one activation per pulse and only one victim.
	actor.pos=Vector3.ZERO;actor.secondary=world.Parts.index_of("plant:ember_fern");actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.encounter.scout(a).pos=Vector3(0,0,2.8)
	var contacts:Array=[]
	world.set_meta(Events.RECORD,func(row):
		if row.kind=="weapon_contact":contacts.append(row))
	aim=aim_at(actor,world.enemy_position(a))
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,2,now+3500)
	check(contacts.size()==1 and contacts[0].primary_affinity=="fire","exactly one real Fire Form receipt per pulse")
	Terrain.add_wall(world.battlefield,Rect2(-.3,1.4,.6,.2))
	world.mouse_controls.receive(world,1,aim,true,now+3550,2);world.weapon_attacks.advance(world.weapon_attack_world,now+3550)
	check(not world.weapon_attacks.has_maintained(1),"terrain obstruction severs immediately between pulses")
	Terrain.walls(world.battlefield,[])
	world.mouse_controls.receive(world,1,aim,true,now+3980,2);world.weapon_attacks.advance(world.weapon_attack_world,now+3980)
	check(contacts.size()==1,"cleared obstruction requires new press, not automatic recovery")
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,3,now+4000)
	world.encounter.scout(a).pos=Vector3(0,0,5)
	world.mouse_controls.receive(world,1,aim,true,now+4050,3);world.weapon_attacks.advance(world.weapon_attack_world,now+4050)
	check(not world.weapon_attacks.has_maintained(1),"range break")
	world.encounter.scout(a).pos=Vector3(0,0,2.8);actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,4,now+4500)
	world.mouse_controls.receive(world,1,Vector2(0,-1),true,now+4550,4);world.weapon_attacks.advance(world.weapon_attack_world,now+4550)
	check(not world.weapon_attacks.has_maintained(1),"aim break")
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,5,now+5000)
	world.encounter.set_hp(a,0)
	world.mouse_controls.receive(world,1,aim,true,now+5050,5);world.weapon_attacks.advance(world.weapon_attack_world,now+5050)
	check(not world.weapon_attacks.has_maintained(1),"dead target cannot hop to another nearby occupant")
	world.remove_meta(Events.RECORD)
	actor.secondary=0;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.encounter.register_scout(world.make_scout(0,Vector3(0,0,2.8),11),a);world.encounter.set_hp(a,1000)
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,6,now+5500)
	check(world.weapon_attacks.has_maintained(1),"new press can acquire a new occupant")
	world.encounter.register_scout(world.make_scout(0,Vector3(0,0,2.8),12),a);world.encounter.set_hp(a,1000)
	world.mouse_controls.receive(world,1,aim,true,now+5550,6);world.weapon_attacks.advance(world.weapon_attack_world,now+5550)
	check(not world.weapon_attacks.has_maintained(1) and world.encounter.hp(a)==1000,"same slot with new spawn identity cannot inherit the tether")
	# Exercise the actual Core command while a new tether is active.
	actor.weapon=world.Parts.index_of("plant:ember_fern");actor.core_ready_at=0;actor.core_cast_until=0;actor.cast_until=0
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	var start:=Clock.now()
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,7,start)
	check(world.weapon_attacks.has_maintained(1),"ready to test Core cancellation")
	var core=preload("res://core_combat.gd")
	world.garden_action(1,core.request(world,actor,Vector2(0,1),1.25))
	var cast:Dictionary=world.effect_timeline.core_records().get(1,{})
	check(not cast.is_empty() and int(actor.core_cast_until)-int(cast.get("release",0))==190,"existing 280 ms Core pose and 32 percent release retained")
	world.weapon_attacks.advance(world.weapon_attack_world,Clock.now())
	check(not world.weapon_attacks.has_maintained(1),"accepted Core cast terminates the weapon connection")
	# The existing combat sight policy distinguishes water from solid cover.
	var water:Array=[Terrain.Shape.shape("fixture_water","water",Terrain.rectangle(-.6,1.0,.6,1.8))]
	Terrain.area(world.battlefield,Terrain.rectangle(-10,-10,10,10),[],water)
	actor.core_ready_at=0;actor.core_cast_until=0;actor.cast_until=0;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.encounter.scout(a).pos=Vector3(0,0,2.8)
	check(world.battlefield.dash(actor.pos,world.enemy_position(a)).distance_to(world.enemy_position(a))>.5 and world.battlefield.combat_sight(actor.pos,world.enemy_position(a)),"water blocks travel but not combat sight")
	world.mouse_controls.receive_charge_edge(world,1,aim,"press",key,8,Clock.now())
	check(world.weapon_attacks.has_maintained(1),"tether can cross visible non-solid water")
	world.mouse_controls.receive_charge_edge(world,1,aim,"release",key,8,Clock.now())
	world.free();await process_frame
