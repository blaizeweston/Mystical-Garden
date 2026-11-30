extends SceneTree
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Omen Lantern: ",why)

func _initialize()->void:call_deferred("run")

func run()->void:
	var world:Node=load("res://world.tscn").instantiate();var path:="user://omen-lantern-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=4;actor.weapon_kind=1;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK
	var center:=Vector3(0,0,2.5)
	Terrain.walls(world.battlefield,[Rect2(1.,2.25,.25,.50)])
	world.encounter.clear_scouts();world.encounter.set_hp(-1,1000);world.tactics.position=center
	world.tactics.boss_kind=-1;world.tactics.winding_up=false
	var targets:Array[int]=[-1]
	for i in 5:
		var at:=center+Vector3.BACK.rotated(Vector3.UP,2.4+float(i)*.6)*.95
		var id:int=world.encounter.register_scout(world.make_scout(0,at,i+1));world.encounter.set_hp(id,1000);targets.append(id)
	var entering:int=world.encounter.register_scout(world.make_scout(0,center+Vector3(0,0,-4.),6));world.encounter.set_hp(entering,1000)
	var blocked:int=world.encounter.register_scout(world.make_scout(0,center+Vector3(1.42,0,0),7));world.encounter.set_hp(blocked,1000)
	var outside:int=world.encounter.register_scout(world.make_scout(0,center+Vector3(0,0,4.),8));world.encounter.set_hp(outside,1000)
	var now:=preload("res://combat_clock.gd").now()
	world.mouse_controls.receive(world,1,Vector2(0,4.5),false,now)
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now),"real ordinary attack")
	var initial:Dictionary=world.weapon_attacks.views()[0];var roll:=int(initial.stats.preview_strike_hp)
	Case.advance(world,int(initial.release)-1);check(world.combat_events.is_empty() and world.enemy_health()==1000,"no warning or damage before cast release")
	Case.advance(world,int(initial.release));var omen:Dictionary=world.weapon_attacks.views()[0]
	check(omen.aim.is_equal_approx(center) and omen.due-int(initial.release)==650,"explicit ground point and delay")
	check(world.combat_events.any(func(e):return e.kind=="field" and e.shape=="omen_sigil") and not world.combat_events.any(func(e):return e.kind=="projectile"),"projection is direct, with no Seed Focus flight")
	actor.pos=Vector3(6,0,6);world.tactics.position=Vector3(5,0,5);world.encounter.scout(entering).pos=center
	Case.advance(world,int(omen.due)-1)
	check(targets.all(func(id):return world.encounter.hp(id)==1000) and world.encounter.hp(entering)==1000,"one genuine warning, no early damage")
	var saved:Dictionary=world.weapon_attacks.savepoint();world.weapon_attacks.clear();world.weapon_attacks.restore_savepoint(saved)
	Case.advance(world,int(omen.due))
	check(world.enemy_health()==1000 and targets.slice(1).all(func(id):return world.encounter.hp(id)==1000-roll) and world.encounter.hp(entering)==1000-roll,"six current intersecting bodies, entering and leaving, fixed ground centre")
	check(world.encounter.hp(blocked)==1000 and world.encounter.hp(outside)==1000,"cover and distant body excluded")
	check(world.weapon_attacks.is_empty() and world.combat_events.any(func(e):return e.shape=="omen_bloom"),"one resolved burst and no persistent damage")
	Case.advance(world,int(omen.due)+1000);check(world.encounter.hp(entering)==1000-roll,"no replay")
	actor.pos=Vector3.ZERO;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.mouse_controls.receive(world,1,Vector2(0,4.5),false,int(omen.due)+1500)
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,int(omen.due)+1500),"next omen independent")
	initial=world.weapon_attacks.views()[0];Case.advance(world,int(initial.release));omen=world.weapon_attacks.views()[0]
	Terrain.walls(world.battlefield,[Rect2(-.4,2.1,.8,.8)])
	Case.advance(world,int(omen.due));check(world.weapon_attacks.is_empty() and world.encounter.hp(entering)==1000-roll,"invalidated ground cancels outstanding projection")
	world.free();await process_frame
	if not failed:print("PASS: direct ground projection, delayed uncapped current occupancy, clear range, savepoint, invalid ground and no repeat")
	quit(int(failed))
