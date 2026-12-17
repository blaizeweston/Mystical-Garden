extends SceneTree
const Case=preload("res://tests/support/matriarch_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://matriarch_moves.gd")
const Fight=preload("res://matriarch_fight.gd")
const Hazards=preload("res://matriarch_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const Gate=preload("res://persistence_writer_integration.gd")
const G="user://saves/slot_1/garden.cfg"
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:printerr("FAIL: Matriarch suspend ",label);quit(1)
	else:print("PASS ",label)
	return ok
func run()->void:
	if not check(Common.isolated("matriarch_suspend") and DirAccess.dir_exists_absolute("user://release-fixtures"),"verified disposable guarded root"):return
	var phase:String=OS.get_cmdline_user_args()[0]
	set_meta(Gate.VALIDATION_ROUTE,true)
	var title:Node=load("res://main_menu.tscn").instantiate();root.add_child(title);current_scene=title
	if phase=="write":
		title.new_button.pressed.emit();title.creator.name_field.text="Nursery Keeper";title.creator.confirmed.emit()
		if current_scene==title:title.new_button.pressed.emit()
	else:
		if not check(title.continue_button.text=="Continue Expedition" and not title.continue_button.disabled,"durable Continue Expedition option"):return
		title.continue_button.pressed.emit()
	var game:Node=current_scene
	if not check(game!=title and game.persistence_session.owns_leases(),"guarded Garden opened: "+title.notice.text):return
	game.set_physics_process(false)
	var actor:Dictionary=game.players[1]
	if phase=="write":
		actor[game.Session.STATE]=game.network_session.restore_expedition_host(7)
		actor.pos=Vector3(0,0,1.5);game.act(1,false)
		var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).pending
		if not check(game.heart_awakened() and not pending.is_empty() and growth.acknowledge(game,1,str(pending[0].sequence)),"ordinary Heart awakening"):return
		actor.pos=game.Stage.HEART;game.handle_loadout_action(1,actor,"learn_0_64");actor.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
		if not check(game.participation.contains(1),"ordinary expedition entered"):return
		Clock.begin_stepped(Clock.now())
		if not check(Case.start(game),"normally generated nursery admission"):return
		actor=game.players[1];actor.pos=Vector3.ZERO
		if not check(Case.request_cast(game,"matriarch_hatch",1),"actual brood warning"):return
		Common.advance(game,game.tactics.strike_at)
		if not check(Fight.count_brood(game)==2,"two summoned saplings"):return
		actor.pos=Rules.rib_center(2);Common.reset_hp(actor)
		if not check(Case.request_cast(game,"matriarch_ribs",1),"actual strip commitment"):return
		var rib:=Case.entry(game,Hazards.RIB)
		actor.pos=game.Battlefield.world(Rules.bases(rib.slot,rib.pattern)[0].get_center())
		actor[Cond.STATE]=actor[Cond.STATE].clear_all();actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(1)
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		Common.advance(game,rib.activate);actor=game.players[1];rib=Case.entry(game,Hazards.RIB,false)
		if not check(game.participation.active() and Common.hp(actor)==1 and not rib.is_empty() and rib.wave.pending.size()==1 and rib.wave.contacts.is_empty() and not rib.raised and game.battlefield.matriarch_mask==0,"verified lethal snap rollback retains unspent receipt and old terrain"):return
		game.remove_meta(&"guarded_gameplay_test_fault");Common.reset_hp(actor);Common.step(game);rib=Case.entry(game,Hazards.RIB,false)
		if not check(Common.hp(actor)<100 and rib.wave.contacts.size()==1 and rib.wave.pending.is_empty() and rib.raised and game.battlefield.matriarch_mask==Rules.raised_mask(rib.slot,rib.pattern),"retry consumes snap once and raises only its actual rows"):return
		actor.pos=Rules.rib_center((int(rib.slot)+2)%Rules.RIB_COUNT);Common.reset_hp(actor)
		if not check(Case.request_cast(game,"matriarch_ribs",1) and game.battlefield.matriarch_mask!=0,"second strip pending while former row raised"):return
		var second:=Case.entry(game,Hazards.RIB);actor.pos=game.Battlefield.world(Rules.bases(second.slot,second.pattern)[0].get_center())
		actor.carried_items["seed_thorn_bloom"]=2
		game.tactics.memory.nursery_suspend_expected={"mask":game.battlefield.matriarch_mask,"hazards":game.enemy_hazards.duplicate(true),"brood":game.encounter.scout_views(),"position":actor.pos,"hp":Common.hp(actor),"boss_hp":game.enemy_health(),"second":second.id}
		var now:=Clock.now();Clock.end_stepped();Clock.resume_at(now)
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		if not check(not game.Continuation.suspend(game) and game.progress.suspended_expedition.is_empty() and verify(game),"failed Save & Quit preserves exact geometry, brood and receipt"):return
		game.remove_meta(&"guarded_gameplay_test_fault");game.save_and_quit(false)
		if not check(current_scene!=game,"actual Save & Quit returned to title"):return
	else:
		if not verify(game):return
		game._process(.05)
		if not check(Case.nursery_view(game.stage,game.tactics.boss_phase,game.battlefield.matriarch_mask),"resumed nursery projects the exact restored raised strip and current bed phase"):return
		Clock.begin_stepped(Clock.now())
		var expected:Dictionary=game.tactics.memory.nursery_suspend_expected
		var second:Dictionary=game.enemy_hazards.filter(func(entry):return entry.id==expected.second)[0]
		var hp:=Common.hp(actor);Common.advance(game,second.activate)
		if not check(Common.hp(actor)<hp and second.wave.contacts.size()==1 and second.raised and Rules.count_bits(game.battlefield.matriarch_mask)==2 and not game.battlefield.occupied(actor.pos,.40),"resumed pending snap resolves once, both rows now collide"):return
		game._process(.05)
		if not check(Case.nursery_view(game.stage,game.tactics.boss_phase,game.battlefield.matriarch_mask),"resumed pending snap now projects both exact strips"):return
		var before:=Common.hp(actor);Common.advance(game,int(second.activate)+100)
		if not check(Common.hp(actor)==before and second.wave.contacts.size()==1,"no replay of spent resumed hit"):return
		Clock.end_stepped();game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for i in 8:await process_frame
	print("verified Matriarch ",phase)
	quit(0)
func verify(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.nursery_suspend_expected
	var actor:Dictionary=game.players[1]
	return check(game.participation.active() and Fight.valid_saved(game) and Hazards.valid_saved(game) and game.battlefield.matriarch_mask==expected.mask and game.battlefield.barriers==Rules.ribs(expected.mask) and game.enemy_hazards==expected.hazards and game.encounter.scout_views()==expected.brood and actor.pos==expected.position and Common.hp(actor)==expected.hp and game.enemy_health()==expected.boss_hp and actor.carried_items.get("seed_thorn_bloom",0)==2,"exact active and pending rib state, brood, HP and carried resources")
