extends SceneTree
const Case=preload("res://tests/support/bloom_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://bloom_moves.gd")
const Fight=preload("res://bloom_fight.gd")
const Hazards=preload("res://bloom_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const Gate=preload("res://persistence_writer_integration.gd")
const G="user://saves/slot_1/garden.cfg"

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:printerr("FAIL: Bloom suspend ",label);quit(1)
	else:print("PASS ",label)
	return ok

func run()->void:
	if not check(Common.isolated("bloom_suspend") and DirAccess.dir_exists_absolute("user://release-fixtures"),"isolated guarded storage"):return
	var phase:String=OS.get_cmdline_user_args()[0]
	set_meta(Gate.VALIDATION_ROUTE,true)
	var title:Node=load("res://main_menu.tscn").instantiate();root.add_child(title);current_scene=title
	if phase=="write":
		title.new_button.pressed.emit();title.creator.name_field.text="Bloom Keeper";title.creator.confirmed.emit()
		if current_scene==title:title.new_button.pressed.emit()
	else:
		if not check(title.continue_button.text=="Continue Expedition" and not title.continue_button.disabled,"durable Continue Expedition option"):return
		title.continue_button.pressed.emit()
	var game:Node=current_scene
	if not check(game!=title and game.persistence_session.owns_leases(),"ordinary guarded Garden opened: "+title.notice.text):return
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
		if not check(Case.start(game),"normally generated Bloom floor"):return
		actor=game.players[1];actor.pos=Case.at_ring(3.0)
		if not check(Case.lock_phase(game,"bloom_rings",Rules.OPENING),"opening annular record"):return
		actor[Cond.STATE]=actor[Cond.STATE].clear_all();actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(1)
		var ring:=Case.ring(game,0)
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		Common.advance(game,ring.activate);actor=game.players[1];ring=Case.ring(game,0)
		if not check(game.participation.active() and Common.hp(actor)==1 and not ring.is_empty() and ring.wave.pending.size()==1 and ring.wave.contacts.is_empty() and Hazards.valid(ring),"verified lethal ring rollback retains original unspent receipt"):return
		game.remove_meta(&"guarded_gameplay_test_fault");Common.reset_hp(actor);Common.step(game);ring=Case.ring(game,0)
		if not check(Common.hp(actor)<100 and ring.wave.contacts.size()==1 and ring.wave.pending.is_empty(),"retry consumes same pending ring contact exactly once"):return
		actor.pos=Case.at_ring(3.0);Common.reset_hp(actor)
		if not check(Common.hit_to(game,1,floori(float(game.encounter_health())*.64)) and Case.lock_phase(game,"bloom_cones",Rules.MIDDLE),"opposed middle cone stage"):return
		var lanes:=Case.lanes(game);var slot:int=lanes[0].source_commitment.slot;var token:int=game.encounter.token(slot)
		if not check(Case.cut(game,1,slot) and Case.lanes(game).size()==1,"cut guardian removes its pending lane before suspension"):return
		# Reproduce a pre-cadence save. Its outstanding link must keep 1.8 s,
		# then the resumed encounter must schedule its next cast at the new rate.
		var plan:Dictionary=game.tactics.memory.phase_plan
		plan.erase("cadence");plan.windup=1800
		game.tactics.strike_at=plan.began+plan.windup
		var old:Dictionary=Case.lanes(game)[0]
		old.erase("cadence");old.activate=old.launch+1800;old.next=old.activate;old.until=old.activate+Rules.IMPACT_VISUAL_MS
		actor.pos=Case.midpoint(old);Common.reset_hp(actor);actor.carried_items["seed_thorn_bloom"]=2
		set_expectation(game,{"slot":slot,"token":token,"deadline":game.encounter.scout(slot).bloom_guardian.regrow_at,"lane":Case.lanes(game)[0].id})
		var now:=Clock.now();Clock.end_stepped();Clock.resume_at(now)
		game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		if not check(not game.Continuation.suspend(game) and game.progress.suspended_expedition.is_empty() and verify(game),"failed Save & Quit preserves exact cut, pending lane and receipts"):return
		game.remove_meta(&"guarded_gameplay_test_fault");game.save_and_quit(false)
		if not check(current_scene!=game,"actual Save & Quit returned to title: "+game.status):return
	elif phase=="read":
		if not verify(game):return
		var expected:Dictionary=game.tactics.memory.bloom_suspend_expected
		Clock.begin_stepped(Clock.now())
		var lane:Dictionary=Case.lanes(game)[0];var hp:=Common.hp(actor)
		if not check(lane.id==expected.lane and lane.wave.contacts.is_empty() and game.encounter.hp(expected.slot)==0 and game.encounter.scout(expected.slot).bloom_guardian.regrow_at==expected.deadline,"resumed same live lane and individually timed dead anchor"):return
		Common.advance(game,lane.launch+1100)
		if not check(Common.hp(actor)==hp and not lane.started and lane.activate-lane.launch==1800,"loaded legacy link cannot strike at the new deadline"):return
		Common.advance(game,lane.activate)
		if not check(Common.hp(actor)<hp and lane.wave.contacts.size()==1,"resumed lane resolves once at original deadline"):return
		hp=Common.hp(actor);Common.advance(game,int(lane.until)+30)
		if not check(Common.hp(actor)==hp,"no repeated hit from spent lane after resume"):return
		actor.pos=Case.at_ring(4);Common.reset_hp(actor)
		if not check(Common.hit_to(game,1,floori(float(game.encounter_health())*.29)) and Case.lock_phase(game,"bloom_restore",Rules.MIDDLE),"final restoration after resumed middle fight"):return
		Common.advance(game,game.tactics.strike_at)
		if not check(game.tactics.boss_phase==Rules.FINAL and game.encounter.living_scout_count()==6 and game.encounter.token(expected.slot)!=expected.token,"pulse creates fresh enhanced life at cut anchor"):return
		if not check(Case.lock_phase(game,"bloom_cones",Rules.FINAL),"final mixed enhancement cast"):return
		var repeat:Dictionary=Case.lanes(game,true)[0]
		if not check(repeat.activate-repeat.launch==800 and repeat.activate-game.tactics.memory.phase_plan.began==2100,"fresh volley after legacy resume uses the faster cadence"):return
		actor.pos=Case.midpoint(repeat);Common.advance(game,int(repeat.launch)+50);Common.reset_hp(actor)
		set_expectation(game,{"repeat":repeat.id,"slot":expected.slot,"token":game.encounter.token(expected.slot)})
		var now:=Clock.now();Clock.end_stepped();Clock.resume_at(now)
		game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		if not check(game.expedition_saved_for_exit and not game.progress.suspended_expedition.is_empty(),"actual close saves final phase and pending echo"):return
	else:
		if not verify(game):return
		var expected:Dictionary=game.tactics.memory.bloom_suspend_expected
		var repeat:Dictionary=Case.lanes(game,true).filter(func(entry):return entry.id==expected.repeat)[0]
		Clock.begin_stepped(Clock.now());actor[Cond.STATE]=actor[Cond.STATE].clear_all()
		var hp:=Common.hp(actor);Common.advance(game,repeat.activate)
		if not check(Common.hp(actor)<hp and repeat.wave.contacts.size()==1,"restored exact pending enhanced echo strikes once"):return
		hp=Common.hp(actor);Common.advance(game,int(repeat.until)+30)
		if not check(Common.hp(actor)==hp and game.encounter.token(expected.slot)==expected.token,"resumed echo cannot replay and restored guardian life persists"):return
		Clock.end_stepped();game.expedition_transitions.abandon(1)
		if not check(not game.participation.active(),"normal abandonment settles once"):return
		game.return_to_main_menu()
		if not check(current_scene!=game and not current_scene.continue_button.disabled and current_scene.continue_button.text=="Continue Garden","ended run no longer resumes"):return
	print("verified Bloom ",phase);quit(0)

func set_expectation(game:Node,extra:Dictionary)->void:
	var actor:Dictionary=game.players[1]
	extra.merge({"phase":game.tactics.boss_phase,"boss_hp":game.enemy_health(),"hazards":game.enemy_hazards.duplicate(true),"position":actor.pos,"hp":Common.hp(actor),"guardians":game.encounter.scout_views()})
	game.tactics.memory.bloom_suspend_expected=extra

func verify(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.get("bloom_suspend_expected",{})
	if expected.is_empty():return check(false,"saved exact Bloom expectation present")
	var actor:Dictionary=game.players[1]
	return check(game.participation.active() and Fight.valid_saved(game) and Hazards.valid_saved(game) and game.tactics.boss_phase==expected.phase and game.battlefield.boss_phase==expected.phase and game.battlefield.connected() and game.tactics.position==Vector3.ZERO and game.enemy_health()==expected.boss_hp and game.enemy_hazards==expected.hazards and game.encounter.scout_views()==expected.guardians and Common.hp(actor)==expected.hp and actor.carried_items.get("seed_thorn_bloom",0)==2 and actor.pos==expected.position,"exact guarded Bloom arena, phase, guardian state, committed lane receipts and carried resources preserved")
