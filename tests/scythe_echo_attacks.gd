extends SceneTree
const Actions=preload("res://player_weapon_actions.gd")
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Life=preload("res://player_lifecycle.gd")
const Motion=preload("res://weapon_motion.gd")
const Contact=preload("res://weapon_contact.gd")
const Events=preload("res://combat_action_events.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Scythe echo: ",why)

func _initialize()->void:call_deferred("run")

func run()->void:
	var world:Node=load("res://world.tscn").instantiate();var path:="user://scythe-echo-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=3;actor.weapon_kind=1;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK
	Terrain.walls(world.battlefield,[]);world.encounter.clear_scouts();world.encounter.set_hp(-1,1000)
	var now:=preload("res://combat_clock.gd").now()
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now),"real accepted Scythe action")
	var first:Dictionary=world.weapon_attacks.views()[0];var roll:=int(first.stats.preview_strike_hp)
	var shape:=Contact.describe("scythe",first.stats)
	var original:=Vector3(1.1,0,0);actor.pos=original
	var front:=Vector3.BACK.rotated(Vector3.UP,float(shape.yaw_offset));var center:=original+front*1.4
	world.tactics.position=center
	var targets:Array[int]=[-1]
	for i in 5:
		var id:int=world.encounter.register_scout(world.make_scout(0,center+Vector3((i-2)*.13,0,0),i+1));world.encounter.set_hp(id,1000);targets.append(id)
	# Exercise the outer part of the follow-through at both damage times.
	var wing:=original+Vector3.BACK.rotated(Vector3.UP,deg_to_rad(50.))*2.35
	world.encounter.scout(targets.back()).pos=wing
	var entering:int=world.encounter.register_scout(world.make_scout(0,original+Vector3(7,0,7),6));world.encounter.set_hp(entering,1000)
	var receipts:Array=[];world.set_meta(Events.RECORD,func(row):
		if row.kind=="weapon_contact":receipts.append(row))
	Case.advance(world,int(first.release)-1);check(targets.all(func(t):return world.encounter.hp(t)==1000),"direct attack waits for authored release")
	Case.advance(world,int(first.release))
	check(targets.all(func(t):return world.encounter.hp(t)==1000-roll) and world.encounter.hp(entering)==1000,"six actual direct sector contacts")
	check(world.weapon_attacks.pending_count()==1 and receipts.size()==6,"one independent delayed record and only one direct event per target")
	var echo:Dictionary=world.weapon_attacks.views()[0];check(echo.weapon_echo and echo.origin.is_equal_approx(original) and echo.due-int(first.release)==450,"capture actual release origin and deadline")
	actor.pos=Vector3(7,0,6);world.tactics.position=Vector3(8,0,8);world.encounter.scout(entering).pos=wing
	for id in targets.slice(1):world.encounter.scout(id).pos=center
	Case.advance(world,int(echo.due)-1);check(world.encounter.hp(entering)==1000 and receipts.size()==6,"genuine warning with no early damage")
	var saved:Dictionary=world.weapon_attacks.savepoint();world.weapon_attacks.clear();world.weapon_attacks.restore_savepoint(saved)
	Case.advance(world,int(echo.due));var bonus:=maxi(1,roundi(roll*.4))
	check(world.enemy_health()==1000-roll and targets.slice(1).all(func(t):return world.encounter.hp(t)==1000-roll-bonus) and world.encounter.hp(entering)==1000-bonus,"echo is world-fixed, uncapped, and samples entering/leaving enemies")
	check(receipts.size()==6 and world.weapon_attacks.is_empty() and world.combat_events.any(func(e):return e.shape=="scythe_echo_burst"),"one secondary payoff, no reprocessed Form contacts")
	Case.advance(world,int(echo.due)+10);check(world.encounter.hp(entering)==1000-bonus,"resolved echo cannot replay")
	actor.pos=original;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0);world.tactics.position=center
	var next_at:=int(echo.due)+900
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,next_at),"next legal attack remains independent")
	var next:Dictionary=world.weapon_attacks.views()[0]
	world.tactics.position=original+Vector3.BACK.rotated(Vector3.UP,deg_to_rad(-111.))*2.58
	var before:int=world.enemy_health()
	Case.advance(world,int(next.release));echo=world.weapon_attacks.views()[0]
	check(next.stats.weapon_variant=="Attack_scythe_return" and world.enemy_health()==before-int(next.stats.preview_strike_hp),"return reaches the far hook once")
	check(echo.stats.weapon_variant==next.stats.weapon_variant,"delayed echo retains the return footprint")
	actor[Life.STATE]=Life.start_life();var hp:int=world.enemy_health();Case.advance(world,int(echo.due))
	check(world.weapon_attacks.is_empty() and world.enemy_health()==hp,"old life cancels pending echo without damage")
	world.remove_meta(Events.RECORD);world.free();await process_frame
	if not failed:print("PASS: direct six-target sweep, captured moving origin, one delayed spectral echo, entering/leaving, no recursive receipt and lifecycle cancellation")
	quit(int(failed))
