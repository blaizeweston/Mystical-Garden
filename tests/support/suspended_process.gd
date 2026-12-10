extends SceneTree
const Gate = preload("res://persistence_writer_integration.gd")
const Actions = preload("res://combat_action_events.gd")
const Tx = preload("res://game_transaction.gd")
const G = "user://saves/slot_1/garden.cfg"
var phase: String
var botanical := false
var carrier := false
var nightbloom := false
var brambleknot := false
var pollenveil := false
var mouldmass := false
var wickerthorn := false
var mantlefern := false
var rootwrought := false
var coilpod := false
var seamroot := false
var huskwhorl := false
var cinderbole := false
var thornweft := false
var chorusreed := false
var lanternmaw := false
var wiltshade := false
var sporemidden:=false
var gravegraft:=false

func check(ok: bool, detail: String) -> bool:
	if not ok:
		printerr("FAIL: ",detail)
		quit(1)
	return ok

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fixture := OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")
	if not check(fixture in ["expedition_suspend","enemy_framework_suspend","hookthief_suspend","nightbloom_suspend","brambleknot_suspend","pollenveil_suspend","mouldmass_suspend","wickerthorn_suspend","mantlefern_suspend","rootwrought_suspend","coilpod_suspend","seamroot_suspend","huskwhorl_suspend","cinderbole_suspend","thornweft_suspend","chorusreed_suspend","lanternmaw_suspend","wiltshade_suspend","sporemidden_suspend","gravegraft_suspend"] and DirAccess.dir_exists_absolute("user://release-fixtures") and OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"),"isolated save root"): return
	botanical=fixture=="enemy_framework_suspend"
	carrier=fixture=="hookthief_suspend"
	nightbloom=fixture=="nightbloom_suspend"
	brambleknot=fixture=="brambleknot_suspend"
	pollenveil=fixture=="pollenveil_suspend"
	mouldmass=fixture=="mouldmass_suspend"
	wickerthorn=fixture=="wickerthorn_suspend"
	mantlefern=fixture=="mantlefern_suspend"
	rootwrought=fixture=="rootwrought_suspend"
	coilpod=fixture=="coilpod_suspend"
	seamroot=fixture=="seamroot_suspend"
	huskwhorl=fixture=="huskwhorl_suspend"
	cinderbole=fixture=="cinderbole_suspend"
	thornweft=fixture=="thornweft_suspend"
	chorusreed=fixture=="chorusreed_suspend"
	lanternmaw=fixture=="lanternmaw_suspend"
	wiltshade=fixture=="wiltshade_suspend"
	sporemidden=fixture=="sporemidden_suspend"
	gravegraft=fixture=="gravegraft_suspend"
	phase = OS.get_cmdline_user_args()[0]
	set_meta(Gate.VALIDATION_ROUTE,true)
	var title: Node = load("res://main_menu.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	if phase=="write":
		title.new_button.pressed.emit()
		title.creator.name_field.text = "Run Keeper"
		title.creator.confirmed.emit()
		if current_scene==title: title.new_button.pressed.emit()
	else:
		if not check(title.continue_button.text=="Continue Expedition" and not title.continue_button.disabled,"title offers saved fight"): return
		title.continue_button.pressed.emit()
	var game := current_scene
	if not check(game!=title and game.persistence_session.owns_leases(),"world opened: "+title.notice.text): return
	game.set_physics_process(false)
	var actor: Dictionary = game.players[1]
	if phase=="write":
		# A local host may have left an earlier co-op session in this process.
		actor[game.Session.STATE] = game.network_session.restore_expedition_host(7)
		# New Gardens start dormant after the Heart redesign. Exercise the
		# ordinary awakening and acknowledgment before addressing its gate.
		# The old setup placed the actor at Vector3.INF and never entered Wilds.
		actor.pos = Vector3(0,0,1.5)
		game.act(1,false)
		var growth := preload("res://garden_growth_service.gd")
		if not check(game.heart_awakened(),"new test Garden awakened"): return
		var pending: Array = growth.projection(game,1).pending
		if not check(not pending.is_empty() and growth.acknowledge(game,1,str(pending[0].sequence)),"awakening acknowledged"): return
		actor.pos = game.Stage.HEART
		game.handle_loadout_action(1,actor,"learn_0_64")
		actor.pos = game.stage.gate_position()
		if not check(actor.pos.is_finite(),"ordinary gate available after awakening"): return
		game.expedition_transitions.enter(1)
		if not check(game.participation.contains(1),"entered the expedition"): return
		if fixture=="expedition_suspend" and not prepare_boss_graft(game,actor):return
		if botanical and not prepare_botanical(game,actor): return
		if carrier and not prepare_hookthief(game,actor):return
		if nightbloom and not prepare_nightbloom(game,actor):return
		if (brambleknot or mouldmass) and not prepare_brambleknot(game,actor):return
		if pollenveil and not prepare_pollenveil(game,actor):return
		if wickerthorn and not prepare_wickerthorn(game,actor):return
		if mantlefern and not prepare_mantlefern(game,actor):return
		if rootwrought and not prepare_rootwrought(game,actor):return
		if coilpod and not prepare_coilpod(game,actor):return
		if seamroot and not prepare_seamroot(game,actor):return
		if huskwhorl and not prepare_huskwhorl(game,actor):return
		if cinderbole and not prepare_cinderbole(game,actor):return
		if thornweft and not prepare_thornweft(game,actor):return
		if chorusreed and not prepare_chorusreed(game,actor):return
		if lanternmaw and not prepare_lanternmaw(game,actor):return
		if wiltshade and not prepare_wiltshade(game,actor):return
		if sporemidden and not prepare_sporemidden(game,actor):return
		if gravegraft and not prepare_gravegraft(game,actor):return
		if brambleknot or mouldmass or rootwrought or thornweft:actor=game.players[1]
		game.encounter.set_hp(-1,2)
		game.tactics.position = game.battlefield.leader
		actor.carried_items["seed_thorn_bloom"] = 2
		actor.pos = game.battlefield.entry
		game.tactics.winding_up = true
		game.tactics.strike_at = game.CombatClock.now()+1750
		game.expedition_statistics.count(game.participation.run_id(),game.local_character.identity,"cards",3)
		var cast := Actions.begin(game,1,"form",{}, {},["weapon_contact"],game.CombatClock.now()+3000)
		if not check(game.weapon_attacks.try_start(game.weapon_attack_world,1,actor.pos,game.CombatClock.now()) and game.weapon_attacks.pending_count()==1,"ordinary weapon attack admitted"): return
		actor.test_pending_action = cast
		game.tactics.memory.test_pending_action = cast
		game.set_meta(&"guarded_gameplay_test_fault",func(step: String,path: String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
		if not check(not game.Continuation.suspend(game) and game.progress.suspended_expedition.is_empty() and game.participation.active(),"failed save keeps fight playable"): return
		if nightbloom and not check_nightbloom_phase(game,1):return
		if (brambleknot or mouldmass) and not check_brambleknot_phase(game):return
		if pollenveil and not check_pollenveil(game,true):return
		if wickerthorn and not check_wickerthorn(game,true):return
		if mantlefern and not check_mantlefern(game,true):return
		if rootwrought and not check_rootwrought(game,true):return
		if coilpod and not check_coilpod(game,true):return
		if seamroot and not check_seamroot(game,true):return
		if huskwhorl and not check_huskwhorl(game,true):return
		if cinderbole and not check_cinderbole(game,0):return
		if thornweft and not check_thornweft(game):return
		if chorusreed and not check_chorusreed(game):return
		if lanternmaw and not check_lanternmaw(game,true):return
		if wiltshade and not check_wiltshade(game):return
		if sporemidden and not check_sporemidden(game):return
		if gravegraft and not check_gravegraft(game):return
		game.remove_meta(&"guarded_gameplay_test_fault")
		game.save_and_quit(false)
		if not check(current_scene!=game,"Save & Quit returned to title: "+game.status): return
	elif phase=="read":
		if fixture=="expedition_suspend" and not verify_boss_graft(game,actor):return
		if not check(game.participation.contains(1) and game.encounter.hp(-1)==2 and game.tactics.position.is_equal_approx(game.battlefield.leader),"same encounter, position and HP restored: "+game.status): return
		if not check(actor.carried_items.get("seed_thorn_bloom")==2 and actor.pos.is_equal_approx(game.battlefield.entry),"carried named seeds and player position intact"): return
		if not check(game.tactics.winding_up and absi(game.tactics.strike_at-game.CombatClock.now()-1750)<700,"enemy windup remaining time"): return
		if not check(actor.test_pending_action is Actions and is_same(game.tactics.memory.test_pending_action,actor.test_pending_action),"one-use action identity shared across restored owners"): return
		if not check(game.weapon_attacks.pending_count()==1,"one pending weapon attack restored"): return
		var shot: Dictionary = game.weapon_attacks.views()[0]
		if not check(game.weapon_attack_world.current(1,shot.epoch,shot.life,shot.binding),"restored weapon attack belongs to the same living attacker"): return
		game.weapon_attacks.advance(game.weapon_attack_world,game.CombatClock.now()+5000)
		if not check(game.weapon_attacks.is_empty(),"pending weapon attack completed"): return
		if not check(game.expedition_statistics.savepoint().rows[game.local_character.identity].cards==3,"statistics preserved"): return
		if not check(game.progress.suspended_expedition.is_empty(),"resumed save consumed"): return
		if botanical and not release_botanical(game): return
		if carrier and not release_hookthief(game,actor):return
		if nightbloom and not release_nightbloom(game,actor):return
		if (brambleknot or mouldmass) and not release_brambleknot(game,actor):return
		if pollenveil and not uproot_pollenveil(game):return
		if wickerthorn and not release_wickerthorn(game,actor):return
		if mantlefern and not release_mantlefern(game,actor):return
		if rootwrought and not release_rootwrought(game,actor):return
		if coilpod and not release_coilpod(game,actor):return
		if seamroot and not release_seamroot(game,actor):return
		if huskwhorl and not release_huskwhorl(game,actor):return
		if cinderbole and not release_cinderbole(game,actor):return
		if thornweft and not release_thornweft(game,actor):return
		if chorusreed and not release_chorusreed(game,actor):return
		if lanternmaw and not release_lanternmaw(game,actor):return
		if wiltshade and not release_wiltshade(game,actor):return
		if sporemidden and not release_sporemidden(game,actor):return
		if gravegraft and not release_gravegraft(game,actor):return
		if fixture=="expedition_suspend":
			if not check(game.participation.advance(game.participation.epoch(),game.ROUTE_ROOMS),"advance to the next altar roll"):return
			game.map_rng.seed = 1 # A base-odds miss on the floor after the saved altar.
			game.start_encounter()
			actor.pos = game.wild_entry(1)
			if not check(not game.graft_altar_open() and game.participation.world().graft_misses==1,"new floor stores its miss before window close"):return
		game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		if not check(game.expedition_saved_for_exit and not game.progress.suspended_expedition.is_empty(),"ordinary window close saved the fight"): return
	else:
		if fixture=="expedition_suspend" and not verify_boss_graft(game,actor):return
		if not check(game.participation.contains(1) and game.weapon_attacks.is_empty() and actor.carried_items.get("seed_thorn_bloom")==2,"window-close save retained carried loot and consumed attack"): return
		if botanical:
			if not check(game.enemy_hazards.size()==3,"committed pools persisted through the second process restart"): return
		if carrier and not recover_hookthief(game):return
		if nightbloom and not settle_reopened_nightbloom(game,actor):return
		if (brambleknot or mouldmass) and not settle_reopened_brambleknot(game,actor):return
		if pollenveil and not check_pollenveil(game,false):return
		if wickerthorn and not settle_wickerthorn(game,actor):return
		if mantlefern and not check_mantlefern(game,false):return
		if rootwrought and not check_rootwrought(game,false):return
		if coilpod and not settle_coilpod(game,actor):return
		if seamroot and not settle_seamroot(game,actor):return
		if huskwhorl and not settle_huskwhorl(game,actor):return
		if cinderbole and not settle_cinderbole(game,actor):return
		if thornweft and not settle_thornweft(game,actor):return
		if chorusreed and not settle_chorusreed(game,actor):return
		if lanternmaw and not settle_lanternmaw(game,actor):return
		if wiltshade and not settle_wiltshade(game,actor):return
		if sporemidden and not settle_sporemidden(game,actor):return
		if gravegraft and not settle_gravegraft(game,actor):return
		game.expedition_transitions.abandon(1)
		if not check(not game.participation.active(),"explicit abandonment still works"): return
		if fixture=="expedition_suspend" and not check(not game.players[1].has(preload("res://expedition_grafts.gd").STATE),"abandonment clears restored graft ownership"):return
		game.return_to_main_menu()
		if not check(current_scene!=game and current_scene.continue_button.text=="Continue Garden","ended run cannot be replayed"): return
	print("verified ",phase)
	quit()


func prepare_boss_graft(game: Node, actor: Dictionary) -> bool:
	preload("res://tests/support/expedition_case.gd").set_altar_floor(game, 7)
	game.reset_encounter()
	actor.pos = game.battlefield.graft
	actor.carried_parts[game.Items.get_item("monster_20").legacy_part] = 2
	game.send_garden_action("graft")
	var panel: Control = preload("res://tests/support/gameplay_ui_case.gd").control(game,"graft_view")
	if not check(panel.choice_buttons.has("orchard_anchor"),"the carried Orchard trophy reveals its graft"):return false
	panel.choice_buttons.orchard_anchor.pressed.emit()
	panel.confirm.pressed.emit()
	game.ui.close_panels()
	return verify_boss_graft(game,actor)


func verify_boss_graft(game: Node, actor: Dictionary) -> bool:
	var grafts = preload("res://expedition_grafts.gd")
	var ledger := grafts.active_ledger(actor)
	var expected_misses := 1 if phase=="reopen" else 0
	var expected_floor := 7 + expected_misses
	if not check(ledger!=null and game.participation.floor()==expected_floor and game.graft_altar_open()==(expected_misses==0)
		and game.participation.world().graft_misses==expected_misses,"the floor decision and pity count survive each restart"):return false
	var expected := {"id":"orchard_anchor","item":"monster_20","floor":7,"serial":1}
	var receipt := ledger.details(7)
	var source: String = grafts.ADAPTATIONS.orchard_anchor.source
	return check(receipt.copies==[expected] and receipt.used
		and actor.carried_parts[game.Items.get_item("monster_20").legacy_part]==1
		and source in game.weapon_stats(actor).affinity_build.improvements.adaptations,
		"the exact boss receipt, remaining stock, consumed altar and resolved combat graft survive")


func prepare_botanical(game: Node, actor: Dictionary) -> bool:
	var framework := preload("res://enemy_framework_encounter.gd")
	var setup := preload("res://tests/support/expedition_case.gd")
	var composition := preload("res://wilds_composition.gd")
	var elite := preload("res://elite_enemy.gd")
	if not check(framework.available(),"native framework available for botanical suspension"): return false
	setup.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	var seed := -1
	var previous:=int(game.get_meta("gate_elite",{}).get("kind",-1))
	for candidate in range(1,300):
		setup.set_world(game,{"map_seed":candidate})
		game.enemy_kind=elite.choose(1,7,candidate,previous)
		if 6 in composition.roster(game,game.Director.scout_count(game)):
			seed=candidate
			break
	if not check(seed>0,"ordinary roster selects a botanical actor"): return false
	game.reset_encounter(seed)
	var selected := -1
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot) or int(game.encounter.scout(slot).kind)!=6 or not framework.marked(game.encounter.scout(slot)): continue
		var from: Vector3=game.encounter.position(slot)
		for i in 16:
			var at := from+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*3.0
			if not game.battlefield.occupied(at,.45) and game.battlefield.clear_line(from,at,.1):
				actor.pos=at
				selected=slot
				break
		if selected>=0: break
	if not check(selected>=0,"real generated terrain admits the botanical actor and nearby player"): return false
	for slot in game.encounter.scout_count():
		if slot!=selected: game.encounter.despawn(slot)
	game.encounter.despawn(-1)
	var scout: Dictionary=game.encounter.scout(selected)
	scout.engaged=true
	for _i in 240:
		game.tick_enemies(1.0/60.0,game.CombatClock.now())
		if int(scout.windup)>0: break
	if not check(scout.get("attack",{}).has("framework_release") and scout.attack.patches.size()==3,"real scripted lock on generated terrain"): return false
	game.tactics.memory.botanical_expected={"slot":selected,"token":game.encounter.token(selected),"due":scout.windup,"patches":scout.attack.patches.duplicate()}
	return true


func release_botanical(game: Node) -> bool:
	var expected: Dictionary=game.tactics.memory.botanical_expected
	var slot:int=expected.slot
	var scout: Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and scout.windup==expected.due and scout.attack.patches==expected.patches,
		"botanical source identity, commitment deadline and exact warning geometry survive process restart"): return false
	game.tactics.winding_up=false
	game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.resume_at(int(expected.due))
	game.tick_enemies(1.0/60.0,game.CombatClock.now())
	if not check(game.enemy_hazards.size()==3 and int(scout.windup)==0,"restored botanical cast releases once on the ordinary host tick"): return false
	for i in 3:
		if not check(game.enemy_hazards[i].point==expected.patches[i] and game.enemy_hazards[i].source_commitment.token==expected.token,
			"restored pool retains the committed geometry and source"): return false
	return true


func stepped(game:Node) -> void:
	game.CombatClock.step()
	game.tick_enemies(1.0/60.0,game.CombatClock.now())


func prepare_hookthief(game:Node,actor:Dictionary) -> bool:
	const Framework=preload("res://enemy_framework_encounter.gd")
	const Escape=preload("res://thief_escape.gd")
	const Setup=preload("res://tests/support/expedition_case.gd")
	const Composition=preload("res://wilds_composition.gd")
	const Elite=preload("res://elite_enemy.gd")
	const Cutoff=preload("res://tests/support/hookthief_cutoff_case.gd")
	if not check(Framework.available(),"native framework present"):return false
	Setup.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	var selected:=-1
	for seed in range(1,300):
		Setup.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(0,7,seed,int(game.get_meta("gate_elite",{}).get("kind",-1)))
		if not Escape.KIND in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			var body:Dictionary=game.encounter.scout(slot)
			if game.encounter.alive(slot) and int(body.kind)==Escape.KIND and Framework.marked(body) and not Escape.plan(game.battlefield,body.pos).is_empty():
				selected=slot
				break
		if selected>=0:break
	if not check(selected>=0,"ordinary generated floor has a real carrying-capable Hookthief"):return false
	for slot in game.encounter.scout_count():
		if slot!=selected:game.encounter.despawn(slot)
	game.encounter.despawn(-1)
	var scout:Dictionary=game.encounter.scout(selected)
	actor.pos=game.battlefield.entry
	var at:Vector3=scout.pos
	game.wild_item_drops.assign([{"id":"suspended-hook-cargo","owner":1,"stack":{"item":game.Items.part_id(game.Parts.monster_part(0)),"quantity":2},"position":[at.x,0,at.z]}])
	game.CombatClock.begin_stepped(game.CombatClock.now())
	for _i in 300:
		stepped(game)
		if int(scout.windup)>0:break
	if not check(scout.get("attack",{}).get("mode","")=="trophy_grab","real host pickup warning on generated floor"):return false
	var due:int=scout.windup
	while game.CombatClock.now()<due:stepped(game)
	if not check(scout.get("stolen",[]).size()==1 and game.wild_item_drops.is_empty(),"real committed cargo before suspension"):return false
	var lane:=Cutoff.lane(game,scout)
	if not check(not lane.is_empty(),"actual escape lane permits a blockade"):return false
	actor.pos=lane.point
	if not check(Escape.cut_off(game,scout) and Cutoff.lock_rake(scout,stepped.bind(game)),"shared brain locks a genuine carrying rake"):return false
	game.tactics.memory.hook_expected={"slot":selected,"token":game.encounter.token(selected),"due":scout.windup,"sector":scout.attack.framework_release.sector.duplicate(true),"cargo":scout.stolen.duplicate(true),"route":scout.escape.duplicate(true)}
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped()
	game.CombatClock.resume_at(now)
	return true


func release_hookthief(game:Node,actor:Dictionary) -> bool:
	const Vitals=preload("res://player_vitals.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	var expected:Dictionary=game.tactics.memory.hook_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and int(scout.windup)==int(expected.due) and scout.attack.framework_release.sector==expected.sector and scout.stolen==expected.cargo and scout.escape==expected.route,"restored carrying rake keeps original token, deadline, cargo, route and area"):return false
	var sector:Dictionary=expected.sector
	var from:=Vector3(sector.from.x,0,sector.from.y)
	var direction:=Vector3(sector.facing.x,0,sector.facing.y)
	actor.pos=from+direction*.5
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	var hp:float=Vitals.current_hp(actor)
	game.tactics.winding_up=false
	game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.resume_at(int(expected.due))
	game.tick_enemies(1.0/60.0,game.CombatClock.now())
	if not check(Vitals.current_hp(actor)<hp and int(scout.windup)==0 and scout.stolen==expected.cargo and scout.escape==expected.route and int(scout.framework_recovery)>game.CombatClock.now(),"resumed carrying rake resolves once without resetting cargo or route"):return false
	return true


func recover_hookthief(game:Node) -> bool:
	var expected:Dictionary=game.tactics.memory.hook_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and int(scout.windup)==0 and scout.stolen==expected.cargo and scout.escape==expected.route,"second process restart preserves consumed rake and intact custody"):return false
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},game.CombatClock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,int(expected.token))
	return check(game.encounter.hp(slot)==0 and game.wild_item_drops.filter(func(drop):return drop.id=="suspended-hook-cargo" and drop.owner==1 and drop.stack.quantity==2).size()==1,"defeating the restored carrier returns exact cargo once even with duplicate death receipt")


const Flower=preload("res://tests/support/nightbloom_world_case.gd")

func prepare_nightbloom(game:Node,actor:Dictionary)->bool:
	var slot:=Flower.generate(game,actor)
	if not check(slot>=0,"normal procedural terrain admits complete Nightbloom"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(Flower.lock(game,slot,Flower.FIRST),"actual first lob before save"):return false
	Flower.advance(game,int(scout.windup))
	var hazard:=Flower.impact(game,slot)
	if not check(not hazard.is_empty() and scout.framework_sequence==1,"first launch accepted, next beat still pending"):return false
	game.tactics.memory.nightbloom_expected={"slot":slot,"token":game.encounter.token(slot),"first":hazard.duplicate(true),"mana":scout.framework_mana.duplicate(true)}
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return true

func check_nightbloom_phase(game:Node,phase_index:int)->bool:
	var expected:Dictionary=game.tactics.memory.nightbloom_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	var hazard:=Flower.impact(game,slot)
	var saved:Dictionary=expected.first if phase_index==1 else expected.second
	return check(game.encounter.token(slot)==expected.token and scout.framework_sequence==phase_index and int(scout.windup)==0
		and scout.framework_mana==expected.mana and hazard==saved and game.enemy_hazards.size()==1,
		"original token, consumed beat, exact mana and only the committed flight survive rollback/restart")

func release_nightbloom(game:Node,actor:Dictionary)->bool:
	if not check_nightbloom_phase(game,1):return false
	var expected:Dictionary=game.tactics.memory.nightbloom_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(scout.ready)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=Flower.position_at(game,scout.pos,expected.first.point)
	if not check(actor.pos.is_finite(),"restored first mark can be evaded and a fresh mark reached"):return false
	Flower.advance(game,int(expected.first.activate)+20)
	if not check(Flower.impact(game,slot).is_empty() and scout.framework_sequence==1,"resumed first flight settles exactly once without reopening first beat"):return false
	if not check(Flower.lock(game,slot,Flower.SECOND),"real scripted second beat after process restart"):return false
	if not check(scout.attack.patches[0].distance_to(expected.first.point)>2.0,"new second aim differs from first"):return false
	Flower.advance(game,int(scout.windup))
	var second:=Flower.impact(game,slot)
	if not check(not second.is_empty() and scout.framework_sequence==0,"second accepted launch consumes the pair"):return false
	expected.second=second.duplicate(true)
	expected.mana=scout.framework_mana.duplicate(true)
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return true

func settle_reopened_nightbloom(game:Node,actor:Dictionary)->bool:
	if not check_nightbloom_phase(game,0):return false
	var expected:Dictionary=game.tactics.memory.nightbloom_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	actor.pos=expected.first.point
	var hp:float=preload("res://player_vitals.gd").current_hp(actor)
	game.CombatClock.resume_at(maxi(game.CombatClock.now(),int(expected.second.activate)))
	game.Bosses.tick_hazards(game,game.CombatClock.now())
	game.Bosses.tick_hazards(game,game.CombatClock.now())
	return check(Flower.impact(game,slot).is_empty() and scout.framework_sequence==0 and preload("res://player_vitals.gd").current_hp(actor)==hp,
		"reopened second flight is consumed once at its independent mark, with no stale first impact")


const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Mould=preload("res://tests/support/mouldmass_world_case.gd")
const Motion=preload("res://mob_sim/abilities/committed_motion.gd")

func prepare_brambleknot(game:Node,actor:Dictionary)->bool:
	const Vitals=preload("res://player_vitals.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	var slot:=Mould.generate(game,actor,0) if mouldmass else Roll.generate(game,actor)
	if not check(slot>=0,"normal procedural terrain admits complete committed ground-motion kit"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	if not check(Mould.lock(game,slot) if mouldmass else Roll.lock(game,slot),"real committed motion warning before save"):return false
	var from:Vector3=scout.attack.from
	var direction:Vector3=(scout.attack.to-from).normalized()
	actor.pos=from+direction*(.75 if mouldmass else .9)
	var hp:=Vitals.current_hp(actor)
	Roll.advance(game,int(scout.windup))
	# A lethal contact uses the real guarded transaction boundary. Inject a
	# verified write rollback, then retry the same pending swept receipt.
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(1)
	game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
	for _i in 5:
		Roll.step(game)
		scout=game.encounter.scout(slot)
		if Roll.motion(scout).get("pending",[]).size()==1:break
	actor=game.players[1]
	if not check(game.participation.active() and Vitals.current_hp(actor)==1 and Roll.motion(scout).get("contacts",[]).is_empty() and Roll.motion(scout).get("pending",[]).size()==1,"verified lethal-contact rollback restores HP and the exact unspent segment receipt"):return false
	game.remove_meta(&"guarded_gameplay_test_fault")
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(hp)
	var stopped_at:Vector3=scout.pos
	Roll.step(game)
	scout=game.encounter.scout(slot)
	if not check(scout.pos==stopped_at and Roll.motion(scout).pending.is_empty(),"retry resolves the original pending segment without another displacement"):return false
	for _i in (13 if mouldmass else 3):Roll.step(game)
	if not check(Vitals.current_hp(actor)<hp and Roll.motion(scout).contacts.size()==1 and Roll.motion(scout).brake_left<0,"one actual contact in a mid-travel committed roll"):return false
	game.tactics.memory.bramble_expected={"slot":slot,"token":game.encounter.token(slot),"state":Roll.motion(scout).duplicate(true),"position":scout.pos}
	if mouldmass:
		var trail:=Motion.trail_geometry(Roll.motion(scout))
		if not check(not trail.is_empty(),"actual traversed slow body at save"):return false
		game.tactics.memory.bramble_expected.trail=trail
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return true

func check_brambleknot_phase(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.bramble_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	return check(game.encounter.token(slot)==expected.token and Roll.motion(scout)==expected.state and scout.pos==expected.position and (not mouldmass or Motion.trail_geometry(Roll.motion(scout))==expected.trail) and game.enemy_framework.prepare(),"original token, committed path, position, receipts, derived body and remaining brake preserved") and (not brambleknot or check(Roll.drawn_pose(game,slot,Roll.motion(scout)),"restart restores imported body rotation from the actual footprint"))

func release_brambleknot(game:Node,actor:Dictionary)->bool:
	if not check_brambleknot_phase(game):return false
	const Vitals=preload("res://player_vitals.gd")
	var expected:Dictionary=game.tactics.memory.bramble_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(scout.ready)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var hp:=Vitals.current_hp(actor)
	var direction:Vector3=Roll.v3((Vector2(expected.state.end)-Vector2(expected.state.origin)).normalized())
	for _i in 5:
		actor.pos=scout.pos+direction*.2
		Roll.step(game)
	if not check(Vitals.current_hp(actor)==hp and Roll.motion(scout).contacts.size()==1,"restored pass cannot repeat its already applied contact"):return false
	actor.pos=game.battlefield.entry
	if not check(Roll.brake(game,scout) and scout.pos.distance_to(Roll.v3(expected.state.end))<.01,"resumed actual roll reaches the unchanged endpoint and brakes"):return false
	expected.state=Roll.motion(scout).duplicate(true);expected.position=scout.pos
	if mouldmass:expected.trail=Motion.trail_geometry(Roll.motion(scout))
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return true

func settle_reopened_brambleknot(game:Node,actor:Dictionary)->bool:
	if not check_brambleknot_phase(game):return false
	var expected:Dictionary=game.tactics.memory.bramble_expected
	var scout:Dictionary=game.encounter.scout(expected.slot)
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=game.battlefield.entry
	for _i in int(expected.state.brake_left)+1:
		Roll.step(game)
		if not check(scout.pos==expected.position,"restored brake remains stationary"):return false
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(Roll.motion(scout).is_empty() and (not mouldmass or Motion.trail_geometry(Roll.motion(scout)).is_empty()),"restored recovery and derived field expire once without a new attack or contact")


const PollenCase=preload("res://tests/support/pollenveil_world_case.gd")
const PollenFields=preload("res://enemy_support_fields.gd")

func prepare_pollenveil(game:Node,actor:Dictionary)->bool:
	var expected:=PollenCase.generate(game,actor)
	if not check(not expected.is_empty(),"ordinary generated Pollenveil and nearby escort"):return false
	for slot in game.encounter.scout_count():
		if slot not in [expected.flower,expected.escort]:game.encounter.despawn(slot)
	var flower:Dictionary=game.encounter.scout(expected.flower)
	expected.point=flower.pos
	game.tactics.memory.pollen_expected=expected
	return check_pollenveil(game,true)

func check_pollenveil(game:Node,active:bool)->bool:
	var expected:Dictionary=game.tactics.memory.pollen_expected
	var slot:int=expected.flower
	var flower:Dictionary=game.encounter.scout(slot)
	return check(game.encounter.alive(slot,expected.token) and flower.pos==expected.point and PollenFields.strain(flower)==int(expected.strain) and PollenFields.active_strains(game).has(slot)==active and not flower.has("framework_mana") and not flower.has("attack") and game.prepare_resumed_enemy_framework(),"same persistent strain and token, derived escort membership, no stale timed benefits through rollback/restart")

func uproot_pollenveil(game:Node)->bool:
	if not check_pollenveil(game,true):return false
	var expected:Dictionary=game.tactics.memory.pollen_expected
	game.encounter.despawn(expected.escort)
	game.encounter.despawn(-1)
	game.tactics.winding_up=false
	return check_pollenveil(game,false)


const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")

func prepare_wickerthorn(game:Node,actor:Dictionary)->bool:
	var slot:=Wicker.generate(game,actor,0)
	if not check(slot>=0,"ordinary generated valid Wickerthorn tree perch"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(Wicker.lock(game,slot,Wicker.OPENING),"actual one-shot spring commitment before suspension"):return false
	game.tactics.memory.wicker_expected={"slot":slot,"token":game.encounter.token(slot),"perch":scout.framework_perch.duplicate(true),"plan":scout.attack.duplicate(true),"due":scout.windup}
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return true

func check_wickerthorn(game:Node,attached:bool)->bool:
	var expected:Dictionary=game.tactics.memory.wicker_expected
	var slot:int=expected.slot
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and scout.framework_perch==expected.perch and scout.framework_perched==attached and game.enemy_framework.prepare(),"same stable tree, source token and one-shot state survived rollback/restart"):return false
	if not check((scout.attack==expected.plan and int(scout.windup)==int(expected.due) and scout.pos==expected.perch.anchor) if attached else (int(scout.windup)==0 and scout.pos==expected.plan.to),"exact retained opening warning or consumed landing snapshot"):return false
	var pose:Dictionary=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot()).get(slot,{})
	if not check(pose.get("perch_active",false)==attached and pose.get("perch_tree","")==expected.perch.tree,"restored authored projection retains the host tree and attached state"):return false
	if attached:
		return check(pose.get("mode","")=="perch_spring" and is_equal_approx(float(pose.get("total",0.)),float(expected.plan.presentation_windup_ms)*.001),"resumed peel receives its original committed duration")
	if int(scout.get("framework_recovery",0))>game.CombatClock.now() and game.CombatClock.now()-int(scout.get("wicker_visual_release",{}).get("at",0))<1000:
		return check(pose.get("mode","")=="wicker_land" and not pose.perch_active,"resumed accepted landing reconstructs the authored root-foot recovery")
	return true

func release_wickerthorn(game:Node,actor:Dictionary)->bool:
	const Vitals=preload("res://player_vitals.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	if not check_wickerthorn(game,true):return false
	var expected:Dictionary=game.tactics.memory.wicker_expected
	var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.plan.to
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	var hp:=Vitals.current_hp(actor)
	Roll.advance(game,int(expected.due))
	if not check(not scout.framework_perched and scout.pos==expected.plan.to and Vitals.current_hp(actor)<hp,"one actual resumed landing/contact consumes the opening once"):return false
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_wickerthorn(game,false)

func settle_wickerthorn(game:Node,actor:Dictionary)->bool:
	if not check_wickerthorn(game,false):return false
	var expected:Dictionary=game.tactics.memory.wicker_expected
	var scout:Dictionary=game.encounter.scout(expected.slot)
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=Wicker.near(game,scout.pos,1.05)
	var passed:bool=Vector3(actor.pos).is_finite() and Wicker.lock(game,int(expected.slot),Wicker.STAB) and not scout.framework_perched
	var now:int=game.CombatClock.now()
	game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(passed,"second restart cannot reopen the single perch attack; independent ground stab locks")


const Mantle=preload("res://tests/support/mantlefern_case.gd")
const MantleScreen=preload("res://mob_sim/abilities/directional_screen.gd")
const MantleConditions=preload("res://player_hit_conditions.gd")
const MantleVitals=preload("res://player_vitals.gd")

func prepare_mantlefern(game:Node,actor:Dictionary)->bool:
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var selected:=Mantle.generate(game)
	if not check(selected.size()==2,"ordinary generated fern available for suspend"):return false
	var slot:int=selected[0];var scout:Dictionary=game.encounter.scout(slot)
	for other in game.encounter.scout_count():
		if other!=slot:game.encounter.despawn(other)
	game.encounter.despawn(-1)
	# Choose a real clear floor position without replacing its topology; the
	# next process must regenerate and certify exactly the same terrain.
	var found:=false
	for i in 32:
		var axis:=Vector3(cos(i*TAU/32.0),0,sin(i*TAU/32.0))
		var point:Vector3=game.battlefield.entry+axis*3.0
		if game.battlefield.occupied(point,.7) or not game.battlefield.clear_line(point,game.battlefield.entry):continue
		scout.pos=point;actor.pos=game.battlefield.entry;scout.engaged=true;found=true;break
	if not check(found and game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,"willow_snare"),"real plant on certified generated ground before suspension"):return false
	Roll.advance(game,int(scout.windup))
	if not check(not scout.get("framework_screen",{}).is_empty(),"actual screen planted"):return false
	var near:Vector3= Wicker.near(game,scout.pos,1.05)
	if not check(near.is_finite(),"close approach on actual floor"):return false
	actor.pos=near
	if not check(Wicker.lock(game,slot,"mantlefern_grasp"),"committed real root grasp before suspension"):return false
	game.tactics.memory.mantle_expected={"slot":slot,"token":game.encounter.token(slot),"screen":scout.framework_screen.duplicate(true),"attack":scout.attack.duplicate(true),"due":scout.windup,"victim":near}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return true

func check_mantlefern(game:Node,committed:bool)->bool:
	var expected:Dictionary=game.tactics.memory.mantle_expected
	var slot:int=expected.slot;var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and scout.framework_screen==expected.screen and MantleScreen.valid(scout.framework_screen,scout.max_hp) and game.enemy_framework.prepare(),"screen direction and remaining damage budget survive reconstruction and rollback"):return false
	if committed:return check(scout.attack==expected.attack and int(scout.windup)==int(expected.due),"locked original grasp survives including source life and geometry")
	return check(int(scout.windup)==0 and game.players[1][MantleConditions.STATE].root_until_ms()==int(expected.root_until),"consumed grasp and exact damage-free root deadline survive second restart")

func release_mantlefern(game:Node,actor:Dictionary)->bool:
	if not check_mantlefern(game,true):return false
	var expected:Dictionary=game.tactics.memory.mantle_expected
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now());actor.pos=expected.victim
	var hp:=MantleVitals.current_hp(actor);var grace:int=actor[MantleConditions.STATE].grace_until_ms()
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)==hp and actor[MantleConditions.STATE].grace_until_ms()==grace and actor[MantleConditions.STATE].root_active(game.CombatClock.now()),"one resumed grasp applies only the original root, no damage or grace"):return false
	expected.root_until=actor[MantleConditions.STATE].root_until_ms()
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_mantlefern(game,false)


const Rootwrought=preload("res://tests/support/rootwrought_world_case.gd")
const Waves=preload("res://enemy_expanding_waves.gd")

func prepare_rootwrought(game:Node,actor:Dictionary)->bool:
	var slot:=Rootwrought.generate(game,actor)
	if not check(slot>=0,"normal generated Rootwrought for guarded suspension"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	if not check(Rootwrought.lock_slam(game,slot,actor),"real independent heavy center lock on generated floor"):return false
	var scout:Dictionary=game.encounter.scout(slot)
	var at:Vector3=scout.attack.to;var due:int=scout.windup
	var outside:=Wicker.near(game,at,3.0)
	if not check(outside.is_finite(),"real outer band position"):return false
	var hp:=MantleVitals.current_hp(actor)
	actor.pos=at;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace();actor[MantleVitals.STATE]=actor[MantleVitals.STATE].with_hp(1)
	game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path:String):return ERR_FILE_CANT_WRITE if step=="stage" and path==G+".txn_stage" else OK)
	Roll.advance(game,due)
	actor=game.players[1]
	var wave:=Rootwrought.hazard(game)
	if not check(game.participation.active() and MantleVitals.current_hp(actor)==1 and not wave.is_empty() and Waves.valid(wave) and wave.wave.contacts.is_empty() and wave.wave.pending.size()==1 and wave.wave.pending[0].heavy,"verified lethal-center rollback retains exact unspent contact and active hazard"):return false
	game.remove_meta(&"guarded_gameplay_test_fault")
	actor[MantleVitals.STATE]=actor[MantleVitals.STATE].with_hp(hp)
	Roll.step(game)
	wave=Rootwrought.hazard(game)
	if not check(MantleVitals.current_hp(actor)<hp and wave.wave.contacts.size()==1 and wave.wave.pending.is_empty(),"retry consumes original captured contact once"):return false
	actor.pos=outside;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	Roll.advance(game,due+220)
	game.tactics.memory.rootwrought_expected={"wave":wave.duplicate(true),"slot":slot,"token":game.encounter.token(slot),"outside":outside}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_rootwrought(game,true)

func check_rootwrought(game:Node,active:bool)->bool:
	var expected:Dictionary=game.tactics.memory.rootwrought_expected
	var wave:=Rootwrought.hazard(game)
	if not check(game.encounter.token(expected.slot)==expected.token and game.enemy_framework.prepare(),"original source identity survives restart"):return false
	return check((not wave.is_empty() and Waves.valid(wave) and wave==expected.wave) if active else wave.is_empty(),"exact active wave receipts and front survive guarded restore, or consumed band stays retired")

func release_rootwrought(game:Node,actor:Dictionary)->bool:
	if not check_rootwrought(game,true):return false
	var expected:Dictionary=game.tactics.memory.rootwrought_expected
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.wave.until)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.outside;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.wave.until)+30)
	if not check(MantleVitals.current_hp(actor)==hp and Rootwrought.hazard(game).is_empty(),"resumed moving band cannot replay its original center life"):return false
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_rootwrought(game,false)


const Coil=preload("res://tests/support/coilpod_world_case.gd")
const PhaseShell=preload("res://mob_sim/abilities/phase_shell.gd")

func prepare_coilpod(game:Node,actor:Dictionary)->bool:
	var slot:=Coil.generate(game,actor)
	if not check(slot>=0,"normal generated Coilpod for guarded suspension"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(PhaseShell.host_closed(scout,game.CombatClock.now()) and Wicker.lock(game,slot,Coil.LEFT),"closed source and actual first lock"):return false
	var old_direction:=Coil.direction(scout)
	Roll.advance(game,int(scout.windup))
	if not check(scout.framework_sequence==1 and not PhaseShell.host_closed(scout,game.CombatClock.now()),"accepted left release and exposed recovery"):return false
	var point:=Wicker.near(game,scout.pos,1.55)
	if not check(point.is_finite(),"legal close slot for second beat"):return false
	actor.pos=point
	Roll.advance(game,int(scout.ready)-20)
	if not check(Wicker.lock(game,slot,Coil.RIGHT) and not PhaseShell.host_closed(scout,game.CombatClock.now()),"separately captured right lock before suspend"):return false
	game.tactics.memory.coil_expected={"slot":slot,"token":game.encounter.token(slot),"attack":scout.attack.duplicate(true),"due":scout.windup,"victim":Vector3(scout.pos)+Coil.direction(scout)*1.0,"cooldowns":scout.framework_cooldowns.duplicate(true),"first_direction":old_direction}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_coilpod(game,true)

func check_coilpod(game:Node,locked:bool)->bool:
	var expected:Dictionary=game.tactics.memory.coil_expected
	var slot:int=expected.slot;var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and game.enemy_framework.prepare(),"source token and compatible sequence restore"):return false
	if locked:return check(scout.framework_sequence==1 and scout.attack==expected.attack and scout.windup==expected.due and scout.framework_cooldowns==expected.cooldowns and not PhaseShell.host_closed(scout,game.CombatClock.now()),"exact captured direction, cooldown and exposed shell survive rollback/restart")
	return check(scout.framework_sequence==0 and scout.get("windup",0)==0 and scout.framework_recovery==expected.recovery and scout.framework_cooldowns==expected.completed,"consumed right beat and actual recovery/cooldowns survive second restart")

func release_coilpod(game:Node,actor:Dictionary)->bool:
	if not check_coilpod(game,true):return false
	var expected:Dictionary=game.tactics.memory.coil_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.victim;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	if not check(Coil.attack(game,1,expected.slot,4)==4,"ordinary full damage during resumed opened shell"):return false
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and scout.framework_sequence==0 and not PhaseShell.host_closed(scout,game.CombatClock.now()),"resumed right resolves once and keeps full exposed recovery"):return false
	expected.recovery=scout.framework_recovery;expected.completed=scout.framework_cooldowns.duplicate(true)
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_coilpod(game,false)

func settle_coilpod(game:Node,actor:Dictionary)->bool:
	if not check_coilpod(game,false):return false
	var expected:Dictionary=game.tactics.memory.coil_expected
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.recovery)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now());actor.pos=game.battlefield.entry
	var body:Dictionary=game.encounter.scout(expected.slot)
	if Vector3(actor.pos).distance_to(body.pos)<3.5:
		var away:=Wicker.near(game,body.pos,4.0)
		if not check(away.is_finite(),"certified outside-range closure position"):return false
		actor.pos=away
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.recovery))
	var closed:=PhaseShell.host_closed(game.encounter.scout(expected.slot),game.CombatClock.now())
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(closed and MantleVitals.current_hp(actor)==hp and Coil.attack(game,1,expected.slot,4)==3,"resumed recovery recloses at original deadline and cannot replay strike")


const Seam=preload("res://tests/support/seamroot_world_case.gd")

func prepare_seamroot(game:Node,actor:Dictionary)->bool:
	var slot:=Seam.generate(game,actor)
	if not check(slot>=0,"actual generated Seamroot available"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(Wicker.lock(game,slot,Seam.EMERGE) and scout.framework_sequence==0,"actual certified first exit before suspension"):return false
	game.tactics.memory.seam_expected={"slot":slot,"token":game.encounter.token(slot),"origin":scout.pos,"exit":scout.attack.to,"attack":scout.attack.duplicate(true),"due":scout.windup}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_seamroot(game,true)

func check_seamroot(game:Node,locked:bool)->bool:
	var expected:Dictionary=game.tactics.memory.seam_expected
	var slot:int=expected.slot;var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and game.enemy_framework.prepare(),"compatible source token and adapter reconstruction"):return false
	if locked:return check(scout.framework_sequence==0 and scout.pos==expected.origin and scout.attack==expected.attack and scout.windup==expected.due,"exact certified origin, exit, source and first deadline survive rollback/restart")
	return check(scout.framework_sequence==1 and scout.pos.distance_to(expected.exit)<.05 and int(scout.windup)==0 and scout.framework_recovery==expected.recovery and scout.framework_cooldowns==expected.cooldowns,"successful emergence consumed and pending second beat at exact landing survives second restart")

func release_seamroot(game:Node,actor:Dictionary)->bool:
	if not check_seamroot(game,true):return false
	var expected:Dictionary=game.tactics.memory.seam_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.exit;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and scout.framework_sequence==1 and scout.pos.distance_to(expected.exit)<.05,"resumed first commitment lands exactly once and enables second beat"):return false
	expected.recovery=scout.framework_recovery;expected.cooldowns=scout.framework_cooldowns.duplicate(true)
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_seamroot(game,false)

func settle_seamroot(game:Node,actor:Dictionary)->bool:
	if not check_seamroot(game,false):return false
	var expected:Dictionary=game.tactics.memory.seam_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.recovery)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var near:=Wicker.near(game,scout.pos,1.4)
	if not check(near.is_finite(),"reachable actual follow-up on restored floor"):return false
	actor.pos=near
	if not check(Wicker.lock(game,expected.slot,Seam.LASH),"restored second beat uses a new separately selected arc"):return false
	var direction:=Roll.v3(scout.attack.framework_release.sector.facing)
	actor.pos=Vector3(scout.pos)+direction*1.0;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(scout.windup))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(MantleVitals.current_hp(actor)<hp and scout.framework_sequence==0 and scout.framework_cooldowns.seamroot_burrow==expected.cooldowns.seamroot_burrow,"actual follow-up contacts once and cannot replay or retime the original emergence")

const Husk=preload("res://tests/support/huskwhorl_world_case.gd")
func prepare_huskwhorl(game:Node,actor:Dictionary)->bool:
	var slot:=Husk.generate(game,actor)
	if not check(slot>=0,"actual generated Huskwhorl available"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(Wicker.lock(game,slot,Husk.DROP) and scout.framework_sequence==0,"actual certified first drop before suspension"):return false
	game.tactics.memory.husk_expected={"slot":slot,"token":game.encounter.token(slot),"origin":scout.pos,"exit":scout.attack.to,"attack":scout.attack.duplicate(true),"due":scout.windup}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_huskwhorl(game,true)

func check_huskwhorl(game:Node,locked:bool)->bool:
	var expected:Dictionary=game.tactics.memory.husk_expected
	var slot:int=expected.slot;var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and game.enemy_framework.prepare(),"compatible source token and adapter reconstruction"):return false
	var pose:Dictionary=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot()).get(slot,{})
	if locked:return check(scout.framework_sequence==0 and scout.pos==expected.origin and scout.attack==expected.attack and scout.windup==expected.due and pose.get("mode","")=="husk_drop" and float(pose.get("total",0.))>0.,"exact drop mark, source, deadline and pose survive rollback/restart")
	return check(scout.framework_sequence==1 and scout.pos.distance_to(expected.exit)<.05 and int(scout.windup)==0 and scout.framework_recovery==expected.recovery and scout.framework_cooldowns==expected.cooldowns and (game.CombatClock.now()>=int(expected.recovery) or pose.get("mode","")=="husk_drop_recover"),"grounded follow-up and active recovery pose retained at the actual landing")

func release_huskwhorl(game:Node,actor:Dictionary)->bool:
	if not check_huskwhorl(game,true):return false
	var expected:Dictionary=game.tactics.memory.husk_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.exit;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and scout.framework_sequence==1 and scout.pos.distance_to(expected.exit)<.05,"resumed first drop contacts exactly once and grounds body"):return false
	expected.recovery=scout.framework_recovery;expected.cooldowns=scout.framework_cooldowns.duplicate(true)
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_huskwhorl(game,false)

func settle_huskwhorl(game:Node,actor:Dictionary)->bool:
	if not check_huskwhorl(game,false):return false
	var expected:Dictionary=game.tactics.memory.husk_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.recovery)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=game.battlefield.entry
	if not check(Wicker.lock(game,expected.slot,Husk.RING) and scout.pos.distance_to(expected.exit)<.05,"restored grounded ring is independent of actor position"):return false
	var spots:Array=scout.attack.patches
	actor.pos=Vector3(spots[0]).lerp(spots[1],.5);actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	var seq:int=actor.get("damage_seq",0)
	Roll.advance(game,int(scout.windup))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(MantleVitals.current_hp(actor)<hp and int(actor.get("damage_seq",0))==seq+1 and scout.framework_sequence==0 and scout.framework_cooldowns.wasp_skirmish==expected.cooldowns.wasp_skirmish,"actual ring contacts once without replaying drop")

const Cinder=preload("res://tests/support/cinderbole_world_case.gd")
func prepare_cinderbole(game:Node,actor:Dictionary)->bool:
	var slot:=Cinder.generate(game,actor,true)
	if not check(slot>=0,"actual generated Cinderbole available"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var scout:Dictionary=game.encounter.scout(slot)
	var ember:Dictionary={}
	for i in 360:
		Roll.step(game)
		ember=Cinder.ember(game,slot)
		if not ember.is_empty():break
	if not check(not ember.is_empty(),"actual traveled ember exists before suspension"):return false
	actor.pos=Wicker.near(game,scout.pos,1.8)
	if not check(Vector3(actor.pos).is_finite(),"dry sweep position"):return false
	if not check(Wicker.lock(game,slot,Cinder.BASIC),"actual bough windup before suspension"):return false
	if not check(Cinder.cross_both(game,1,slot) and scout.framework_pressure.spent==0,"real HP crossings queued during sweep"):return false
	game.tactics.memory.cinder_expected={"slot":slot,"token":game.encounter.token(slot),"origin":scout.pos,"attack":scout.attack.duplicate(true),"due":scout.windup,"pressure":scout.framework_pressure.duplicate(),"ember":ember.duplicate(true)}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_cinderbole(game,0)

func check_cinderbole(game:Node,spent:int)->bool:
	var expected:Dictionary=game.tactics.memory.cinder_expected
	var slot:int=expected.slot;var scout:Dictionary=game.encounter.scout(slot)
	if not check(game.encounter.token(slot)==expected.token and game.enemy_framework.prepare() and scout.framework_pressure==expected.pressure and scout.framework_pressure.reached==2 and scout.framework_pressure.spent==spent and scout.attack==expected.attack and scout.windup==expected.due and scout.pos==expected.origin,"exact pending geometry and pressure receipts through rollback/restart"):return false
	var code:int=game.encounter.scout_codes(game.CombatClock.now())[slot]
	var catalog=preload("res://enemy_catalog.gd")
	var pose:Dictionary=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot()).get(slot,{})
	if not check((code&catalog.BOTANICAL_CINDER_CRACK_MASK)>>catalog.BOTANICAL_CINDER_CRACK_SHIFT==2 and pose.get("mode","")==("charge" if spent==0 else "threshold_blast") and float(pose.get("total",0.))>0.,"resumed presentation retains fissure stage and captured action time"):return false
	if spent==0:
		var actual:=Cinder.ember(game,slot)
		return check(not actual.is_empty() and actual.id==expected.ember.id and actual.point==expected.ember.point and actual.activate==expected.ember.activate and actual.until==expected.ember.until,"exact existing step patch retained, not regenerated")
	return true

func release_cinderbole(game:Node,actor:Dictionary)->bool:
	if not check_cinderbole(game,0):return false
	var expected:Dictionary=game.tactics.memory.cinder_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=game.battlefield.entry
	Roll.advance(game,int(expected.due))
	if not check(Wicker.lock(game,expected.slot,Cinder.BLAST) and scout.framework_pressure.spent==1,"recovered sweep finishes before first queued radial warning"):return false
	expected.attack=scout.attack.duplicate(true);expected.due=scout.windup;expected.pressure=scout.framework_pressure.duplicate()
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_cinderbole(game,1)

func settle_cinderbole(game:Node,actor:Dictionary)->bool:
	if not check_cinderbole(game,1):return false
	var expected:Dictionary=game.tactics.memory.cinder_expected;var scout:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=Wicker.near(game,scout.pos,1.8);actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	if not check(Vector3(actor.pos).is_finite(),"actual reachable blast target"):return false
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and scout.framework_pressure.spent==1,"accepted first blast once at original center"):return false
	actor.pos=game.battlefield.entry
	if not check(Wicker.lock(game,expected.slot,Cinder.BLAST) and scout.framework_pressure.spent==2 and scout.attack.framework_release.threshold==2,"pending next threshold survives first committed blast"):return false
	Roll.advance(game,int(scout.windup))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(scout.framework_pressure.spent==2 and scout.framework_pressure.reached==2,"both per-life receipts remain spent")

const Thornweft=preload("res://tests/support/thornweft_world_case.gd")
const ThornCase=preload("res://tests/support/thornweft_case.gd")
const RunnerPaths=preload("res://enemy_runner_paths.gd")
func prepare_thornweft(game:Node,actor:Dictionary)->bool:
	var slot:=Thornweft.generate(game,actor)
	if not check(slot>=0,"ordinary generated Thornweft"):return false
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var body:Dictionary=game.encounter.scout(slot)
	if not check(Wicker.lock(game,slot,Thornweft.MOVE),"real runner warning before guarded contact"):return false
	var path:PackedVector2Array=body.attack.framework_release.points
	var hp:=MantleVitals.current_hp(actor)
	actor.pos=RunnerPaths.v3(path[3]);actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace();actor[MantleVitals.STATE]=actor[MantleVitals.STATE].with_hp(1)
	var due:int=body.windup
	game.set_meta(&"guarded_gameplay_test_fault",func(step:String,path_:String):return ERR_FILE_CANT_WRITE if step=="stage" and path_==G+".txn_stage" else OK)
	Roll.advance(game,due)
	for i in 15:
		Roll.step(game)
		var active:=ThornCase.entry(game)
		if not active.is_empty() and active.runner_path.pending.size()==1:break
	actor=game.players[1]
	var hazard:=ThornCase.entry(game)
	if not check(game.participation.active() and MantleVitals.current_hp(actor)==1 and not hazard.is_empty() and RunnerPaths.valid(hazard) and hazard.runner_path.contacts.is_empty() and hazard.runner_path.pending.size()==1,"verified contact rollback restores exact unspent advancing receipt"):return false
	game.remove_meta(&"guarded_gameplay_test_fault")
	actor[MantleVitals.STATE]=actor[MantleVitals.STATE].with_hp(hp)
	Roll.step(game)
	hazard=ThornCase.entry(game)
	if not check(MantleVitals.current_hp(actor)<hp and hazard.runner_path.contacts.size()==1 and hazard.runner_path.pending.is_empty(),"retry accepts original advancing contact exactly once"):return false
	actor.pos=RunnerPaths.v3(path[-1])
	Roll.advance(game,due+230)
	game.tactics.memory.thorn_expected={"slot":slot,"token":game.encounter.token(slot),"hazard":hazard.duplicate(true)}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_thornweft(game)

func check_thornweft(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.thorn_expected
	var hazard:=ThornCase.entry(game)
	var body:Dictionary=game.encounter.scout(expected.slot)
	return check(game.encounter.token(expected.slot)==expected.token and game.prepare_resumed_enemy_framework() and body.framework_runner_phase==1 and not hazard.is_empty() and RunnerPaths.valid(hazard) and hazard==expected.hazard,"original source, full path, phase and exact spent contacts survive guarded reload")

func release_thornweft(game:Node,actor:Dictionary)->bool:
	if not check_thornweft(game):return false
	var expected:Dictionary=game.tactics.memory.thorn_expected;var hazard:=ThornCase.entry(game)
	game.tactics.winding_up=false;game.tactics.ready_at=int(hazard.until)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=RunnerPaths.v3(hazard.runner_path.path[-1]);actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(hazard.activate)+900)
	if not check(MantleVitals.current_hp(actor)==hp and hazard.runner_path.contacts.size()==1,"resumed advancing front cannot replay previously hit life"):return false
	actor.pos=RunnerPaths.v3(hazard.runner_path.path[6]);actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	Roll.advance(game,int(hazard.activate)+1900)
	if not check(MantleVitals.current_hp(actor)<hp and hazard.runner_path.pulse==1 and hazard.runner_path.pending.is_empty(),"later genuine settled pulse is distinct and consumed once"):return false
	expected.hazard=hazard.duplicate(true)
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_thornweft(game)

func settle_thornweft(game:Node,actor:Dictionary)->bool:
	if not check_thornweft(game):return false
	var hazard:=ThornCase.entry(game)
	game.tactics.winding_up=false;game.tactics.ready_at=int(hazard.until)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=RunnerPaths.v3(hazard.runner_path.path[6]);actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(hazard.until))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(MantleVitals.current_hp(actor)==hp and ThornCase.entry(game).is_empty(),"resumed spent pulse cannot repeat; retract clears the actual path")


const ChorusWorld=preload("res://tests/support/chorusreed_world_case.gd")
const ChorusCase=preload("res://tests/support/chorusreed_case.gd")

func prepare_chorusreed(game:Node,actor:Dictionary)->bool:
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var pair:=ChorusWorld.generate(game,actor)
	if not check(not pair.is_empty(),"ordinary generated Chorusreed and relay fighter"):return false
	var body:Dictionary=game.encounter.scout(pair.slot)
	if not check(Wicker.lock(game,pair.slot,ChorusCase.BASIC) and body.attack.framework_release.relay.slot==pair.ally,"actual straight extension before guarded suspension"):return false
	pair.token=game.encounter.token(pair.slot);pair.ally_token=game.encounter.token(pair.ally)
	pair.capture=body.attack.duplicate(true);pair.due=body.windup;pair.remaining=0
	game.tactics.memory.chorus_expected=pair
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_chorusreed(game)

func check_chorusreed(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.chorus_expected
	var body:Dictionary=game.encounter.scout(expected.slot)
	return check(game.encounter.token(expected.slot)==expected.token and game.encounter.token(expected.ally)==expected.ally_token and game.enemy_framework.prepare() and body.framework_chorus_remaining==expected.remaining and body.attack==expected.capture and body.windup==expected.due,"exact real ally registration, source, aimed sectors and chain index survive rollback/restart")

func release_chorusreed(game:Node,actor:Dictionary)->bool:
	if not check_chorusreed(game):return false
	var expected:Dictionary=game.tactics.memory.chorus_expected
	var body:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=Vector3(expected.origin)+Vector3(expected.direction)*5.25;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor);var start:int=game.combat_event_serial
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and ChorusCase.pulses(game,start).size()==2,"resumed optional extension releases exactly two sectors once"):return false
	actor.pos=Vector3(expected.origin)+Vector3(expected.direction)*2.5
	if not check(Wicker.lock(game,expected.slot,ChorusCase.CHAIN),"first independently warned chain follows restored pulse"):return false
	Roll.advance(game,int(body.windup))
	actor.pos=Vector3(expected.origin)-Vector3(expected.direction)*2.5
	if not check(Wicker.lock(game,expected.slot,ChorusCase.CHAIN) and body.framework_chorus_remaining==2,"actual later fresh warning between chain bursts"):return false
	expected.capture=body.attack.duplicate(true);expected.due=body.windup;expected.remaining=2
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_chorusreed(game)

func settle_chorusreed(game:Node,actor:Dictionary)->bool:
	if not check_chorusreed(game):return false
	var expected:Dictionary=game.tactics.memory.chorus_expected
	var body:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=Vector3(expected.origin)-Vector3(expected.direction)*2.5;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor);var start:int=game.combat_event_serial
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and ChorusCase.pulses(game,start).size()==1 and body.framework_chorus_remaining==1,"resumed second distinct burst releases once; first is not replayed"):return false
	actor.pos=Vector3(expected.origin)+Vector3(expected.direction)*2.5
	if not check(Wicker.lock(game,expected.slot,ChorusCase.CHAIN),"third fresh warning remains available"):return false
	Roll.advance(game,int(body.windup))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(body.framework_chorus_remaining==0 and int(body.framework_cooldowns[ChorusCase.CHAIN])>int(body.ready),"full final chain cooldown retained")


const LanternWorld=preload("res://tests/support/lanternmaw_world_case.gd")
const LanternLure=preload("res://enemy_lanternmaw.gd")

func prepare_lanternmaw(game:Node,actor:Dictionary)->bool:
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var found:=LanternWorld.generate(game,actor)
	if not check(not found.is_empty(),"actual concealed Lanternmaw and genuine flora before suspension"):return false
	var body:Dictionary=game.encounter.scout(found.slot)
	found.lure=body[LanternLure.KEY].duplicate(true);found.natural=game.wild_flora.savepoint()
	game.tactics.memory.lantern_expected=found
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_lanternmaw(game,true)

func check_lanternmaw(game:Node,hidden:bool)->bool:
	var expected:Dictionary=game.tactics.memory.lantern_expected
	var body:Dictionary=game.encounter.scout(expected.slot)
	return check(game.encounter.token(expected.slot)==expected.token and game.prepare_resumed_enemy_framework() and LanternLure.valid(body.get(LanternLure.KEY)) and body[LanternLure.KEY]==expected.lure and LanternLure.concealed(body)==hidden and LanternLure.identity(game,expected.slot)==expected.identity and LanternLure.point(game,body).is_equal_approx(expected.contact) and game.wild_flora.savepoint()==expected.natural,"exact body/token, imitation offset and reveal/contacts plus independent natural specimen survive verified rollback and restart")

func release_lanternmaw(game:Node,actor:Dictionary)->bool:
	if not check_lanternmaw(game,true):return false
	var expected:Dictionary=game.tactics.memory.lantern_expected
	var body:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=game.CombatClock.now()+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.harvest_at
	var cargo:Dictionary=actor.carried_items.duplicate(true);var hp:=MantleVitals.current_hp(actor)
	if not check(game.harvest_wild_flora(1,expected.identity) and not LanternLure.concealed(body) and actor.carried_items==cargo and MantleVitals.current_hp(actor)==hp and not game.harvest_wild_flora(1,expected.identity),"ordinary resumed harvest ambush once without reward/damage"):return false
	actor.pos=expected.contact
	expected.lure=body[LanternLure.KEY].duplicate(true);expected.cargo=cargo
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_lanternmaw(game,false)

func settle_lanternmaw(game:Node,actor:Dictionary)->bool:
	if not check_lanternmaw(game,false):return false
	var expected:Dictionary=game.tactics.memory.lantern_expected
	game.tactics.winding_up=false;game.tactics.ready_at=game.CombatClock.now()+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=expected.contact
	if not check(not game.harvest_wild_flora(1,expected.identity) and actor.carried_items==expected.cargo,"revealed bait stays unclaimable after second restart"):return false
	Roll.step(game)
	if not check(actor.pos==expected.contact and game.encounter.scout(expected.slot)[LanternLure.KEY].contacts.size()==1,"restored contact receipt prevents repeated pull of same life"):return false
	actor.pos=expected.harvest_at;Roll.step(game);actor.pos=expected.contact
	Roll.step(game)
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(actor.pos.distance_to(expected.contact)>1.2 and actor.carried_items==expected.cargo and game.wild_flora.savepoint()==expected.natural,"actual later contact pull after leaving; no invented claim or cargo")


const WiltWorld=preload("res://tests/support/wiltshade_world_case.gd")
const WiltCase=preload("res://tests/support/wiltshade_case.gd")
const WiltOwner=preload("res://enemy_wiltshade.gd")

func prepare_wiltshade(game:Node,actor:Dictionary)->bool:
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var slot:=WiltWorld.generate(game,actor)
	if not check(slot>=0,"actual generated Wiltshade"):return false
	var scout:Dictionary=game.encounter.scout(slot)
	if not check(WiltCase.lock(game,slot,WiltCase.BASIC) and scout.attack.framework_release.manifest.sites.size()==2,"actual ground and two planned copy sites"):return false
	game.tactics.memory.wilt_expected={"slot":slot,"token":game.encounter.token(slot),"capture":scout.attack.duplicate(true),"due":scout.windup,"nodes":WiltOwner.nodes(game,slot),"stage":0}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_wiltshade(game)

func check_wiltshade(game:Node)->bool:
	var expected:Dictionary=game.tactics.memory.wilt_expected
	var body:Dictionary=game.encounter.scout(expected.slot)
	if not check(game.prepare_resumed_enemy_framework() and game.encounter.token(expected.slot)==expected.token and body.attack==expected.capture and body.windup==expected.due and WiltOwner.nodes(game,expected.slot)==expected.nodes,"same original token, exact captured sites/link geometry and independently registered live copies after rollback/restart"):return false
	return check(expected.stage==0 or (not game.encounter.alive(expected.broken,expected.broken_token) and WiltCase.warns(game).size()==1),"broken captured endpoint remains canceled")

func release_wiltshade(game:Node,actor:Dictionary)->bool:
	if not check_wiltshade(game):return false
	var expected:Dictionary=game.tactics.memory.wilt_expected;var body:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=body.attack.patches[0];actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor)
	Roll.advance(game,int(expected.due))
	var nodes:=WiltOwner.nodes(game,expected.slot)
	if not check(MantleVitals.current_hp(actor)<hp and nodes.size()==3,"restored direct spell strikes and creates exactly two real copies once"):return false
	actor.pos=WiltCase.point_for(game,body.pos,nodes)
	if not check(WiltCase.lock(game,expected.slot,WiltCase.LINK) and body.attack.framework_release.manifest.links.size()==2,"actual new two-link capture"):return false
	var links:Array=body.attack.framework_release.manifest.links
	var broken:=WiltCase.leaf(nodes,links)
	if not check(broken>=0,"one real copy endpoint can be broken"):return false
	expected.broken=broken;expected.broken_token=game.encounter.token(broken)
	preload("res://outgoing_hits.gd").hit_world(game,1,broken,game.encounter.position(broken),{"damage":1000.0,"knockback":0.0},game.CombatClock.now())
	expected.capture=body.attack.duplicate(true);expected.due=body.windup;expected.nodes=WiltOwner.nodes(game,expected.slot);expected.stage=1;expected.keep=WiltCase.survives(links,broken)
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_wiltshade(game)

func settle_wiltshade(game:Node,actor:Dictionary)->bool:
	if not check_wiltshade(game):return false
	var expected:Dictionary=game.tactics.memory.wilt_expected;var body:Dictionary=game.encounter.scout(expected.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(expected.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var edge:Dictionary=expected.keep[0]
	actor.pos=WiltOwner.v3(edge.a.point.lerp(edge.b.point,.5));actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor);var start:int=game.combat_event_serial
	Roll.advance(game,int(expected.due))
	if not check(MantleVitals.current_hp(actor)<hp and WiltCase.releases(game,start).filter(func(e):return e.shape=="wilt_link").size()==1,"restored surviving exact band has one actual outcome, broken band not replayed"):return false
	var nodes:=WiltOwner.nodes(game,expected.slot);var old:Vector3=body.pos
	actor.pos=WiltCase.point_for(game,old,nodes)
	if not check(WiltCase.lock(game,expected.slot,WiltCase.BASIC),"fresh ground spell can still swap with surviving copy"):return false
	actor.pos=body.attack.patches[0]
	Roll.advance(game,int(body.windup))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(game.encounter.token(expected.slot)==expected.token and body.pos==WiltOwner.v3(nodes[1].point) and game.encounter.position(nodes[1].slot)==old,"same registered original swaps after actual resumed spell; no duplicate roster or reward")

const BroodWorld=preload("res://tests/support/sporemidden_world_case.gd")
const BroodCase=preload("res://tests/support/sporemidden_case.gd")
const BroodOwner=preload("res://enemy_sporemidden.gd")

func prepare_sporemidden(game:Node,actor:Dictionary)->bool:
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var slot:=BroodWorld.generate(game,actor)
	if not check(slot>=0,"actual generated Sporemidden"):return false
	var body:Dictionary=game.encounter.scout(slot)
	if not check(BroodCase.lock(game,slot,BroodCase.HATCH),"actual warned Stalkling hatch"):return false
	game.tactics.memory.brood_expected={"parent":slot,"parent_token":game.encounter.token(slot),"slot":slot,"token":game.encounter.token(slot),"attack":body.attack.duplicate(true),"due":body.windup,"born":0}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_sporemidden(game)

func check_sporemidden(game:Node)->bool:
	var e:Dictionary=game.tactics.memory.brood_expected
	var body:Dictionary=game.encounter.scout(e.slot);var parent:Dictionary=game.encounter.scout(e.parent)
	return check(game.prepare_resumed_enemy_framework() and game.encounter.token(e.parent)==e.parent_token and game.encounter.token(e.slot)==e.token and parent.summons==e.born and body.attack==e.attack and body.windup==e.due and BroodCase.children(game).size()==e.born,"exact source/child identity, birth budget and captured warning retained on rollback/restart")

func release_sporemidden(game:Node,actor:Dictionary)->bool:
	if not check_sporemidden(game):return false
	var e:Dictionary=game.tactics.memory.brood_expected
	var parent:Dictionary=game.encounter.scout(e.parent)
	game.tactics.winding_up=false;game.tactics.ready_at=int(e.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=BroodCase.target(game,parent.pos,5.3)
	var site:Vector3=parent.attack.hatch[0]
	Roll.advance(game,int(e.due))
	var children:=BroodCase.children(game)
	if not check(children.size()==1 and parent.summons==1 and game.encounter.position(children[0])==site,"actual restored hatch births only one Stalkling at exact site"):return false
	parent.ready=game.CombatClock.now()+60000
	e.slot=children[0];e.token=game.encounter.token(e.slot);e.born=1
	var child:Dictionary=game.encounter.scout(e.slot)
	actor.pos=BroodCase.target(game,site,2.0)
	if not check(Vector3(actor.pos).is_finite() and BroodCase.lock(game,e.slot,BroodCase.LUNGE),"actual independent child lunge committed"):return false
	e.attack=child.attack.duplicate(true);e.due=child.windup
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_sporemidden(game)

func settle_sporemidden(game:Node,actor:Dictionary)->bool:
	if not check_sporemidden(game):return false
	var e:Dictionary=game.tactics.memory.brood_expected;var body:Dictionary=game.encounter.scout(e.slot)
	game.tactics.winding_up=false;game.tactics.ready_at=int(e.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=body.attack.to;actor[MantleConditions.STATE]=actor[MantleConditions.STATE].clear_grace()
	var hp:=MantleVitals.current_hp(actor);var point:Vector3=actor.pos
	Roll.advance(game,int(e.due))
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check(game.encounter.position(e.slot).is_equal_approx(point) and MantleVitals.current_hp(actor)<hp and game.encounter.scout(e.parent).summons==1,"resumed Stalkling landing applies real contact once without replaying hatch")

const GraveWorld=preload("res://tests/support/gravegraft_world_case.gd")
const GraveCase=preload("res://tests/support/gravegraft_case.gd")

func grave_count(game:Node)->Array:
	var r:=GraveCase.receipts(game)
	return [r.kills,r.defeats,r.xp]

func prepare_gravegraft(game:Node,actor:Dictionary)->bool:
	game.CombatClock.begin_stepped(game.CombatClock.now())
	var setup:=GraveWorld.generate(game,actor)
	if not check(not setup.is_empty(),"real generated Gravegraft and ally"):return false
	var source:int=setup.caster;var fallen:int=setup.fighter
	var old:int=game.encounter.token(fallen)
	if not check(GraveCase.die(game,fallen) and game.encounter.can_reanimate(fallen,old),"actual confirmed defeated ally"):return false
	if not check(GraveCase.lock(game,source),"actual exact health-funded warned reanimation"):return false
	var body:Dictionary=game.encounter.scout(source)
	game.tactics.memory.grave_expected={"source":source,"source_token":game.encounter.token(source),"source_hp":game.encounter.hp(source),"fallen":fallen,"old":old,"point":game.encounter.position(fallen),"observer":setup.observer,"capture":body.attack.duplicate(true),"due":body.windup,"count":grave_count(game),"stage":0}
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_gravegraft(game)

func check_gravegraft(game:Node)->bool:
	var e:Dictionary=game.tactics.memory.grave_expected
	var body:Dictionary=game.encounter.scout(e.source)
	if not check(game.prepare_resumed_enemy_framework() and game.encounter.token(e.source)==e.source_token and game.encounter.hp(e.source)==e.source_hp and grave_count(game)==e.count and game.encounter.position(e.fallen)==e.point,"same caster HP, original reward/defeat totals and actual body position after rollback/restart"):return false
	if e.stage==0:return check(game.encounter.can_reanimate(e.fallen,e.old) and body.attack==e.capture and body.windup==e.due,"same genuine defeated token and exact reanimation capture")
	return check(game.encounter.reanimated(e.fallen) and game.encounter.token(e.fallen)==e.new_token and game.encounter.hp(e.fallen)==e.new_hp and not game.encounter.can_reanimate(e.fallen),"new restored identity, reduced HP and spent original defeat retained")

func release_gravegraft(game:Node,actor:Dictionary)->bool:
	if not check_gravegraft(game):return false
	var e:Dictionary=game.tactics.memory.grave_expected
	var body:Dictionary=game.encounter.scout(e.source)
	game.tactics.winding_up=false;game.tactics.ready_at=int(e.due)+60000
	game.CombatClock.begin_stepped(game.CombatClock.now())
	actor.pos=e.observer
	var captured:Dictionary=body.attack.framework_release.revival
	Roll.advance(game,int(e.due))
	if not check(game.encounter.reanimated(e.fallen) and game.encounter.token(e.fallen)!=e.old and game.encounter.hp(e.source)==e.source_hp-int(captured.cost) and grave_count(game)==e.count,"actual in-place restored body, exact caster health spend, no replay of first death reward"):return false
	e.new_token=game.encounter.token(e.fallen);e.new_hp=game.encounter.hp(e.fallen);e.source_hp=game.encounter.hp(e.source);e.stage=1
	var now:int=game.CombatClock.now();game.CombatClock.end_stepped();game.CombatClock.resume_at(now)
	return check_gravegraft(game)

func settle_gravegraft(game:Node,_actor:Dictionary)->bool:
	if not check_gravegraft(game):return false
	var e:Dictionary=game.tactics.memory.grave_expected
	var receipts:=GraveCase.receipts(game)
	var stale:=preload("res://outgoing_hits.gd").hit_world(game,1,e.fallen,e.point,{"damage":1000.0},game.CombatClock.now(),e.old)
	if not check(stale.is_empty() and game.encounter.hp(e.fallen)==e.new_hp,"stale original token rejected after real restart"):return false
	return check(GraveCase.die(game,e.fallen) and not game.encounter.can_reanimate(e.fallen) and GraveCase.receipts(game)==receipts,"restored life can be defeated but cannot duplicate original reward, stats or another corpse")
