extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Thorn=preload("res://tests/support/thornweft_world_case.gd")
const Practice=preload("res://tests/support/thornweft_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Life=preload("res://player_lifecycle.gd")
const Paths=preload("res://enemy_runner_paths.gd")
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Thornweft: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="thornweft_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/thorn-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Cond.STATE]=actor[Cond.STATE].clear_all()
	var slot:=Thorn.generate(game,actor)
	if require(slot>=0,"normal generated marked Thornweft"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Thornweft, continuous front, settled pulse, retraction, curved patterns and stable trophy")
	quit(1 if failed else 0)
func exercise(game:Node,actor:Dictionary,slot:int)->void:
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,Thorn.MOVE),"ordinary shared first path lock"):return
	var capture:Dictionary=scout.attack.framework_release.duplicate(true);var due:int=scout.windup
	var hp:=Vitals.current_hp(actor);var life:=Life.generation(actor)
	actor.pos=Paths.v3(capture.points[3]);actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
	Roll.advance(game,due-20)
	if not require(Vitals.current_hp(actor)==hp and game.enemy_hazards.is_empty(),"full warning is not a damaging path"):return
	Roll.advance(game,due)
	var entry:=Practice.entry(game)
	if not require(not entry.is_empty() and Paths.valid(entry) and scout.framework_runner_phase==1 and Vitals.current_hp(actor)==hp,"one accepted captured path, not instantaneous damage"):return
	Roll.advance(game,int(entry.activate)+230)
	if not require(Vitals.current_hp(actor)<hp and entry.runner_path.contacts==[life],"moving front contacts actual current life once"):return
	hp=Vitals.current_hp(actor);actor.pos=Paths.v3(capture.points[-1]);actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
	Roll.advance(game,int(entry.activate)+900)
	if not require(Vitals.current_hp(actor)==hp and entry.runner_path.contacts==[life] and Runner.phase(Clock.now()-entry.activate,Paths.config())==2,"no replay as the same life travels ahead of the front"):return
	Roll.advance(game,int(entry.activate)+1880)
	if not require(Vitals.current_hp(actor)==hp and entry.runner_path.pulse==0,"settled phase has no early pulse"):return
	Roll.advance(game,int(entry.activate)+1900)
	if not require(Vitals.current_hp(actor)<hp and entry.runner_path.pulse==1,"shared settled pulse contacts the actual connected path"):return
	hp=Vitals.current_hp(actor)
	Roll.advance(game,int(entry.activate)+3100)
	if not require(Vitals.current_hp(actor)==hp and Paths.hint(entry,Clock.now()).runner_phase==3 and not Paths.hint(entry,Clock.now()).active,"retraction is explicitly non-damaging"):return
	Roll.advance(game,int(entry.until))
	if not require(Practice.entry(game).is_empty() and game.Bosses.free_hazard_slots(game)==32,"complete cleanup restores capacity"):return
	for pattern in [1,2]:
		actor.pos=Practice.at_range(game,scout.pos,Vector3.INF,pattern,slot%2==1)
		if not require(Vector3(actor.pos).is_finite() and Wicker.lock(game,slot,Thorn.MOVE),"actual next legal curved path"):return
		capture=scout.attack.framework_release.duplicate(true)
		if not require(capture.runner_pattern==pattern and Runner.valid_path(capture.points,capture.origin,capture.aim,pattern,3.7,slot%2==1),"exact independent authored curve"):return
		actor.pos=Paths.v3(capture.points[6]);actor[Cond.STATE]=actor[Cond.STATE].clear_grace();hp=Vitals.current_hp(actor)
		Roll.advance(game,int(scout.windup))
		entry=Practice.entry(game)
		if not require(not entry.is_empty() and entry.runner_pattern==pattern and Vitals.current_hp(actor)==hp,"curved warning commits one path"):return
		Roll.advance(game,int(entry.activate)+900)
		if not require(Vitals.current_hp(actor)<hp and entry.runner_path.contacts==[life],"actual curved advancing contact"):return
		actor.pos=game.battlefield.entry
		Roll.advance(game,int(entry.until))
	if not require(scout.framework_runner_phase==0,"all three accepted patterns cycle"):return
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(r):return r.kind==Thorn.KIND).size()==1,"stable Thornweft trophy once")
