extends SceneTree
const Case=preload("res://tests/support/drowned_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://drowned_moves.gd")
const Fight=preload("res://drowned_fight.gd")
const Hazards=preload("res://drowned_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const Gate=preload("res://persistence_writer_integration.gd")
const G="user://saves/slot_1/garden.cfg"
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:printerr("FAIL: Drowned suspend ",label);quit(1)
	else:print("PASS ",label)
	return ok

func run()->void:
	if not check(Common.isolated("drowned_suspend") and DirAccess.dir_exists_absolute("user://release-fixtures"),"verified disposable guarded root"):return
	var phase:String=OS.get_cmdline_user_args()[0]
	set_meta(Gate.VALIDATION_ROUTE,true)
	var title:Node=load("res://main_menu.tscn").instantiate();root.add_child(title);current_scene=title
	if phase=="write_surge":
		title.new_button.pressed.emit();title.creator.name_field.text="Basin Keeper";title.creator.confirmed.emit()
		if current_scene==title:title.new_button.pressed.emit()
	else:
		if not check(title.continue_button.text=="Continue Expedition" and not title.continue_button.disabled,"durable Continue Expedition"):return
		title.continue_button.pressed.emit()
	var game:Node=current_scene
	if not check(game!=title and game.persistence_session.owns_leases(),"guarded Garden opened: "+title.notice.text):return
	game.set_physics_process(false)
	var actor:Dictionary=game.players[1]
	if phase=="write_surge":
		actor[game.Session.STATE]=game.network_session.restore_expedition_host(7)
		actor.pos=Vector3(0,0,1.5);game.act(1,false)
		var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).pending
		if not check(game.heart_awakened() and not pending.is_empty() and growth.acknowledge(game,1,str(pending[0].sequence)),"ordinary Heart awakening"):return
		actor.pos=game.Stage.HEART;game.handle_loadout_action(1,actor,"learn_0_64");actor.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
		if not check(game.participation.contains(1),"ordinary gate entered"):return
		Clock.begin_stepped(Clock.now())
		if not check(Case.start(game),"normally generated basin admission"):return
		actor=game.players[1];actor.pos=Vector3(10,0,0)
		if not check(Case.cast(game,Fight.HATCH),"actual minion emergence"):return
		Common.advance(game,game.tactics.strike_at)
		if not check(Fight.minion_count(game)==2,"two real roster lives"):return
		# Leave the active minions on the other bank; the fault is exactly the
		# first swept wave contact, not a scout or unrelated damage event.
		for slot in game.encounter.scout_count():game.encounter.scout(slot).ready=Clock.now()+60000
		actor.pos=Vector3(-4.085,0,Rules.CROSSING_Z[0]);Common.reset_hp(actor)
		if not check(Case.cast(game,Hazards.SURGE),"ordinary surge commitment"):return
		var surge:=Case.entry(game,Hazards.SURGE);actor.pos=Vector3(-4.085,0,Rules.CROSSING_Z[0])
		actor[Conditions.STATE]=actor[Conditions.STATE].clear_all();actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(1)
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		Common.advance(game,surge.activate);actor=game.players[1];surge=Case.entry(game,Hazards.SURGE)
		if not check(game.participation.active() and Common.hp(actor)==1 and not surge.is_empty() and surge.wave.pending.size()==1 and surge.wave.contacts.is_empty() and surge.shoved.is_empty() and game.battlefield.boss_phase==Rules.OPENING and not game.battlefield.occupied(Vector3(0,0,Rules.CROSSING_Z[0]),.34),"lethal surge rollback retains unspent life receipt and old deck"):return
		game.remove_meta(&"guarded_gameplay_test_fault");Common.reset_hp(actor);Common.step(game);surge=Case.entry(game,Hazards.SURGE)
		if not check(Common.hp(actor)<100 and surge.wave.contacts.size()==1 and surge.shoved.size()==1 and surge.wave.pending.is_empty() and game.battlefield.boss_phase==Rules.OPENING,"verified retry settles and shoves the contact once while deck remains open"):return
		actor.carried_items["seed_thorn_bloom"]=2
		store_expected(game)
		if not suspend(game,true):return
	elif phase=="resume_surge":
		if not verify(game):return
		Clock.begin_stepped(Clock.now());var surge:=Case.entry(game,Hazards.SURGE);var hp:=Common.hp(actor)
		Common.advance(game,int(surge.until)+30)
		if not check(game.battlefield.boss_phase==Rules.FLOODED and game.battlefield.generated.layout.crossings.size()==1 and surge.wave.contacts.size()==1 and surge.shoved.size()==1 and Common.hp(actor)==hp and not game.battlefield.occupied(actor.pos,.40),"restored active surge finishes the real flood without replaying its spent hit or shove"):return
		Case.clear_minions(game);Case.recover(game);actor.pos=Vector3(-10,0,-2);Common.reset_hp(actor)
		if not check(Case.cast(game,Hazards.SEEP),"bank seep commitment"):return
		var pool:=Case.entry(game,Hazards.SEEP)
		Common.advance(game,pool.activate+210)
		if not check(pool.wave.contacts.size()==1 and Common.hp(actor)<100,"seep already spent the host receipt"):return
		store_expected(game)
		if not suspend(game,false):return
	elif phase=="resume_seep":
		if not verify(game):return
		Clock.begin_stepped(Clock.now())
		var pool:=Case.entry(game,Hazards.SEEP)
		var hp:=Common.hp(actor)
		if not check(pool.started and pool.marks.size()==2 and pool.wave.contacts.size()==1,"restored live patches and receipt"):return
		actor.pos=pool.marks[1];Common.advance(game,pool.until+30)
		if not check(Common.hp(actor)==hp and Case.entry(game,Hazards.SEEP).is_empty(),"no repeated hit through resume or second patch"):return
		Case.recover(game);actor.pos=Vector3(0,0,Rules.CROSSING_Z[1]);Common.reset_hp(actor)
		if not check(Common.hit_to(game,1,floori(game.encounter_health()*.29)) and Case.lock(game,Fight.COLLAPSE,Rules.FLOODED),"actual health threshold commits future collapse"):return
		store_expected(game)
		if not suspend(game,false):return
	elif phase=="resume_collapse":
		if not verify(game):return
		Clock.begin_stepped(Clock.now());var retreat:=Fight.escape(game,{},actor.pos,Rules.COLLAPSE_WINDUP,true)
		if not check(retreat.is_finite() and Common.walk(game,1,retreat,game.tactics.strike_at-50),"resumed warning offers real escape"):return
		Common.advance(game,game.tactics.strike_at)
		if not check(game.tactics.boss_phase==Rules.WHIRLPOOL and game.battlefield.connected() and game.battlefield.occupied(Vector3(0,0,Rules.CROSSING_Z[1]),.34),"resumed collapse opens the actual lake"):return
		Common.advance(game,game.tactics.strike_at)
		if not check(Fight.valid_saved(game) and game.tactics.boss_phase==Rules.FINAL and actor.carried_items.get("seed_thorn_bloom",0)==2,"final emergence retains carried resources and one boss life"):return
		actor.pos=Vector3.LEFT*10.;Common.reset_hp(actor)
		if not check(Case.cast(game,Hazards.EBB),"guarded undertow cast"):return
		var ebb:=Case.entry(game,Hazards.EBB)
		Common.advance(game,int(ebb.activate)+450)
		store_expected(game)
		if not suspend(game,false):return
	else:
		if not verify(game):return
		Clock.begin_stepped(Clock.now())
		var ebb:=Case.entry(game,Hazards.EBB)
		if not check(ebb.started and ebb.wave.contacts.is_empty() and ebb.wave.front>0.,"resumed partway through inward travel"):return
		Common.advance(game,int(ebb.until)+25)
		if not check(Common.hp(actor)<100 and ebb.wave.contacts.size()==1,"resumed undertow finishes once"):return
		Clock.end_stepped();game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for i in 8:await process_frame
	print("verified Drowned ",phase);quit(0)

func store_expected(game:Node)->void:
	var actor:Dictionary=game.players[1]
	game.tactics.memory.drowned_suspend_expected={"phase":game.tactics.boss_phase,"hazards":game.enemy_hazards.duplicate(true),"plan":game.tactics.memory.get("phase_plan",{}).duplicate(true),"scouts":game.encounter.scout_views(),"position":actor.pos,"hp":Common.hp(actor),"enemy_hp":game.enemy_health()}

func verify(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.drowned_suspend_expected;var actor:Dictionary=game.players[1]
	game._process(.05)
	if not check(game.ui._player_hud.boss_panel.visible and game.ui._player_hud.boss_panel.last_reveal=="restored" and game.ui._player_hud.boss_panel.view.hp==game.enemy_health() and game.ui._player_hud.boss_panel.view.maximum==game.encounter_health(),"discovered boss HUD restored directly from durable encounter"):return false
	return check(game.participation.active() and Fight.valid_saved(game) and Hazards.valid_saved(game) and game.battlefield.boss_phase==expected.phase and game.enemy_hazards==expected.hazards and game.tactics.memory.get("phase_plan",{})==expected.plan and game.encounter.scout_views()==expected.scouts and actor.pos==expected.position and Common.hp(actor)==expected.hp and game.enemy_health()==expected.enemy_hp and actor.carried_items.get("seed_thorn_bloom",0)==2,"exact saved phase, active or pending geometry, roster, life, health and carried resources")

func suspend(game:Node,fault:bool)->bool:
	var now:=Clock.now();Clock.end_stepped();Clock.resume_at(now)
	if fault:
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		if not check(not game.Continuation.suspend(game) and game.progress.suspended_expedition.is_empty() and verify(game),"failed Save & Quit leaves old live topology and exact receipt"):return false
		game.remove_meta(&"guarded_gameplay_test_fault")
	game.save_and_quit(false)
	return check(current_scene!=game,"actual Save & Quit returns to title")
