extends SceneTree
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Motion=preload("res://weapon_motion.gd")
const Hits=preload("res://outgoing_hits.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Grave Grasp: ",why)

func _initialize()->void:call_deferred("run")

func run()->void:
	var world:Node=load("res://world.tscn").instantiate();var path:="user://grave-grasp-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=3;actor.weapon_kind=2;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK
	Terrain.walls(world.battlefield,[]);world.encounter.clear_scouts();world.encounter.set_hp(-1,1000)
	world.tactics.position=Vector3(0,0,3.1);world.tactics.boss_kind=-1;world.tactics.winding_up=false
	var targets:Array[int]=[-1]
	for i in 5:
		var id:int=world.encounter.register_scout(world.make_scout(0,Vector3((i-2)*.10,0,.7),i+1))
		world.encounter.set_hp(id,1000);targets.append(id)
	var outside:int=world.encounter.register_scout(world.make_scout(0,Vector3(1.8,0,2.1),6));world.encounter.set_hp(outside,1000)
	var now:=preload("res://combat_clock.gd").now()
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now),"accept real attack")
	var shot:Dictionary=world.weapon_attacks.views()[0];var roll:=int(shot.stats.preview_strike_hp)
	var original:Vector3=world.tactics.position
	Case.advance(world,int(shot.release)-1);check(world.enemy_health()==1000 and world.combat_events.is_empty(),"no pre-release hit or ground effect")
	Case.advance(world,int(shot.release))
	check(targets.all(func(id):return world.encounter.hp(id)==1000-roll) and world.encounter.hp(outside)==1000,"six intersecting targets hit once; off-path excluded")
	check(world.tactics.position.z<original.z-.5 and world.tactics.position.z>=original.z-.86,"lesser target drawn toward caster")
	check(world.combat_events.any(func(e):return e.kind=="swing" and e.shape=="grave_root_path" and e.pattern=="line") and world.combat_events.any(func(e):return e.kind=="link" and e.shape=="grave_draw"),"actual path and movement presentation")
	check(world.weapon_attacks.is_empty(),"no persistent tether or attack")
	world.encounter.clear_scouts()
	var stats:Dictionary=shot.stats.duplicate();stats.erase("cr02_action")
	for mode in ["winding","boss","rooted"]:
		world.encounter.set_hp(-1,1000);world.tactics.position=original;world.tactics.boss_kind=0 if mode=="boss" else -1
		world.tactics.winding_up=mode=="winding";world.tactics.rooted_until=now+1000 if mode=="rooted" else 0
		Hits.hit_world(world,1,-1,actor.pos,stats,now)
		check(world.enemy_health()<1000 and world.tactics.position.is_equal_approx(original),"damage remains, resistant "+mode+" does not move")
	world.tactics.boss_kind=-1;world.tactics.winding_up=false;world.tactics.rooted_until=0
	world.encounter.set_hp(-1,1000);world.tactics.position=original
	Terrain.walls(world.battlefield,[Rect2(-1,1.8,2,.4)])
	check(not preload("res://weapon_contact.gd").accepts(world,-1,actor.pos,Vector3.BACK,"whip",stats),"terrain blocks an otherwise intersecting enemy")
	var endpoint:Vector3=preload("res://outgoing_hit_context.gd").new(world,1).grave_endpoint(-1,original,actor.pos,2.,now,{"boss":false,"guardian":false,"winding":false,"bark":false})
	check(endpoint.z>2.2,"clearance stops pull before terrain")
	world.free();await process_frame
	if not failed:print("PASS: uncapped Grave Grasp path, actual release, lesser pull, resistance, clearance and lifecycle")
	quit(int(failed))
