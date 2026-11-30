extends SceneTree
const Actions=preload("res://player_weapon_actions.gd")
const Case=preload("res://tests/support/weapon_attack_case.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Life=preload("res://player_lifecycle.gd")
var failed:=false
var world:Node
var actor:Dictionary

func check(ok:bool,why:String)->void:
	if not ok:failed=true;printerr("FAIL Briar Disc: ",why)

func _initialize()->void:call_deferred("run")

func launch(at:int)->Dictionary:
	world.weapon_attacks.clear();world.combat_events.clear();Terrain.walls(world.battlefield,[])
	actor.pos=Vector3.ZERO;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK;actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	world.encounter.set_hp(-1,1000);world.tactics.position=Vector3(0,0,2.0)
	check(world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,at),"ordinary disc ready before launch")
	var shot:Dictionary=world.weapon_attacks.views()[0]
	Case.advance(world,int(shot.release));shot=world.weapon_attacks.inspect(int(shot.queue_id))
	check(world.weapon_attacks.disc_projection(1).get("disc_away",false),"one away disc from accepted release")
	return shot

func run()->void:
	world=load("res://world.tscn").instantiate();var path:="user://disc-"+str(OS.get_process_id())
	world.progress.path=path+".garden";world.local_character.path=path+".character";world.guest_character.path=path+".guest"
	root.add_child(world);world.set_process(false);world.set_physics_process(false)
	actor=world.players[1];Expedition.set_membership(world,actor,true)
	actor.frame=2;actor.weapon_kind=2;actor.weapon=0;actor.secondary=0;actor.catalyst=0;actor.mouse_aim=true;actor[Actions.STATE]=Actions.State.new()
	world.encounter.clear_scouts()
	var scout:int=world.encounter.register_scout(world.make_scout(0,Vector3(1.3,0,2.0),1));world.encounter.set_hp(scout,1000)
	var now:=preload("res://combat_clock.gd").now()
	var shot:=launch(now);var roll:=int(shot.stats.preview_strike_hp)
	actor[Actions.STATE]=actor[Actions.STATE].with_ready_at(0)
	check(not world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,int(shot.release)+1),"no second physical disc before catch even with ready clock")
	Case.advance(world,int(shot.due));check(world.enemy_health()==1000-roll and world.encounter.hp(scout)==1000,"outbound contact, off-path excluded")
	var turn:Dictionary=world.weapon_attacks.inspect(int(shot.queue_id))
	check(turn.return_leg and turn.hits.is_empty() and turn.remaining==3,"fresh separate per-leg hit ledger")
	Case.advance(world,int(turn.return_tick)+150);var after:int=world.enemy_health()
	Case.advance(world,int(turn.return_tick)+150);check(world.enemy_health()==after,"same update cannot repeat a contact")
	Case.advance(world,int(turn.return_tick)+400)
	check(world.enemy_health()==1000-2*roll and world.encounter.hp(scout)==1000 and not world.weapon_attacks.disc_pending(1),"same enemy once per leg; disc returns and becomes available")
	shot=launch(now+3000);world.encounter.scout(scout).pos=Vector3(1.8,0,2.0);world.encounter.set_hp(scout,1000)
	Case.advance(world,int(shot.due));roll=int(shot.stats.preview_strike_hp)
	check(world.encounter.hp(scout)==1000,"off-lane target spared outbound")
	actor.pos=Vector3(4,0,0);turn=world.weapon_attacks.inspect(int(shot.queue_id));var saved:Dictionary=world.weapon_attacks.savepoint()
	world.weapon_attacks.clear();world.weapon_attacks.restore_savepoint(saved)
	check(world.weapon_attacks.disc_pending(1) and world.weapon_attacks.inspect(int(shot.queue_id)).return_leg,"savepoint retains the sole disc and return ledger")
	Case.advance(world,int(turn.return_tick)+500)
	print("DISC redirect roll=",roll," leader=",world.enemy_health()," crossing=",world.encounter.hp(scout)," pending=",world.weapon_attacks.pending_count())
	check(world.enemy_health()==1000-roll and world.encounter.hp(scout)==1000-roll and world.weapon_attacks.is_empty(),"moving player bends the return into a distinct actual target")
	shot=launch(now+6000);Case.advance(world,int(shot.due));turn=world.weapon_attacks.inspect(int(shot.queue_id))
	var before:int=world.enemy_health()
	Terrain.add_wall(world.battlefield,Rect2(-1.5,2.7,3,.20))
	Case.advance(world,int(turn.return_tick)+400)
	check(world.enemy_health()==before and world.weapon_attacks.is_empty(),"blocked return cannot strike through cover and recovers")
	shot=launch(now+9000);Case.advance(world,int(shot.due));turn=world.weapon_attacks.inspect(int(shot.queue_id))
	actor.pos=Vector3(20,0,20);Case.advance(world,int(shot.release)+2200)
	check(not world.weapon_attacks.disc_pending(1),"bounded late recovery cannot lock the weapon indefinitely")
	shot=launch(now+12000);actor[Life.STATE]=Life.start_life();Case.advance(world,int(shot.release)+100)
	check(world.weapon_attacks.is_empty() and world.weapon_attacks.disc_projection(1).is_empty(),"old life cannot retain an away disc")
	world.free();await process_frame
	if not failed:print("PASS: Briar Disc sole away weapon, separate leg contacts, moving return path, savepoint, cover, catch and finite recovery")
	quit(int(failed))
