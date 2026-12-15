extends SceneTree
const Actions=preload("res://player_weapon_actions.gd")
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Avatar=preload("res://traveller_avatar.gd")
const Weapons=preload("res://weapon_visuals.gd")
const Talons=preload("res://graft_talon_visuals.gd")
const Appearance=preload("res://character_appearance.gd")
var failed:=false
var world:Node
var actor:Dictionary

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Graft Talons: ",why)

func _initialize()->void:call_deferred("run")

func strike(at:int)->int:
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,at),"accepted real talon action")
	if world.weapon_attacks.is_empty():return 0
	var shot:Dictionary=world.weapon_attacks.views()[0];Case.advance(world,int(shot.release))
	return int(shot.stats.preview_strike_hp)

func marks()->Dictionary:
	return world.weapon_attacks.savepoint().talon_marks.get(1,{}).get("targets",{})

func inspect_combat()->void:
	world=load("res://world.tscn").instantiate();var path:="user://talons-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	actor=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=3;actor.weapon_kind=0;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK
	Terrain.walls(world.battlefield,[]);world.encounter.clear_scouts();world.encounter.set_hp(-1,1000);world.tactics.position=Vector3(0,0,1.0)
	var ids:Array[int]=[-1]
	for i in 5:
		var id:int=world.encounter.register_scout(world.make_scout(0,Vector3((i-2)*.14,0,1.05),i+1));world.encounter.set_hp(id,1000);ids.append(id)
	var now:=preload("res://combat_clock.gd").now();var roll:=strike(now)
	check(ids.all(func(t):return world.encounter.hp(t)==1000-roll) and marks().size()==6,"sweep hits six eligible bodies and creates six independent marks")
	world.weapon_attacks.clear();world.encounter.clear_scouts();world.encounter.set_hp(-1,1000);world.tactics.position=Vector3(0,0,1.)
	var b:int=world.encounter.register_scout(world.make_scout(0,Vector3(4,0,0),1));world.encounter.set_hp(b,1000)
	var akey:String=world.weapon_attack_world.target_token(-1);var bkey:String=world.weapon_attack_world.target_token(b)
	roll=strike(now+400);check(marks().size()==1 and marks()[akey].count==1,"first target only")
	world.tactics.position=Vector3(4,0,0);world.encounter.scout(b).pos=Vector3(0,0,1.)
	roll=strike(now+800);check(marks().size()==2 and marks()[akey].count==1 and marks()[bkey].count==1,"changing target does not transfer or erase partial buildup")
	world.tactics.position=Vector3(4,0,0);world.encounter.scout(b).pos=Vector3(4,0,0);roll=strike(now+1200)
	check(marks()[akey].count==1 and marks()[bkey].count==1,"miss does not build either mark")
	world.tactics.position=Vector3(-.18,0,1.);world.encounter.scout(b).pos=Vector3(.18,0,1.)
	roll=strike(now+1600);check(marks()[akey].count==2 and marks()[bkey].count==2,"multi-target action adds one per contacted spawn")
	var before_a:int=world.enemy_health();var before_b:int=world.encounter.hp(b)
	world.tactics.position=Vector3(-.18,0,1.);world.encounter.scout(b).pos=Vector3(.18,0,1.)
	roll=strike(now+2000)
	check(world.enemy_health()==before_a-roll-6 and world.encounter.hp(b)==before_b-roll-6 and marks().is_empty(),"third accepted contact detonates separately and consumes each mark")
	check(world.combat_events.filter(func(e):return e.shape=="talon_payoff").size()==2,"exactly two target-local payoffs")
	world.tactics.position=Vector3(0,0,1.);world.encounter.scout(b).pos=Vector3(4,0,0)
	strike(now+2400);var saved:Dictionary=world.weapon_attacks.savepoint();world.weapon_attacks.clear();world.weapon_attacks.restore_savepoint(saved)
	check(marks().size()==1 and marks()[akey].count==1,"queue rollback retains mark and identity")
	Case.advance(world,now+5600);check(marks().is_empty(),"expired mark leaves no state")
	world.tactics.position=Vector3(0,0,1.);strike(now+6000);actor.weapon_kind=1;Case.advance(world,now+6200)
	check(marks().is_empty(),"unequip invalidates partial marks")
	world.free()

# The three paired strips must advance from the bracer, arch above
# their chord and hook down into the swipe on either attacking arm.
func inspect_curve(prop: Node3D, left: bool, rig: Skeleton3D) -> void:
	var elbow := rig.get_bone_global_pose(rig.find_bone("lowerarm_l" if left else "lowerarm_r")).origin
	var wrist := rig.get_bone_global_pose(rig.find_bone("hand_l" if left else "hand_r")).origin
	var axis_world := rig.to_global(elbow).direction_to(rig.to_global(wrist))
	var previous := Vector3.ZERO
	for i in 3:
		var card: Dictionary = prop.get_meta("talon_cards")[2*i]
		var frame: Transform3D = card.node.global_transform
		var bend: Vector3 = frame.basis*Vector3(card.mat.get_shader_parameter("bend_local"))
		var fan := frame.basis*Vector3(card.mat.get_shader_parameter("fan_local"))
		var tip := frame.origin+frame.basis.y+fan-bend
		check(frame.basis.y.normalized().dot(axis_world)>.9999,"each claw follows the actual elbow to wrist axis")
		var axis := Vector3(tip.x,0.,tip.z).normalized()
		var swipe := Vector3.UP.cross(axis)*(-1. if left else 1.)
		check(frame.origin.distance_to(prop.to_global(Talons.ROOTS[i]))<.001,"individual tine starts on its bracer")
		check(bend.y>.14 and bend.dot(swipe)<-.01,"claw curves down into the swipe without flipping sideways")
		check(tip.length_squared()>0. and Vector2(tip.x,tip.z).length()<=1.701,"claw fits captured reach")
		if i>0:check((tip-previous).dot(swipe)>.12,"tips stay separate and in order")
		previous=tip

func inspect_visual()->void:
	for body in 2:
		for bracers in [false,true]:
			var root_node:=Node3D.new();root.add_child(root_node);var model:=Avatar.build(root_node,body)
			var look:=Appearance.DEFAULT.duplicate();look[5]=body;look[Appearance.BRACERS]=int(bracers);Appearance.apply(model,look)
			model.visual_weapon=Weapons.build(model.model,3,0);model.secondary_weapon=Weapons.build(model.model,3,0,true)
			for clip in ["Attack_knives_right","Attack_knives_left"]:
				var action:={"equipped":true,"clip":clip,"aim_yaw":0.,"span":1.3}
				for phase in [0.0,.14,.24,.36,.52,.62,.99]:
					Avatar.animate(model,true,phase,"knives",action,.016);Weapons.animate(model,"knives",phase,true,0,1.7,action)
					check(model.visual_weapon.global_transform.is_equal_approx(Talons.mount(model,false)) and model.secondary_weapon.global_transform.is_equal_approx(Talons.mount(model,true)),"mirrored forearm fits both bodies/bracer configurations")
					var active_prop:Node3D=model.secondary_weapon if clip.ends_with("_left") else model.visual_weapon
					var other:Node3D=model.visual_weapon if clip.ends_with("_left") else model.secondary_weapon
					var count:int=active_prop.get_meta("talon_cards").filter(func(c):return c.node.visible).size()
					check(count==(6 if phase>=.14 and phase<=.62 else 0) and other.get_meta("talon_cards").all(func(c):return not c.node.visible),"three separate crossed-card claws appear only for the attacking arm")
					if count==6:inspect_curve(active_prop,clip.ends_with("_left"),model.field_rig.skeleton)
					if phase==.36:check(active_prop.get_meta("talon_cards").all(func(c):return is_equal_approx(float(c.mat.get_shader_parameter("attack_reach")),1.7)),"shader is constrained to the captured visual reach")
			Weapons.animate(model,"knives",.36,true,0,0.0,{"equipped":true})
			check(not model.visual_weapon.get_node("TalonWake").visible
				and model.visual_weapon.get_meta("talon_cards").all(func(c):return not c.node.visible)
				and model.secondary_weapon.get_meta("talon_cards").all(func(c):return not c.node.visible),
				"a replicated zero-reach pose keeps both forearm props without a degenerate claw or wake")
			root_node.free()

func run()->void:
	inspect_combat();inspect_visual();await process_frame
	if not failed:print("PASS: Graft Talons six targets, independent marks, misses, exact payoffs, expiry and equip cleanup, mirrored rigs and phase-local hooked claws")
	quit(int(failed))
