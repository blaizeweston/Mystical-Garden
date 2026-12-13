extends SceneTree
## Ordinary host and independent guest; actual field shape, recipient-local
## walk speed, planted state, and disappearance replicate without extra hits.
const Case=preload("res://tests/support/expedition_case.gd")
const Flora=preload("res://tests/support/pollenveil_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Pollen=preload("res://mob_sim/abilities/sustained_support.gd")
const Fields=preload("res://enemy_support_fields.gd")
var game:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Pollenveil ",role,": ",detail)
	return ok
func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE)
	file.store_var(value)
func marked(key:String)->bool:return FileAccess.file_exists(base+key)
func read(key:String)->Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()
func until(predicate:Callable)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if role=="host" and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()

func run()->void:
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="pollenveil_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/pollen-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Pollenveil ",role," live field state, recipient-local mobility and replicated removal")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true)
		p[Life.STATE]=p[Life.STATE].clear_inactive()
		p[Vitals.STATE]=p[Vitals.STATE].with_hp(100)
		p[Conditions.STATE]=p[Conditions.STATE].clear_grace()
	var own:Dictionary=game.players[1]
	var guest_peer:int=game.players.keys().filter(func(peer):return peer!=1)[0]
	var guest:Dictionary=game.players[guest_peer]
	Clock.begin_stepped(20000)
	var selected:=Flora.generate(game,own)
	if not require(not selected.is_empty(),"actual ordinary Pollenveil roster"):return
	Terrain.walls(game.battlefield,[])
	for slot in game.encounter.scout_count():game.encounter.despawn(slot)
	game.encounter.despawn(-1)
	var slot:=Flora.flower(game,Pollen.Strain.SLOW,Vector3.ZERO,0)
	var fighter:=Flora.fighter(game,Vector3(2,0,0),1)
	if not require(slot==0 and fighter==1,"real source and escort"):return
	own.pos=Vector3(8,0,0);guest.pos=Vector3(0,0,2.0)
	if not require(game.prepare_resumed_enemy_framework(),"native ready"):return
	Roll.step(game)
	var status=preload("res://combat_status.gd")
	status.sync(game,Clock.now())
	if not require(Fields.player_scale(game,own)==1.0 and is_equal_approx(Fields.player_scale(game,guest),.6),"only the guest actually inside the field is slowed"):return
	var own_start:Vector3=own.pos
	var guest_start:Vector3=guest.pos
	game.move_player(1,Vector2.RIGHT,.05);game.move_player(guest_peer,Vector2.RIGHT,.05)
	if not require(is_equal_approx(guest_start.distance_to(guest.pos)/own_start.distance_to(own.pos),.6),"each host-authoritative movement resolves its own membership"):return
	mark("planted",{"slot":slot,"point":game.encounter.scout(slot).pos,"guest":guest.pos})
	if not require(await until(func():return marked("planted-seen")),"guest sees planted slow strain and actual world position"):return
	game.encounter.despawn(fighter)
	Roll.step(game);status.sync(game,Clock.now())
	if not require(Fields.active_strains(game).is_empty() and Fields.player_scale(game,guest)==1.0 and Vitals.current_hp(guest)==100 and Vitals.current_hp(own)==100,"no escort removes the field without affecting either player's health"):return
	mark("released")
	if not require(await until(func():return marked("released-seen")),"guest sees removal"):return
	mark("done")

func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary guest join"):return
	if not require(await until(func():return marked("planted") and game.guest_replication.has_details()),"host publishes field"):return
	var expected:Dictionary=read("planted")
	var slot:int=expected.slot
	if not require(await until(func():return game.guest_replication.details().get("attack_hints",[]).any(func(h):return h.role=="pollen_field" and int(h.strain)==Pollen.Strain.SLOW and is_equal_approx(float(h.radius),3.8) and Vector3(float(h.from[0]),0,float(h.from[2])).is_equal_approx(expected.point))),"actual field footprint and strain"):return
	if not require(await until(func():return game.stage.scout_models[slot].get("pollen_strain",-1)==Pollen.Strain.SLOW and game.stage.scout_models[slot].get("botanical_pollen_active",false)),"replicated model and planted state"):return
	var rig:Node3D=game.stage.scout_models[slot].model.get_node("PollenCrown")
	if not require(await until(func():return rig.strain==Pollen.Strain.SLOW and rig.charge.visible and rig.opening>.99),"guest sees the correct open flower"):return
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return game.players.has(peer) and game.players[peer].pos.distance_to(expected.guest)<.03 and Vitals.current_hp(game.players[peer])==100),"recipient position and unchanged HP replicated"):return
	mark("planted-seen")
	if not require(await until(func():return marked("released") and not game.stage.scout_models[slot].get("botanical_pollen_active",true) and not game.guest_replication.details().get("attack_hints",[]).any(func(h):return h.role=="pollen_field")),"field and planted pose removed, strain retained"):return
	if not require(await until(func():return not rig.charge.visible and rig.opening<.01 and rig.strain==Pollen.Strain.SLOW),"guest retains the strain and closes the released flower"):return
	mark("released-seen")
	require(await until(func():return marked("done")),"host completes fixture")
