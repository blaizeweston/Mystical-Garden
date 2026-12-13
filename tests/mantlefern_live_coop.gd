extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Mantle=preload("res://tests/support/mantlefern_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Weapon=preload("res://tests/support/weapon_attack_case.gd")
var game:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Mantlefern ",role,": ",detail)
	return ok
func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE);file.store_var(value)
func marked(key:String)->bool:return FileAccess.file_exists(base+key)
func read(key:String)->Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()
func until(predicate:Callable)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if role=="host" and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="mantlefern_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/mantle-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Mantlefern ",role," ordinary directional cover, guest root and confirmed projectile break")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Conditions.STATE]=p[Conditions.STATE].clear_all()
	var own:Dictionary=game.players[1]
	var peer:int=game.players.keys().filter(func(id):return id!=1)[0]
	var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(20000)
	var selected:=Mantle.generate(game)
	if not require(selected.size()==2,"ordinary registered fern and ally"):return
	var slot:int=selected[0];var ally:int=selected[1]
	Mantle.lane(game,slot,ally);own.pos=Vector3(1,0,-3);guest.pos=Vector3(8,0,-7)
	var scout:Dictionary=game.encounter.scout(slot);var friend:Dictionary=game.encounter.scout(ally)
	var prepared:bool=game.prepare_resumed_enemy_framework()
	var locked:bool=prepared and Wicker.lock(game,slot,"willow_snare")
	if not locked:
		var sim=game.enemy_framework.sim if game.enemy_framework!=null else null
		print("MANTLE pair plant diagnostic ",{"prepared":prepared,"error":game.enemy_framework.error if game.enemy_framework!=null else "no adapter","slot":slot,"scout":scout,"own_at":own.pos,"guest_at":guest.pos,"ready":Session.ready_for(own),"membership":game.participation.active(),"native_active":sim.pool.active if sim!=null else [],"native_behaviour":sim.pool.behaviour[slot] if sim!=null else -1,"native_targets":sim.party.present if sim!=null else [],"native_sight":sim.perception.sees(slot,0) if sim!=null else false,"native_attack_ready":sim.rules.attack_ready(slot,0,sim.clock.tick) if sim!=null else false,"native_in_reach":sim.abilities.in_reach(slot,0,0) if sim!=null else false})
	if not require(locked,"real host screen warning"):return
	Roll.advance(game,int(scout.windup))
	if not require(not scout.get("framework_screen",{}).is_empty(),"real host plant"):return
	var direction:Vector2=scout.framework_screen.direction
	var forward:=Vector3(direction.x,0,direction.y);var side:=Vector3(-direction.y,0,direction.x)
	var origin:Vector3=scout.pos
	guest.pos=origin+forward*1.05
	friend.pos=origin-forward*2+side*.3
	own.pos=origin+forward*4+side*3
	mark("planted",{"slot":slot,"ally":ally,"direction":forward})
	if not require(await until(func():return marked("planted-seen")),"guest presents actual screen and hidden ally"):return
	if not require(Wicker.lock(game,slot,"mantlefern_grasp"),"actual guest-targeted grasp"):return
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(guest)==100 and guest[Conditions.STATE].root_active(Clock.now()) and not own[Conditions.STATE].root_active(Clock.now()),"recipient-specific root without damage to either participant"):return
	mark("root")
	if not require(await until(func():return marked("root-seen")),"guest observes authoritative zero motion scale and unchanged HP"):return
	Roll.advance(game,int(guest[Conditions.STATE].root_until_ms()))
	guest.pos=origin+forward*3.0+side*1.0;friend.pos=origin-forward*2.0+side*1.0
	own.pos=guest.pos;Mantle.bow(own);own.facing=-forward;own.aim_direction=-forward
	var ally_hp:int=game.encounter.hp(ally);var fern_hp:int=game.encounter.hp(slot)
	var shot_id:=Weapon.schedule(game,1,own.pos,{"damage":float(scout.framework_screen.remaining)/10.0+1,"reach":7.0,"targets":4,"pattern":"pierce","knockback":-.35,"freeze_aim":true},Clock.now(),"bow",300)
	var shot:Dictionary=game.weapon_attacks.inspect(shot_id)
	if not require(shot_id>0,"real host projectile admitted"):return
	Weapon.advance(game,int(shot.release));shot=game.weapon_attacks.inspect(shot_id)
	if not shot.is_empty():Weapon.advance(game,int(shot.due)+1)
	if not require(game.encounter.hp(slot)<fern_hp and game.encounter.hp(ally)==ally_hp and scout.get("framework_screen",{}).is_empty(),"peer-shared screen stops piercing shot with full host contact, then breaks"):return
	mark("broken",{"hp":game.encounter.hp(slot),"ally_hp":ally_hp})
	if not require(await until(func():return marked("broken-seen")),"guest sees released sight, real HP and folded curtain"):return
	mark("done")

func pose(slot:int)->Dictionary:return game.stage.get_meta("enemy_attack_poses",{}).get(slot,{})
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():return marked("planted") and game.guest_replication.has_details()),"host publishes screen"):return
	var expected:Dictionary=read("planted");var slot:int=expected.slot;var ally:int=expected.ally
	if not require(await until(func():return pose(slot).has("screen_direction") and Vector3(pose(slot).screen_direction).is_equal_approx(expected.direction) and game.stage.scout_models[slot].get("botanical",false) and not game.stage.support_models[ally].visible),"guest applies exact active facing and screen-specific sight, not a fabricated hit target"):return
	var rig:Node3D=game.stage.scout_models[slot].model.get_node("FrondScreen")
	if not require(await until(func():return rig.planted and rig.body.get_blend_shape_value(2)>.99 and rig.body.material_override==rig.surface and rig.global_basis.z.is_equal_approx(expected.direction)),"guest draws textured arch on the locked screen normal at world scale"):return
	mark("planted-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("root") and game.players.has(peer) and float(game.players[peer].get("motion_scale",1.0))==0.0 and Vitals.current_hp(game.players[peer])==100),"guest movement projection reflects root without fictitious damage"):return
	mark("root-seen")
	if not require(await until(func():return marked("broken") and not pose(slot).has("screen_direction") and game.stage.support_models[ally].visible and game.enemy_health(slot)==int(read("broken").hp) and game.enemy_health(ally)==int(read("broken").ally_hp)),"guest screen and sight retire with exact authoritative HP"):return
	if not require(await until(func():return not rig.planted and rig.surface.get_shader_parameter("braced")==0.),"guest drops active highlights with the screen"):return
	mark("broken-seen")
	require(await until(func():return marked("done")),"host completes fixture")
