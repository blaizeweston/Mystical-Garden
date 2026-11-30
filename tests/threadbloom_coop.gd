extends SceneTree
## Real admitted guest, normal RPCs and compact authoritative snapshots.
const Actions=preload("res://player_weapon_actions.gd")
const Session=preload("res://network_session.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Motion=preload("res://weapon_motion.gd")
const Clock=preload("res://combat_clock.gd")
var game:Node
var role:String
var base:String
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,message:String)->void:
	if not ok:failed=true;printerr("FAIL Threadbloom co-op ",role,": ",message)
func mark(name:String)->void:
	var file:=FileAccess.open(base+name,FileAccess.WRITE);file.store_string("ok")
func marked(name:String)->bool:return FileAccess.file_exists(base+name)
func until(predicate:Callable,service:=false)->bool:
	var deadline:=Time.get_ticks_msec()+16000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if service:
			var now:=Clock.now()
			game.mouse_controls.tick(game,now);game.weapon_attacks.advance(game.weapon_attack_world,now)
			game.send_expedition_state(.016)
		await process_frame
	return predicate.call()

func run()->void:
	if OS.get_environment("MYSTICAL_VALIDATION_RUN").is_empty() or not DirAccess.dir_exists_absolute("user://release-fixtures"):
		printerr("FAIL disposable profile required");quit(2);return
	role=OS.get_cmdline_user_args()[0];base="res://.godot/threadbloom-net-"+OS.get_cmdline_user_args()[1]
	game=load("res://world.tscn").instantiate();game.progress.path=base+role;game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest"
	root.add_child(game)
	if role=="host":await host_run()
	else:await guest_run()
	if game.network_session.transport()!=null:game.session_world.leave("Threadbloom fixture")
	check(game.network_session.transport()==null,"transport released")
	game.queue_free();await process_frame
	if not failed:print("PASS: Threadbloom co-op ",role," host selected, repeated contact, redirect, release and disconnect")
	quit(int(failed))

func host_run()->void:
	check(game.session_world.host()==OK,"host opens")
	if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))):check(false,"registration");return
	var peer:int=game.players.keys().filter(func(i):return i!=1)[0]
	var player:Dictionary=game.players[peer]
	var tree=game.Classes.connected_tree(int(player.frame))
	if tree.focus(player.character).is_empty():
		player.pos=game.Stage.HEART
		game.handle_loadout_action(peer,player,"learn_%d_%d"%[player.frame,tree.REQUEST_OFFSET])
	player.pos=game.stage.gate_position()
	if not game.Transactions.run(game,func():return game.expedition_transitions.admit(peer)):
		check(false,"real expedition admission");return
	game.set_physics_process(false)
	Terrain.walls(game.battlefield,[])
	player.frame=1;player.weapon_kind=1;player.weapon=0;player.secondary=0;player.catalyst=0;player.pos=Vector3.ZERO;player[Actions.STATE]=Actions.State.new()
	game.encounter.set_hp(-1,1000);game.encounter.clear_scouts();game.tactics.position=Vector3(0,0,2.8)
	var bystander:int=game.encounter.register_scout(game.make_scout(0,Vector3(0,0,1.35),1))
	var redirected:int=game.encounter.register_scout(game.make_scout(0,Vector3(2,0,1.8),2))
	game.encounter.set_hp(bystander,1000);game.encounter.set_hp(redirected,1000)
	mark("ready")
	check(await until(func():return marked("released"),true),"guest verifies release and redirect")
	check(game.enemy_health()<1000 and game.encounter.hp(redirected)<1000 and game.encounter.hp(bystander)==1000,"only selected occupants damaged")
	check(not game.weapon_attacks.has_maintained(peer) and player[Actions.STATE].basic_step()>=3,"no residual maintained primary")
	mark("verified")
	check(await until(func():return game.players.size()==1,true),"guest disconnects")
	game.mouse_controls.tick(game,Clock.now());game.weapon_attacks.advance(game.weapon_attack_world,Clock.now())
	check(not game.weapon_attacks.has_maintained(peer),"disconnect removes held target")

func guest_run()->void:
	game.guest_character.data.appearance=preload("res://character_appearance.gd").DEFAULT.duplicate()
	game.guest_character.data.appearance[5]=1
	game.guest_character.save_profile();check(game.session_world.join()==OK,"guest joins")
	var peer:=game.multiplayer.get_unique_id()
	if not await until(func():return marked("ready") and game.network_session.role()=="Guest" and game.guest_replication.has_details() and Expedition.is_wild(game.players.get(peer,{})) and Motion.form(game.players.get(peer,{}))=="threadbloom" and not game.ActionIdentity.current_stamp(game,game.players[peer]).is_empty()):
		check(false,"ready and identity");return
	if not await until(func():return game.stage.avatar_models.has(peer) and game.stage.avatar_models[peer].visual_weapon.has_node("ThreadbloomModel")):check(false,"bloom model initialized");return
	check(not game.players[peer].has(Actions.STATE),"guest has only projection")
	var stamp:String=game.ActionIdentity.current_stamp(game,game.players[peer])
	var aim:=Vector2(0,4.8)
	game.submit_charge_edge.rpc_id(1,aim,"press",stamp,1)
	var sequences:Array[int]=[]
	var redirected:=false;var saw_link:=false;var switched_at:=-1
	var deadline:=Time.get_ticks_msec()+3500
	var send_at:=0
	while Time.get_ticks_msec()<deadline and not (redirected and sequences.size()>=3):
		var now:=Time.get_ticks_msec()
		if now>=send_at:
			send_at=now+50;game.submit_combat.rpc_id(1,aim,true,1)
		var pose:Dictionary=game.players[peer].get("attack_anim",{})
		if pose.get("maintaining",false) and pose.has("tether_point"):
			if not sequences.has(int(pose.combo)):sequences.append(int(pose.combo))
			var prop:Node3D=game.stage.avatar_models[peer].visual_weapon
			var filaments:=prop.get_node_or_null("ThreadbloomConnection") as Node3D
			saw_link=saw_link or (filaments!=null and filaments.visible)
			if sequences.size()>=2 and switched_at<0:
				aim=Vector2(2,1.8).normalized()*(Vector2(2,1.8).length()+2);switched_at=now
			if switched_at>=0 and Vector3(pose.tether_point).x>1.0:redirected=true
		await process_frame
	game.submit_charge_edge.rpc_id(1,aim,"release",stamp,1);game.submit_combat.rpc_id(1,aim,false,1)
	check(sequences.size()>=3 and redirected and saw_link,"multiple host pulses, moved endpoint and real filament arrive")
	check(await until(func():
		var prop:Node3D=game.stage.avatar_models[peer].visual_weapon
		return not game.players[peer].get("attack_anim",{}).get("maintaining",false) and not prop.get_node("ThreadbloomConnection").visible),"release hides guest tether")
	var final_sequence:int=game.players[peer].attack_anim.combo
	await create_timer(.58).timeout
	check(game.players[peer].attack_anim.combo==final_sequence,"release does not replay pulses")
	mark("released");check(await until(func():return marked("verified")),"host confirms")
	# Disconnect during a fresh valid hold.
	game.submit_charge_edge.rpc_id(1,aim,"press",stamp,2)
	var started:=false;deadline=Time.get_ticks_msec()+1600
	while Time.get_ticks_msec()<deadline and not started:
		game.submit_combat.rpc_id(1,aim,true,2)
		await create_timer(.05).timeout
		started=game.players[peer].get("attack_anim",{}).get("maintaining",false)
	check(started,"fresh hold before disconnect")
	print("THREADBLOOM GUEST pulses=",sequences," redirected=",redirected," link=",saw_link)
	game.session_world.leave("Threadbloom fixture")
