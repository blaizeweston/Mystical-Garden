extends SceneTree
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
const Events=preload("res://combat_action_events.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Bloom Bell: ",why)

func _initialize()->void:call_deferred("run")

func run()->void:
	var world:Node=load("res://world.tscn").instantiate();var path:="user://bell-wave-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=4;actor.weapon_kind=0;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK
	var center:=Vector3(1.,0,0)
	Terrain.walls(world.battlefield,[Rect2(2.75,-.3,.30,.60)])
	world.encounter.clear_scouts();world.encounter.set_hp(-1,1000);world.tactics.position=center+Vector3(0,0,1.0)
	world.tactics.boss_kind=-1;world.tactics.winding_up=false
	var targets:Array[int]=[-1]
	for i in 5:
		var point:=Vector3.BACK.rotated(Vector3.UP,.72+float(i)*.63)*2.35
		var id:int=world.encounter.register_scout(world.make_scout(0,center+point,i+1));world.encounter.set_hp(id,1000);targets.append(id)
	var moving:int=world.encounter.register_scout(world.make_scout(0,center+Vector3(0,0,-3.6),6));world.encounter.set_hp(moving,1000)
	var outside:int=world.encounter.register_scout(world.make_scout(0,center+Vector3(0,0,4.2),7));world.encounter.set_hp(outside,1000)
	var blocked:int=world.encounter.register_scout(world.make_scout(0,center+Vector3(2.4,0,0),8));world.encounter.set_hp(blocked,1000)
	var now:=preload("res://combat_clock.gd").now()
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now),"real accepted Bell action")
	var initial:Dictionary=world.weapon_attacks.views()[0];var roll:=int(initial.stats.preview_strike_hp)
	actor.pos=center
	Case.advance(world,int(initial.release)-1);check(world.enemy_health()==1000 and world.combat_events.is_empty(),"wait for authored release")
	Case.advance(world,int(initial.release))
	var wave:Dictionary=world.weapon_attacks.views()[0];var began:=int(wave.began)
	check(wave.origin.is_equal_approx(center) and wave.aim==center and wave.due-began==450 and world.enemy_health()==1000,"fixed release centre and no instantaneous area hit")
	actor.pos=Vector3(9,0,9)
	Case.advance(world,began+150)
	check(world.enemy_health()==1000-roll and targets.slice(1).all(func(id):return world.encounter.hp(id)==1000),"near body is struck before the far bodies")
	world.encounter.scout(moving).pos=center+Vector3(0,0,-.5)
	Case.advance(world,began+180)
	check(world.encounter.hp(moving)==1000-roll,"sampled movement crossing the expanding band is a real contact")
	var saved:Dictionary=world.weapon_attacks.savepoint();world.weapon_attacks.clear();world.weapon_attacks.restore_savepoint(saved)
	Case.advance(world,began+450)
	check(targets.all(func(id):return world.encounter.hp(id)==1000-roll) and world.encounter.hp(moving)==1000-roll,"all six valid directions and moving target struck once")
	check(world.encounter.hp(outside)==1000 and world.encounter.hp(blocked)==1000,"range and obstructed targets excluded")
	check(world.weapon_attacks.is_empty(),"final swept interval resolves then expires")
	Case.advance(world,began+600);check(world.enemy_health()==1000-roll,"expired wave cannot replay")
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0);actor.pos=center
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,center,began+1000),"next wave accepted")
	initial=world.weapon_attacks.views()[0];Case.advance(world,int(initial.release))
	actor[Life.STATE]=Life.start_life();Case.advance(world,int(initial.release)+450)
	check(world.weapon_attacks.is_empty() and world.enemy_health()==1000-roll,"dead owner generation cancels unspent wave")
	world.free();await process_frame
	if not failed:print("PASS: captured expanding wave, moving/near/far contacts, uncapped once-per-target, terrain exclusion, savepoint and invalidation")
	quit(int(failed))
