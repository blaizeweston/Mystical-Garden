extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Coil=preload("res://tests/support/coilpod_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Phase=preload("res://mob_sim/abilities/phase_shell.gd")
const Code=preload("res://expedition_suspend_codec.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Coilpod: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="coilpod_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/coil-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Cond.STATE]=actor[Cond.STATE].clear_all()
	var slot:=Coil.generate(game,actor)
	if require(slot>=0,"normal generated floor contains marked Coilpod"):exercise(game,actor,slot)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Coilpod physical armor, both beat locks, recovery/closed state, codec and trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	Coil.lane(game,slot,actor)
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(game.prepare_resumed_enemy_framework() and Phase.host_closed(scout,Clock.now()) and scout.framework_sequence==0,"closed and first-beat state from actual roster"):return
	var shell_hp:=Coil.attack(game,1,slot,8,false)
	if not require(shell_hp==6,"ordinary controlled direct weapon hit loses six HP from closed-shell eight authored HP"):return
	var mutations:int=scout.mutations
	scout.mutations|=game.Enemies.BARK
	if not require(Coil.attack(game,1,slot,4)==2,"independent Bark additionally protects actual closed shell"):return
	scout.mutations=mutations
	if not require(Wicker.lock(game,slot,Coil.LEFT) and scout.framework_sequence==0 and not Phase.host_closed(scout,Clock.now()),"only first left lock opens shell"):return
	var open_hit:=Coil.attack(game,1,slot,8,false)
	if not require(open_hit==8,"exact same ordinary direct delivery hits open body for eight HP"):return
	scout.mutations|=game.Enemies.BARK
	if not require(Coil.attack(game,1,slot,4)==3,"Bark remains while shell is open"):return
	scout.mutations=mutations
	var direction:=Coil.direction(scout);var hp:=Vitals.current_hp(actor)
	actor.pos=Vector3(scout.pos)-direction*1.55
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)==hp and scout.framework_sequence==1 and not Phase.host_closed(scout,Clock.now()),"evaded but actually released first beat opens full recovery and next beat"):return
	var recovery:int=scout.framework_recovery
	if not require(Coil.attack(game,1,slot,4)==4,"ordinary affinity contact is also full during exposed recovery"):return
	var saved:Dictionary=Code.new().decode(Code.new().encode(game.encounter.savepoint()))
	scout.framework_recovery="invalid"
	game.enemy_framework.invalidate()
	if not require(not game.enemy_framework.prepare(),"malformed shell recovery refuses adapter reconstruction"):return
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate();scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and scout.framework_sequence==1 and scout.framework_recovery==recovery and not Phase.host_closed(scout,Clock.now()),"codec restores true first recovery and right-beat eligibility"):return
	Roll.advance(game,recovery-30)
	actor.pos=Vector3(scout.pos)-direction*4.0
	Roll.advance(game,recovery)
	if not require(Phase.host_closed(scout,Clock.now()) and Coil.attack(game,1,slot,4)==3,"closure follows original recovery deadline, not a permanent armor bit"):return
	actor.pos=Vector3(scout.pos)-direction*1.55
	if not require(Wicker.lock(game,slot,Coil.RIGHT) and Coil.direction(scout).dot(direction)<-.8,"next lock changes actual direction and reopens"):return
	actor.pos=Vector3(scout.pos)+Coil.direction(scout)*1.55;actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)<hp and scout.framework_sequence==0 and not Phase.host_closed(scout,Clock.now()),"one independent second hit followed by exposed recovery"):return
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(row):return row.kind==11).size()==1,"original stable Hollowback trophy records exactly once")
