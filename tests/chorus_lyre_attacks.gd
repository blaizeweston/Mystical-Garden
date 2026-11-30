extends SceneTree
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Life=preload("res://player_lifecycle.gd")
const Events=preload("res://combat_action_events.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Chorus Lyre: ",why)

func _initialize()->void:call_deferred("run")

func run()->void:
	var world:Node=load("res://world.tscn").instantiate();var path:="user://chorus-lyre-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	var actor:Dictionary=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=4;actor.weapon_kind=2;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK
	Terrain.walls(world.battlefield,[]);world.encounter.clear_scouts();world.encounter.set_hp(-1,1000)
	world.tactics.position=Vector3(0,0,1.4);world.tactics.boss_kind=-1;world.tactics.winding_up=false
	var points:Array=[Vector3(1.4,0,1.8),Vector3(3.6,0,1.8),Vector3(5.8,0,1.8),Vector3(8.0,0,1.8)]
	var ids:Array[int]=[]
	for i in points.size():
		var id:int=world.encounter.register_scout(world.make_scout(0,points[i],i+1));world.encounter.set_hp(id,1000);ids.append(id)
	var now:=preload("res://combat_clock.gd").now()
	var receipts:Array=[];world.set_meta(Events.RECORD,func(row):
		if row.kind=="weapon_contact":receipts.append(row))
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now),"real accepted note")
	var shot:Dictionary=world.weapon_attacks.views()[0];var roll:=int(shot.stats.preview_strike_hp)
	check(shot.stats.targets==4 and shot.remaining==1,"four total contacts, one primary projectile")
	Case.advance(world,int(shot.release));check(world.combat_events.filter(func(e):return e.kind=="projectile").size()==1,"single actual projected note")
	Case.advance(world,int(shot.due));check(world.enemy_health()==1000-roll and receipts.size()==1 and ids.all(func(id):return world.encounter.hp(id)==1000),"only primary before scheduled hops")
	var hop:Dictionary=world.weapon_attacks.views()[0];var hp:=maxi(1,roundi(roll*.75))
	check(hop.resonance_hop and hop.due-int(shot.due)==90,"bounded secondary scheduled with actual delay")
	Case.advance(world,int(hop.due)-1);check(world.encounter.hp(ids[0])==1000,"no early hop")
	Case.advance(world,int(hop.due));check(world.encounter.hp(ids[0])==1000-hp and world.encounter.hp(ids[1])==1000,"nearest legal target first")
	var saved:Dictionary=world.weapon_attacks.savepoint();world.weapon_attacks.clear();world.weapon_attacks.restore_savepoint(saved)
	for i in 2:
		hop=world.weapon_attacks.views()[0];Case.advance(world,int(hop.due))
	check(ids.slice(0,3).all(func(id):return world.encounter.hp(id)==1000-hp) and world.encounter.hp(ids[3])==1000 and world.enemy_health()==1000-roll,"three unique secondary hops, fifth total target excluded")
	check(world.weapon_attacks.is_empty() and receipts.size()==1 and world.combat_events.filter(func(e):return e.shape=="chorus_arc").size()==3,"only real hop links, no extra ordinary proc")
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0);world.tactics.position=Vector3(0,0,1.4)
	Terrain.walls(world.battlefield,[Rect2(.8,.25,.25,3.4)])
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now+2000),"second note permitted")
	shot=world.weapon_attacks.views()[0];Case.advance(world,int(shot.release));Case.advance(world,int(shot.due))
	hop=world.weapon_attacks.views()[0];Case.advance(world,int(hop.due))
	check(world.weapon_attacks.is_empty() and ids.slice(0,3).all(func(id):return world.encounter.hp(id)==1000-hp),"cascade stops at actual cover")
	Terrain.walls(world.battlefield,[]);actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0);world.tactics.position=Vector3(0,0,1.4)
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now+4000),"third note permitted")
	shot=world.weapon_attacks.views()[0];Case.advance(world,int(shot.release));Case.advance(world,int(shot.due))
	hop=world.weapon_attacks.views()[0];actor[Life.STATE]=Life.start_life();Case.advance(world,int(hop.due))
	check(world.weapon_attacks.is_empty() and world.encounter.hp(ids[0])==1000-hp,"old owner life cancels pending cascade")
	var effects:Node=world.stage.get_node("CombatEffects")
	effects.observer=Vector3.ZERO;effects.sight=6.8
	var mesh:=ImmediateMesh.new();mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	effects.sight_ribbon(mesh,Vector3(6.3,.8,0),Vector3(8.5,.8,0),.048);mesh.surface_end()
	var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(vertices.size()==6 and Array(vertices).all(func(v):return Vector2(v.x,v.z).length()<=6.8001),"partially visible hop is clipped without displaying its hidden endpoint")
	world.remove_meta(Events.RECORD);world.free();await process_frame
	if not failed:print("PASS: single note, bounded ordered actual hops, no repeat or recursive receipt, cover and rollback")
	quit(int(failed))
