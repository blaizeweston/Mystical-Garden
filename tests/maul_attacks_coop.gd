extends SceneTree
## Independent host/guest processes use real registration, input RPC and snapshots.
const Actions=preload("res://player_weapon_actions.gd")
const Session=preload("res://network_session.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Field=preload("res://field_traveller.gd")
var game: Node
var role: String
var base: String
var failed:=false
var swing_clips: Array[String]=[]
var heartquake_receipts: Dictionary={}

func check(ok: bool,message: String) -> void:
	if not ok:failed=true;printerr("FAIL Maul co-op ",role,": ",message)
func mark(key: String) -> void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE);file.store_string("ok")
func marked(key: String) -> bool:return FileAccess.file_exists(base+key)
func until(predicate: Callable) -> bool:
	var deadline:=Time.get_ticks_msec()+16000
	while Time.get_ticks_msec()<deadline and not predicate.call():await process_frame
	return predicate.call()
func _initialize() -> void:call_deferred("run")

func record_swings() -> void:
	for received in game.guest_replication.received_events():
		var event: Dictionary=received.event
		if event.kind=="swing" and event.get("form","")=="hammer":
			if not swing_clips.has(event.clip):swing_clips.append(event.clip)
			check(event.pattern=="sweep" and is_equal_approx(float(event.span),2.1),"same Maul hit indicator for both swings")
		if event.kind=="proc" and event.shape=="heartquake" and event.get("form")=="warden_card":
			check(event.pattern=="knockback" and int(event.combo)==-1,"host receipt identifies the pushed enemy and effect")
			heartquake_receipts[event.id]=true

func run() -> void:
	role=OS.get_cmdline_user_args()[0]
	base="res://.godot/maul-net-"+OS.get_cmdline_user_args()[1]
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role;game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest"
	root.add_child(game)
	if role=="host":await host_run()
	else:await guest_run()
	if game.network_session.transport()!=null:game.session_world.leave("Maul animation fixture")
	check(game.network_session.transport()==null,"transport released")
	game.queue_free();await process_frame
	if not failed:print("PASS: Maul co-op ",role," host-selected overhead/sweep, replicated grips, unchanged contact, return to ready and disconnect")
	quit(1 if failed else 0)

func host_run() -> void:
	check(game.session_world.host()==OK,"host opens")
	if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))):check(false,"registration");return
	var peer: int=game.players.keys().filter(func(id):return id!=1)[0]
	var player: Dictionary=game.players[peer]
	# Use real expedition admission so the disconnect has a real run identity,
	# return provenance, and statistics receipt for the continuation owner.
	var tree=game.Classes.connected_tree(int(player.frame))
	if tree.focus(player.character).is_empty():
		player.pos=game.Stage.HEART
		game.handle_loadout_action(peer,player,"learn_%d_%d"%[player.frame,tree.REQUEST_OFFSET])
	player.pos=game.stage.gate_position()
	if not game.Transactions.run(game,func():return game.expedition_transitions.admit(peer)):
		check(false,"real expedition admission for animation/disconnect case");return
	check(Expedition.is_wild(player) and player.has("garden_run_id"),"admission provides real return provenance")
	player.frame=0;player.weapon_kind=2;player.weapon=0;player.secondary=0;player.catalyst=0
	player.pos=Vector3.ZERO;player[Actions.STATE]=Actions.State.new()
	check(preload("res://tests/support/checkpoint_card_acquisition.gd").take(game,peer,"maul_heartquake"),"real guest checkpoint can acquire Heartquake")
	game.encounter.set_hp(-1,1000);game.encounter.clear_scouts()
	game.tactics.position=Vector3(0,0,1.6);game.tactics.ready_at=Time.get_ticks_msec()+60000;game.tactics.winding_up=false
	mark("ready")
	check(await until(func():return marked("checked")),"guest verifies both actions")
	check(game.enemy_health()<1000,"host resolves real weapon damage")
	check(player[Actions.STATE].basic_step()==2,"one admitted action per requested swing, no duplicate")
	mark("done")
	check(await until(func():return game.players.size()==1),"guest disconnects cleanly")

func guest_run() -> void:
	game.guest_character.data.appearance=preload("res://character_appearance.gd").DEFAULT.duplicate()
	game.guest_character.data.appearance[5]=1
	game.guest_character.save_profile()
	check(game.session_world.join()==OK,"guest joins")
	var peer:=game.multiplayer.get_unique_id()
	var action_ready := func() -> bool:
		var actor: Dictionary = game.players.get(peer,{})
		var avatar: Dictionary = game.stage.avatar_models.get(peer,{})
		return marked("ready") and game.network_session.role()=="Guest" and Expedition.is_wild(actor) \
			and actor.get("frame")==0 and actor.get("weapon_kind")==2 and avatar.has("field_rig") \
			and str(avatar.field_rig.player.current_animation)=="Ready_maul" \
			and not game.ActionIdentity.current_stamp(game,actor).is_empty()
	if not await until(action_ready):
		check(false,"authoritative action-ready guest");return
	check(not game.players[peer].has(Actions.STATE),"guest receives projection, no second host timeline")
	var clips: Array[String]=[]
	var returns: Array[String]=[]
	var input_id:=0
	for clip in ["Attack_maul_overhead","Attack_maul_sweep"]:
		var accepted:=false;var rendered:=false;var gripped:=false
		var charging:=false
		input_id+=1
		var key:String=game.ActionIdentity.current_stamp(game,game.players[peer])
		game.submit_charge_edge.rpc_id(1,Vector2(0,1),"press",key,input_id)
		var started:=Time.get_ticks_msec()
		var sent_release:=false
		var deadline:=Time.get_ticks_msec()+6000;var next_send:=0
		while Time.get_ticks_msec()<deadline and not (accepted and rendered and gripped):
			record_swings()
			var now:=Time.get_ticks_msec()
			if now>=next_send:next_send=now+50;game.submit_combat.rpc_id(1,Vector2(0,1),not sent_release,input_id)
			var projection: Dictionary=game.players[peer].get("attack_anim",{})
			charging=charging or (projection.get("charging",false) and projection.get("clip","")==clip)
			if not sent_release and now-started>=950:
				game.submit_charge_edge.rpc_id(1,Vector2(0,1),"release",key,input_id);sent_release=true
			accepted=accepted or (sent_release and projection.get("active",false) and not projection.get("charging",false) and projection.get("clip","")==clip)
			var actor: Dictionary=game.stage.avatar_models.get(peer,{})
			if not actor.is_empty() and str(actor.field_rig.player.current_animation)==clip:
				rendered=true
				var weapon: Node3D=actor.visual_weapon
				gripped=weapon.to_global(weapon.get_meta("handle")).distance_to(Field.hand(actor,false))<.012 and weapon.to_global(weapon.get_meta("support_grip")).distance_to(Field.hand(actor,true))<.012
			await process_frame
		game.submit_combat.rpc_id(1,Vector2(0,1),false,input_id)
		check(charging and accepted and rendered and gripped,"replicated hold, release, reviewed clip and two-hand attachment "+clip)
		if accepted:clips.append(clip)
		var recovery: String="Recover_maul_sweep" if clip=="Attack_maul_sweep" else "Recover_maul_overhead"
		var ready: String="Ready_maul_sweep" if clip=="Attack_maul_sweep" else "Ready_maul"
		var saw_recovery:=false;var saw_ready:=false
		deadline=Time.get_ticks_msec()+6000
		while Time.get_ticks_msec()<deadline and not saw_ready:
			record_swings()
			var actor: Dictionary=game.stage.avatar_models.get(peer,{})
			if not actor.is_empty():
				var current:=str(actor.field_rig.player.current_animation)
				saw_recovery=saw_recovery or current==recovery
				saw_ready=current==ready
			await process_frame
		check(saw_recovery and saw_ready,"guest plays return and rests after single "+clip)
		if saw_recovery:returns.append(recovery)
		await create_timer(.55).timeout
	check(clips==["Attack_maul_overhead","Attack_maul_sweep"] and returns.size()==2,"host alternation and both recoveries")
	check(swing_clips==["Attack_maul_overhead","Attack_maul_sweep"],"both authoritative swing events arrive in order")
	check(heartquake_receipts.size()==2,"exactly one confirmed Heartquake reaches the guest per charged swing")
	mark("checked");check(await until(func():return marked("done")),"host confirms damage")
