extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Root=preload("res://tests/support/rootwrought_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Lifecycle=preload("res://player_lifecycle.gd")
const Waves=preload("res://enemy_expanding_waves.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Rootwrought: ",detail)
	if not ok:failed=true
	return ok

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="rootwrought_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/rootwrought-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(24000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()
	var slot:=Root.generate(game,actor)
	if require(slot>=0,"normal generated encounter admits actual Rootwrought"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Rootwrought heavy/weak contacts, passed band, hazard validity, trophy and cleanup")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	Root.lane(game,slot,actor)
	if not require(game.prepare_resumed_enemy_framework() and Root.lock_slam(game,slot,actor),"actual ordinary brain selects slam after independent sweep"):return
	var scout:Dictionary=game.encounter.scout(slot)
	var mark:Vector3=scout.attack.to;var due:int=scout.windup
	var hp:=Vitals.current_hp(actor);var seq:int=actor.get("damage_seq",0)
	actor.pos=mark;actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	Roll.advance(game,due)
	var wave:=Root.hazard(game);var life:=Lifecycle.generation(actor)
	if not require(not wave.is_empty() and Waves.valid(wave) and wave.wave.contacts==[life] and Vitals.current_hp(actor)<hp and int(actor.get("damage_seq",0))==seq+1,"authoritative heavy contact, one hazard, one receipt"):return
	var heavy:=hp-Vitals.current_hp(actor)
	hp=Vitals.current_hp(actor);actor.pos=mark+Vector3(3,0,0);actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	Roll.advance(game,due+720)
	if not require(Vitals.current_hp(actor)==hp and Root.hazard(game).is_empty(),"moving across wave after center cannot replay that life"):return
	actor.pos=Vector3(scout.pos)+Vector3(0,0,1.3)
	Roll.advance(game,int(scout.ready)-20)
	if not require(Root.lock_slam(game,slot,actor),"independent next heavy slam"):return
	mark=scout.attack.to;due=int(scout.windup)
	actor.pos=mark+Vector3(3,0,0);actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	seq=int(actor.get("damage_seq",0));hp=Vitals.current_hp(actor)
	Roll.advance(game,due+200)
	if not require(Vitals.current_hp(actor)==hp and float(Root.hazard(game).wave.front)<3.0,"no damage ahead of actual front"):return
	Roll.advance(game,due+520)
	if not require(Vitals.current_hp(actor)<hp and hp-Vitals.current_hp(actor)<heavy and Root.hazard(game).wave.contacts==[life] and int(actor.get("damage_seq",0))==seq+1,"one smaller delayed ordinary hit at actual front"):return
	Roll.advance(game,due+720)
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and Root.hazard(game).is_empty() and game.encounter_kill_records.filter(func(row):return row.kind==7).size()==1,"unchanged stable Colossus trophy and no stale hazard")
