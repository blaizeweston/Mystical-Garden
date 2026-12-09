extends SceneTree
const Case=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://orchard_moves.gd")
const Fight=preload("res://orchard_fight.gd")
const Hazards=preload("res://orchard_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const Gate=preload("res://persistence_writer_integration.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const G="user://saves/slot_1/garden.cfg"

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:printerr("FAIL: Orchard suspend ",label);quit(1)
	else:print("PASS ",label)
	return ok

func run()->void:
	if not check(Case.isolated("orchard_suspend") and DirAccess.dir_exists_absolute("user://release-fixtures"),"isolated guarded storage"):return
	var phase:String=OS.get_cmdline_user_args()[0]
	set_meta(Gate.VALIDATION_ROUTE,true)
	var title:Node=load("res://main_menu.tscn").instantiate();root.add_child(title);current_scene=title
	if phase=="write":
		title.new_button.pressed.emit();title.creator.name_field.text="Orchard Keeper";title.creator.confirmed.emit()
		if current_scene==title:title.new_button.pressed.emit()
	else:
		if not check(title.continue_button.text=="Continue Expedition" and not title.continue_button.disabled,"received durable suspended expedition option"):return
		title.continue_button.pressed.emit()
	var game:Node=current_scene
	if not check(game!=title and game.persistence_session.owns_leases(),"ordinary guarded Garden opened: "+title.notice.text):return
	game.set_physics_process(false)
	var actor:Dictionary=game.players[1]
	if phase=="write":
		actor[game.Session.STATE]=game.network_session.restore_expedition_host(7)
		actor.pos=Vector3(0,0,1.5);game.act(1,false)
		var growth=preload("res://garden_growth_service.gd")
		if not check(game.heart_awakened(),"ordinary new Heart awakened"):return
		var pending:Array=growth.projection(game,1).pending
		if not check(not pending.is_empty() and growth.acknowledge(game,1,str(pending[0].sequence)),"awakening acknowledged"):return
		actor.pos=game.Stage.HEART;game.handle_loadout_action(1,actor,"learn_0_64");actor.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
		if not check(game.participation.contains(1),"ordinary expedition entered"):return
		Clock.begin_stepped(Clock.now())
		if not check(Case.start(game),"normal generated Orchard"):return
		actor=game.players[1];actor.pos=Case.at_range(game,game.tactics.position,6.0)
		if not check(Case.lock(game,"orchard_spin"),"ordinary walk reaches a spin commitment"):return
		var plan:Dictionary=game.tactics.memory.lair_plan
		Case.advance(game,int(plan.began)+1000)
		game.tactics.memory.orchard_spin_suspend_expected={"plan":plan.duplicate(true),"due":game.tactics.strike_at,"position":game.tactics.position,"hp":Case.hp(actor)}
		var saved_now:int=Clock.now();Clock.end_stepped();Clock.resume_at(saved_now)
		game.save_and_quit(false)
		if not check(current_scene!=game,"ordinary Save & Quit during spin coil"):return
	elif phase=="spin":
		var expected:Dictionary=game.tactics.memory.get("orchard_spin_suspend_expected",{})
		if not check(not expected.is_empty() and game.tactics.winding_up and game.tactics.attack_mode=="orchard_spin" and game.tactics.memory.lair_plan==expected.plan and game.tactics.strike_at==expected.due and game.tactics.position==expected.position and Case.hp(actor)==expected.hp and Fight.valid_saved(game),"real restart retains exact spin position, circle, and contact due"):return
		game._process(.016)
		var hint:Array=game.attack_hints_snapshot().filter(func(h):return h.get("pose","")=="orchard_spin")
		if not check(hint.size()==1 and float(hint[0].elapsed)>0.8 and float(hint[0].elapsed)<1.3,"resumed cue reconstructs the in-progress coil, not a new animation"):return
		Clock.begin_stepped(Clock.now())
		actor.pos=Case.at_range(game,game.tactics.position,3.6)
		Case.advance(game,game.tactics.strike_at)
		if not check(Case.hp(actor)<int(expected.hp) and game.tactics.position==expected.position and not Case.on_recovery(game),"restored contact resolves at the committed circle before recovery"):return
		Case.advance(game,Clock.now()+Rules.SPIN_BRAKE_MS+30)
		if not check(Case.on_recovery(game),"restored spin reaches brake opening"):return
		Case.reset_hp(actor)
		if not check(Case.hit_to(game,1,floori(float(game.encounter_health())*.29)),"accepted final phase threshold damage"):return
		actor.pos=Vector3(0,0,-24.3);Case.reset_hp(actor)
		if not check(Case.lock(game,"orchard_cage_rise",12000),"middle sequence and anchor precede cage"):return
		# The actual preceding wave can already have damaged the actor. Check
		# the wall's own interval, not the preceding fight's entire HP history.
		actor=game.players[1];var hp_before:=Case.hp(actor)
		var plan:Dictionary=game.tactics.memory.lair_plan
		Case.advance(game,int(plan.began)+roundi(float(plan.windup)*.67))
		if not check(game.tactics.boss_phase==1 and game.battlefield.orchard_cage_radius>Rules.CAGE_RADIUS and Vector3(actor.pos).length()<20.0 and Case.hp(actor)==hp_before,"stationary edge player pushed inward while wall is still closing; no additional damage"):return
		actor.carried_items["seed_thorn_bloom"]=2
		game.tactics.memory.orchard_closing_expected={"position":actor.pos,"radius":game.battlefield.orchard_cage_radius,"due":game.tactics.strike_at,"hp":Case.hp(actor)}
		var saved_now:int=Clock.now();Clock.end_stepped();Clock.resume_at(saved_now)
		game.save_and_quit(false)
		if not check(current_scene!=game,"ordinary Save & Quit during actual moving wall"):return
	elif phase=="closing":
		var expected:Dictionary=game.tactics.memory.get("orchard_closing_expected",{})
		if not check(not expected.is_empty() and game.tactics.winding_up and game.tactics.boss_phase==1 and game.tactics.attack_mode=="orchard_cage_rise" and game.tactics.strike_at==expected.due and absf(game.battlefield.orchard_cage_radius-float(expected.radius))<.25 and Vector3(actor.pos).distance_to(expected.position)<.25 and game.battlefield.clamp_orchard_cage(actor.pos).distance_to(actor.pos)<.002 and actor.carried_items.get("seed_thorn_bloom",0)==2 and Case.hp(actor)==int(expected.hp),"real restart restores active moving wall, bounded actor, loot and remaining timeline"):return
		game._process(.016)
		if not check(game.stage.terrain.has_node("TornOrchard/EmergingRoots"),"resumed moving mesh is reconstructed from saved gameplay timing"):return
		Clock.begin_stepped(Clock.now())
		Case.advance(game,game.tactics.strike_at)
		if not check(game.tactics.boss_phase==Rules.CAGED_PHASE and Case.wall_slots(game).size()==3 and Fight.valid_saved(game),"real final terrain and three living tendrils"):return
		var slot:int=Case.wall_slots(game)[0];var token:int=game.encounter.token(slot)
		var at:Vector3=game.encounter.position(slot)
		actor.pos=at.move_toward(Vector3.ZERO,2.4)
		Outgoing.hit_world(game,1,slot,actor.pos,{"affinity_hp":game.encounter.hp(slot),"damage":0.0,"knockback":2.0},Clock.now(),token)
		if not check(not game.encounter.alive(slot,token) and Case.wall_slots(game).size()==2,"confirmed tendril defeat no replacement"):return
		actor.pos=Vector3(0,0,-7.4);Case.reset_hp(actor)
		if not check(Case.lock(game,"orchard_slam",4000),"anchored sequence commits"):return
		actor.pos=Vector3.ZERO;actor[Cond.STATE]=actor[Cond.STATE].clear_all();actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(1)
		var due:int=game.tactics.strike_at
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		Case.advance(game,due)
		actor=game.players[1]
		var wave:=Case.wave(game,"small")
		if not check(game.participation.active() and Case.hp(actor)==1 and not wave.is_empty() and wave.wave.pending.size()==1 and wave.wave.contacts.is_empty() and Hazards.valid(wave) and game.tactics.boss_phase==Rules.CAGED_PHASE,"verified lethal wave rollback keeps exact unspent receipt plus cage"):return
		game.remove_meta(&"guarded_gameplay_test_fault")
		Case.reset_hp(actor);Case.step(game)
		wave=Case.wave(game,"small")
		if not check(Case.hp(actor)<100 and wave.wave.contacts.size()==1 and wave.wave.pending.is_empty(),"original pending contact retries and is consumed exactly once"):return
		actor.pos=Vector3(0,0,-3.8);actor.carried_items["seed_thorn_bloom"]=2
		Case.advance(game,int(wave.activate)+230)
		game.tactics.memory.orchard_suspend_expected={"hazards":game.enemy_hazards.duplicate(true),"slot":slot,"token":token,"at":at,"hp":Case.hp(actor),"position":actor.pos,"boss_hp":game.enemy_health(),"front_id":wave.id,"first_until":wave.until}
		var now:int=Clock.now();Clock.end_stepped();Clock.resume_at(now)
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		if not check(not game.Continuation.suspend(game) and game.progress.suspended_expedition.is_empty() and verify(game,true),"failed Save & Quit preserves exact live phase and receipts"):return
		game.remove_meta(&"guarded_gameplay_test_fault")
		game.save_and_quit(false)
		if not check(current_scene!=game,"ordinary Save & Quit returned to title: "+game.status):return
	elif phase=="read":
		if not verify(game,true):return
		var expected:Dictionary=game.tactics.memory.orchard_suspend_expected
		Clock.begin_stepped(Clock.now());actor.pos=Vector3(0,0,-8.5);actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
		var hp:=Case.hp(actor)
		Case.advance(game,int(expected.first_until)+30)
		if not check(Case.hp(actor)==hp and not game.enemy_hazards.any(func(h):return h.id==expected.front_id),"resumed original wave cannot hit the same recipient again"):return
		game.tactics.memory.orchard_suspend_expected.hazards=game.enemy_hazards.duplicate(true)
		game.tactics.memory.orchard_suspend_expected.position=actor.pos
		var now:int=Clock.now();Clock.end_stepped();Clock.resume_at(now)
		game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		if not check(game.expedition_saved_for_exit and not game.progress.suspended_expedition.is_empty(),"actual window close preserves new phase checkpoint"):return
	else:
		if not verify(game,false):return
		var expected:Dictionary=game.tactics.memory.orchard_suspend_expected
		if not check(not game.enemy_hazards.any(func(h):return h.id==expected.front_id) and Case.wall_slots(game).size()==2,"first wave and destroyed tendril remain retired after second process restart"):return
		game.expedition_transitions.abandon(1)
		if not check(not game.participation.active(),"ordinary abandonment still ends restored encounter once"):return
		game.return_to_main_menu()
		if not check(current_scene!=game and not current_scene.continue_button.disabled and current_scene.continue_button.text=="Continue Garden","ended run cannot be resumed again"):return
	print("verified Orchard ",phase);quit(0)

func verify(game:Node,with_front:bool)->bool:
	var expected:Dictionary=game.tactics.memory.get("orchard_suspend_expected",{})
	if expected.is_empty():return check(false,"saved exact Orchard state present")
	var actor:Dictionary=game.players[1]
	if not check(game.participation.active() and Fight.valid_saved(game) and Hazards.valid_saved(game) and game.tactics.boss_phase==Rules.CAGED_PHASE and game.battlefield.boss_phase==Rules.CAGED_PHASE and game.battlefield.connected() and game.tactics.position==Vector3.ZERO and game.enemy_health()==expected.boss_hp and game.enemy_hazards==expected.hazards and game.encounter.token(expected.slot)==expected.token and game.encounter.hp(expected.slot)==0 and game.encounter.position(expected.slot)==expected.at and Case.wall_slots(game).size()==2 and Case.hp(actor)==expected.hp and actor.carried_items.get("seed_thorn_bloom",0)==2 and actor.pos==expected.position and (game.enemy_hazards.any(func(h):return h.id==expected.front_id)==with_front),"exact arena, boss, defeated actor, wave receipts, carried items, HP and positions preserved"):return false
	game._process(.016)
	var wall:Node3D=game.stage.terrain.get_node_or_null("OrchardRootCage")
	return check(wall!=null and wall.get_meta("rim")==game.battlefield.generated.layout.boundary.playable.outline and game.stage.terrain.has_node("TornOrchard/OldPerimeter") and not game.stage.terrain.has_node("TornOrchard/EmergingRoots"),"restored actual cage and old closed-off environment with no stale warning mesh")
