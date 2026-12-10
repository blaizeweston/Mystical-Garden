extends SceneTree
const WeaponCase = preload("res://tests/support/weapon_attack_case.gd")
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")

const WeaponActions = preload("res://player_weapon_actions.gd")
const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const PlayerVitals = preload("res://player_vitals.gd")
const Protection = preload("res://player_protection.gd")
const Rules = preload("res://combat_ruleset.gd")
const Improvements = preload("res://expedition_grafts.gd")
const Cards = preload("res://affinity_cards.gd")
const Grafts = preload("res://native_grafts.gd")
const Frost = preload("res://frost_combat.gd")
const Parts = preload("res://weapon_parts.gd")
var game: Node
var player: Dictionary
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL GA01A: ",label)


func item_part(item: String) -> int:
	return int(game.Items.get_item(item).legacy_part)


func stock(item: String, count: int) -> void:
	player.carried_parts[item_part(item)] = count


func floor_at(number: int) -> void:
	ExpeditionCase.set_altar_floor(game, number)
	player.pos = game.battlefield.graft


func action(id: String, item: String) -> String:
	return Improvements.request(Improvements.owner_details(player, game.participation.floor()),id,item)


func receipts() -> Array:
	return Improvements.owner_details(player, game.participation.floor()).copies


func buy(number: int, id: String, item: String) -> void:
	floor_at(number)
	var before: int = player.carried_parts[item_part(item)]
	var count: int = receipts().size()
	game.send_garden_action(action(id,item))
	check(receipts().size()==count+1 and player.carried_parts[item_part(item)]==before-1,
		"buy %s consumes one chosen trophy, once (%s)" % [id,game.status])


func start_expedition() -> void:
	player = game.players[1]
	player.pos = game.stage.gate_position()
	check(game.at_weapon_gate(player),"fixture traveler can reach the awakened Gate")
	game.send_garden_action("depart")
	player = game.players[1]
	check(ExpeditionCase.is_wild(player) and Improvements.active_ledger(player) != null,"actual Gate departure creates a fresh graft ledger (%s)" % game.status)
	game.battlefield = preload("res://battlefield.gd").new()
	game.battlefield.configure(0,1,0)
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	game.tactics.boss_kind=-1


func arena() -> void:
	game.tactics.winding_up = false
	game.enemy_mutations = 0
	game.enemy_kind = 0
	game.encounter.set_hp(-1, 4000)
	game.tactics.position = Vector3(0,0,-1.15)
	game.encounter.clear_scouts()
	for point: Vector3 in [Vector3(1.65,0,-1.65),Vector3(-1.7,0,-1.55),Vector3(0.0,0,-3.05)]:
		var scout: Dictionary = game.make_scout(0,point,game.encounter.scout_count()+1)
		scout.hp = 3000
		game.encounter.register_scout(scout)
	player.pos = Vector3.ZERO
	player.facing = Vector3.FORWARD
	player.mouse_aim = false
	player.secondary = game.Items.get_item("plant_part_plant_frostbell").legacy_part
	game.effect_timeline.clear_native()
	game.tactics.memory.clear()
	game.enemy_traits.clear()


func strike(at: int) -> void:
	player[WeaponActions.STATE] = player[WeaponActions.STATE].with_ready_at(0)
	player.pos = Vector3.ZERO
	game.tactics.position = Vector3(0,0,-1.15)
	WeaponCase.start(game,1,player.pos)
	WeaponCase.advance(game,at)


func events_for(kind: String) -> Array:
	return game.effect_timeline.native_records().filter(func(event): return event.get("visual",event.kind)==kind and event.has("graft_source"))


func altar_discovery() -> void:
	game.garden_action(1,"abandon_run")
	start_expedition()
	player.carried_parts.fill(0)
	floor_at(8)
	game.send_garden_action("graft")
	var panel: Control = UIFixture.control(game,"graft_view")
	var offered_adaptations := func(): return panel.data.options.filter(func(row): return row.unique)
	check(offered_adaptations.call().is_empty() and panel.choice_buttons.is_empty() and panel.confirm.disabled,
		"an empty pack reveals no monster-specific recipes in the host offer or the Altar")
	check(panel.details.find_children("*","Label",true,false).any(func(label): return label.is_visible_in_tree() and "reveal its adaptation" in label.text),
		"the empty Altar explains how to reveal a recipe")
	stock("monster_23",1)
	game.send_garden_action("graft")
	var revealed: Array = offered_adaptations.call()
	check(revealed.size()==1 and revealed[0].id=="bloom_corona" and panel.choice_buttons.keys()==["bloom_corona"] and panel.data.materials.is_empty(),
		"one boss trophy reveals its matching adaptation and cannot pay for a reinforcement")
	for recipe: Dictionary in Improvements.ADAPTATIONS.values():
		stock(recipe.item,2)
	game.send_garden_action("graft")
	var rows: Array = offered_adaptations.call()
	var source_matches := func(row: Dictionary) -> bool:
		var kind: int = Parts.DEFINITIONS[item_part(row.material.id)].monster
		return panel.choice_buttons.has(row.id) and row.material.carried==2 and row.material.source==game.Enemies.get_kind(kind).name
	check(rows.size()==Improvements.ADAPTATIONS.size() and rows.all(source_matches),
		"all carried recipes expose a button, stock, and the current source species")
	var list := panel.choices.get_parent() as ScrollContainer
	var last_id: String = rows.back().id
	var last: Button = panel.choice_buttons[last_id]
	var original_size := root.size
	for window_size: Vector2i in [Vector2i(1100,720),Vector2i(800,600)]:
		root.size = window_size
		for _i in 3: await process_frame
		panel.choice_buttons.strike.grab_focus()
		last.grab_focus()
		for _i in 3: await process_frame
		check(list.scroll_vertical>0 and last.has_focus() and list.get_global_rect().encloses(last.get_global_rect()),
			"keyboard focus scrolls the last discovered graft fully into view at %s (offset %d, focused %s, list %s, button %s)" %
			[window_size,list.scroll_vertical,last.has_focus(),list.get_global_rect(),last.get_global_rect()])
	root.size = original_size
	panel.choice_buttons.bloom_corona.pressed.emit()
	panel.confirm.pressed.emit()
	check(receipts().size()==1 and receipts()[0].id=="bloom_corona" and receipts()[0].item=="monster_23" and player.carried_parts[item_part("monster_23")]==1,
		"the actual Altar button buys only the selected boss graft for one matching trophy")
	floor_at(16)
	game.send_garden_action("graft")
	check(panel.selected=="bloom_corona" and panel.confirm.disabled and "after graft" not in panel.stock.text,
		"an owned unique remains inspectable and shows no possible second debit")
	stock("monster_23",0)
	game.send_garden_action("graft")
	check(panel.choice_buttons.has("bloom_corona") and panel.confirm.disabled,
		"a purchased recipe stays visible after the trophy is gone")
	game.ui.close_panels()


func purchases() -> void:
	var rng: int = game.rng.state
	var knowledge: int = game.progress.knowledge
	var discovery: Array = game.progress.monster_crafts.duplicate()
	var wallet: int = game.run_wallet(player)
	stock("monster_0", 4)
	stock("monster_14", 2)
	stock("monster_23", 1)
	floor_at(8)
	game.show_graft_menu(1)
	var panel: Control = UIFixture.control(game,"graft_view")
	check(panel.choice_buttons.has("strike") and panel.choice_buttons.has("silken_link") and panel.confirm.disabled,
		"affinity shrine shows both groups and waits for an explicit selection")
	if not panel.choice_buttons.has("reach"): return
	panel.choice_buttons.reach.pressed.emit()
	check(panel.details.find_child("ExtendedReachMark",true,false)!=null and panel.selected_option().comparison[0].label=="Reach",
		"Extended Reach uses its own thorn emblem and the projected range comparison")
	panel.choice_buttons.silken_link.pressed.emit()
	check(not panel.materials.visible and "Thornweft Mycelium" in panel.cost.text and not panel.confirm.disabled,
		"an adaptation shows its required trophy without a redundant picker")
	panel.choice_buttons.strike.pressed.emit()
	check(panel.confirm.disabled and panel.cost.text=="1 ordinary trophy",
		"a reinforcement requires an explicit trophy choice")
	panel.trophy = "monster_0"
	panel.show_selection()
	check(not panel.confirm.disabled and Parts.part_name(item_part("monster_0")) in panel.cost.text and "3 after graft" in panel.stock.text,
		"the preview names the exact trophy and projected remaining stock before confirming")
	game.ui.close_panels()
	check(receipts().is_empty() and player.carried_parts[item_part("monster_0")]==4,
		"browsing and closing consume no stock or opportunity")
	game.send_garden_action("graft_install_%d" % item_part("monster_14"))
	check(receipts().is_empty() and player.carried_parts[item_part("monster_14")]==2,
		"historical fourth-slot command cannot install in affinity combat")
	var mismatched := Improvements.owner_details(player, game.participation.floor())
	mismatched.revision += 1
	var wrong_revision := Improvements.request(mismatched,"strike","monster_0")
	mismatched.run = "invalid"
	var wrong_run := Improvements.request(mismatched,"strike","monster_0")
	var refused_requests := [action("strike","monster_23"),action("silken_link","monster_0"),
		action("nameless","monster_23"),action("reach","monster_2"),Improvements.COMMAND+"{",wrong_revision,wrong_run]
	for refused in refused_requests:
		game.send_garden_action(refused)
		check(receipts().is_empty() and player.carried_parts[item_part("monster_0")]==4
			and player.carried_parts[item_part("monster_23")]==1,"invalid cost, scope, or unavailable option preserves the opportunity")
	var starting_ledger := Improvements.active_ledger(player)
	var request := action("strike","monster_0")
	game.send_garden_action(request)
	for retry in [request,action("silken_link","monster_14")]:
		game.send_garden_action(retry)
	check(player.carried_parts[item_part("monster_0")]==3 and player.carried_parts[item_part("monster_14")]==2
		and receipts().size()==1 and "already used" in game.status,
		"duplicate requests and a different second purchase at the same altar charge nothing")
	var ledger := Improvements.active_ledger(player)
	check(ledger != starting_ledger and starting_ledger.details(8).copies.is_empty(),
		"the host replaces the immutable ledger only on a confirmed purchase")
	var projected := ledger.details(8)
	projected.copies[0].item = "tampered"
	projected.copies.clear()
	var resolved := ledger.resolution()
	resolved.bonuses.damage = 1000
	check(receipts()[0].item == "monster_0" and int(ledger.resolution().bonuses.damage) == 3,
		"receipt and bonus projections cannot mutate the authoritative ledger")
	floor_at(16)
	game.send_garden_action(request)
	check("expired" in game.status and player.carried_parts[item_part("monster_0")]==3,"requests from a previous floor are stale")
	buy(16,"silken_link","monster_14")
	floor_at(24)
	game.send_garden_action(action("silken_link","monster_14"))
	check("Already acquired" in game.status and player.carried_parts[item_part("monster_14")]==1,"a Unique cannot be purchased again at another altar")
	stock("monster_18",1)
	stock("monster_19",1)
	stock("monster_17",1)
	stock("monster_15",1)
	buy(24,"prismatic_echo","monster_18")
	buy(32,"chorus_pulse","monster_19")
	buy(40,"cinder_field","monster_17")
	buy(48,"funeral_charges","monster_15")
	floor_at(53)
	game.show_graft_menu(1)
	panel.choice_buttons.strike.pressed.emit()
	panel.trophy = "monster_0"
	panel.show_selection()
	check(not panel.confirm.disabled and "2 after graft" in panel.stock.text,"the seventh offer is payable and previews the exact debit")
	panel.confirm.pressed.emit()
	check(receipts().size()==7 and player.carried_parts[item_part("monster_0")]==2,
		"a seventh graft is acquired through the same altar button")
	buy(55,"strike","monster_0")
	check(game.progress.knowledge==knowledge and game.progress.monster_crafts==discovery
		and game.rng.state==rng and game.run_wallet(player)==wallet and not player.has("graft_part"),
		"purchases grant no permanent discovery, change no Essence, take no RNG and use no installed slot")
	check(receipts().size()==8 and Improvements.active_ledger(player).resolution().adaptations.size()==5,
		"earlier adaptations stay active after later purchases")
	game.ui.close_panels()


func simultaneous_effects() -> void:
	arena()
	var first := Time.get_ticks_msec()+650
	for index in 11:
		var now := first+index*280
		strike(now)
		game.effect_timeline.advance_native(game.native_effects_world,now+250)
	check(int(Grafts.counters(player,"monster:glasscap").get("echo_charge",0))==2
		and int(Grafts.counters(player,"monster:root_choir").get("chorus_contacts",0))==3,
		"real basic attacks maintain independent third-contact and fourth-contact counters")
	game.effect_timeline.clear_native()
	for index in 24:
		game.Traits.queue_hit(game,player,0,{"damage":1.0},first,18000,false)
	var cinder: int = Grafts.counters(player,"monster:ashen_hart").ready_at
	var link: int = Grafts.counters(player,"monster:spore_widow").ready_at
	strike(first+4400)
	check(game.effect_timeline.native_count()==24 and Grafts.counters(player,"monster:glasscap").echo_charge==3
		and Grafts.counters(player,"monster:root_choir").chorus_contacts==4
		and Grafts.counters(player,"monster:ashen_hart").ready_at==cinder
		and Grafts.counters(player,"monster:spore_widow").ready_at==link,"full shared capacity retains all four ready responses")
	game.effect_timeline.clear_native()
	var now := first+4700
	strike(now)
	var hit_id := -1
	for effect in ["link","echo","chorus","cinder"]:
		var records := events_for(effect)
		check(records.size()==1 and records[0].owner==1,"%s schedules once from the same real basic contact" % effect)
		if not records.is_empty():
			if effect=="chorus":
				check(records[0].stats.affinity_hp==10,"Chorus captures the fixed 10 HP pulse")
			if hit_id < 0:
				hit_id = records[0].graft_source.attack
			check(records[0].graft_source.attack==hit_id,"%s retains its source and attack identity" % effect)
	var nearby: Dictionary = game.encounter.scout(0)
	var before: int = game.encounter.hp_for(nearby)
	var point: Vector3 = nearby.pos
	game.effect_timeline.advance_native(game.native_effects_world,now+280)
	for shape in ["link","echo","chorus"]:
		check(game.combat_events.any(func(row):return row.kind=="proc" and row.shape==shape and row.get("form")=="adaptation"),"resolved adaptation keeps its presentation source: "+shape)
	check(game.encounter.hp_for(nearby)<before and nearby.pos==point and Frost.state(nearby,now+280).is_empty(),
		"delayed damage reaches the secondary target without movement or a second Form trigger")
	check(events_for("link").is_empty() and events_for("echo").is_empty() and events_for("chorus").is_empty()
		and Grafts.counters(player,"monster:glasscap").echo_charge==0
		and Grafts.counters(player,"monster:root_choir").chorus_contacts==0,
		"resolving the three independent secondaries creates neither another hit nor new counters")


func lifecycle() -> void:
	var ledger := Improvements.active_ledger(player)
	game.add_player(8)
	var ally: Dictionary = game.players[8]
	ExpeditionCase.set_membership(game, ally, true)
	ally.pos = player.pos
	game.Life.down(game,1,player)
	check(game.Life.revive(game,8,1) and Improvements.active_ledger(player)==ledger and not player.has(Grafts.STATE),
		"revival keeps purchases and clears transient adaptation state")
	ExpeditionCase.remove_actor(game, 8)
	game.reset_encounter()
	check(Improvements.active_ledger(player)==ledger,"a new terrain encounter preserves all acquired improvements")
	var remainder: Array = player.carried_parts.duplicate()
	var card_receipts: Array[Dictionary] = [
		{"id":"ordinary_weapon_damage", "rarity":"Common", "amount":1, "acquisition_id":1, "floor":3}
	]
	var card_ledger := Cards.Ledger.new(card_receipts, {}, 3)
	player[Cards.STATE] = card_ledger
	var run_wallet = game.ExpeditionWallet.Wallet.new(16, 2)
	player[game.ExpeditionWallet.STATE] = run_wallet
	game.checkpoint_ready[1] = 3
	var wallet: int = game.run_wallet(player)
	game.set_meta(&"guarded_gameplay_test_fault",func(phase, _path): return ERR_FILE_CANT_WRITE if phase=="stage" else OK)
	var queued_attack := WeaponCase.schedule(game,1,player.pos,{"damage":1.0,"targets":1,"reach":2.0,"pattern":"single","knockback":-.35},Time.get_ticks_msec(),"blade",500)
	var rolled_back: bool = not game.expedition_transitions.finish_failed()
	game.remove_meta(&"guarded_gameplay_test_fault")
	check(rolled_back and ExpeditionCase.is_wild(player) and Improvements.active_ledger(player)==ledger and player.carried_parts==remainder,
		"a confirmed guarded rollback preserves the whole graft ledger and carry")
	check(rolled_back and Cards.ledger(player)==card_ledger and card_ledger.copies()==card_receipts
		and card_ledger.completed_floor()==3 and game.wallet_for(player)==run_wallet and game.run_wallet(player)==wallet
		and game.checkpoint_ready.get(1)==3,"guarded rollback restores card ownership, wallet and Gate readiness together")
	check(rolled_back and game.weapon_attacks.inspect(queued_attack).get("queue_id",0)==queued_attack,
		"confirmed guarded rollback restores the same pending weapon record")
	game.expedition_transitions.finish_failed()
	check(game.weapon_attacks.is_empty(),"committed expedition departure clears the private weapon queue")
	check(not player.has(Improvements.STATE) and not player.has(Grafts.STATE)
		and not player.has(Cards.STATE) and game.run_wallet(player)==0 and game.wallet_for(player).earned_sparks()==0
		and game.wallet_for(player).spent_essence()==0,"actual wipe clears both ledgers, counters and wallet")
	start_expedition()
	check(Improvements.run_identity(player) != ledger.identity() and receipts().is_empty(),
		"fresh expedition starts with a different identity and no acquisitions")


func reinforcements() -> void:
	stock("monster_0",10)
	var basic: Dictionary = game.weapon_stats(player)
	var damage := float(basic.damage)
	var reach := float(basic.reach)
	player[PlayerVitals.STATE] = player[PlayerVitals.STATE].with_hp(55)
	var health: int = game.Life.maximum(game,player)
	buy(8,"health","monster_0")
	check(player[PlayerVitals.STATE].max_hp()==health+5 and player[PlayerVitals.STATE].hp()==55,"Max HP purchase leaves current HP unchanged")
	buy(16,"reach","monster_0")
	buy(24,"cooldown","monster_0")
	buy(32,"strike","monster_0")
	var ordinary: Dictionary = game.weapon_stats(player)
	var true_class: int = game.Skills.Balance.cooldown(ordinary.affinity_build.class_skills[0].native_skill,ordinary)
	check(is_equal_approx(ordinary.damage,damage) and is_equal_approx(ordinary.reach,reach)
		and true_class==game.Skills.Balance.cooldown(basic.affinity_build.class_skills[0].native_skill,basic)-250,
		"reach/damage are absent from native class stats, with only the authored cooldown change")
	arena()
	player[WeaponActions.STATE] = player[WeaponActions.STATE].with_ready_at(0)
	WeaponCase.start(game,1,player.pos)
	var attack: Dictionary = game.weapon_attacks.views().back()
	check(is_equal_approx(float(attack.stats.reach),reach+.2) and is_equal_approx(float(attack.stats.damage),damage+.3),
		"ordinary melee uses exactly the purchased reach and damage")
	game.garden_action(1,"abandon_run")
	check(not ExpeditionCase.is_wild(player) and not player.has(Improvements.STATE),"official abandonment clears acquired improvements")
	start_expedition()
	stock("monster_0",10)
	for floor_number in [8,16,24,32]:
		buy(floor_number,"strike","monster_0")
	floor_at(40)
	var remaining: int = player.carried_parts[item_part("monster_0")]
	game.send_garden_action(action("strike","monster_0"))
	check("effective limit" in game.status and player.carried_parts[item_part("monster_0")]==remaining
		and not Improvements.owner_details(player, game.participation.floor()).used,"a fully capped reinforcement spends neither trophy nor altar")
	buy(40,"health","monster_0")


func rootlet() -> void:
	game.garden_action(1,"abandon_run")
	start_expedition()
	stock("monster_16",1)
	buy(8,"rootlet_attraction","monster_16")
	player.pos=Vector3.ZERO
	game.encounter.set_hp(-1, 0)
	game.encounter.clear_scouts()
	var ours := {"position":[2.0,0,0],"owner":1}
	var someone_elses := {"position":[2.0,0,0],"owner":8}
	game.wild_item_drops = [ours,someone_elses]
	game.attract_loot(.1)
	check(float(ours.position[0])<2.0 and float(someone_elses.position[0])==2.0,
		"Grasping Rootlet draws real eligible loot and preserves private ownership")
	game.wild_item_drops.clear()


func captured_hit(target: int, stats: Dictionary, at: int) -> void:
	var hit := preload("res://outgoing_hits.gd").hit_world(game, 1, target, player.pos, stats, at)
	check(int(hit.get("applied_hp", 0)) > 0, "captured basic damages the intended target")


func botanical_adaptations() -> void:
	game.garden_action(1, "abandon_run")
	start_expedition()
	stock("monster_11", 1)
	stock("monster_5", 1)
	buy(8, "coil_snare", "monster_11")
	buy(16, "fern_ward", "monster_5")
	arena()
	var first := Time.get_ticks_msec() + 650
	strike(first)
	strike(first + 300)
	check(game.tactics.rooted_until <= first + 300, "Coil Snare waits for the third hit")
	strike(first + 600)
	var root_until: int = game.tactics.rooted_until
	check(root_until == first + 1400 and int(Grafts.counters(player, "monster:hollowback").ready_at) == first + 4600,
		"the third real hit roots its enemy for 0.8 s and starts the 4 s cooldown")
	strike(first + 900)
	check(game.tactics.rooted_until == root_until and Grafts.counters(player, "monster:hollowback").contacts == 0,
		"hits during the cooldown neither build nor refresh the root")

	var next := root_until + 3300
	var volley: Dictionary = game.weapon_attack_world.capture_attack(1, next)
	captured_hit(0, volley, next)
	captured_hit(0, volley, next + 1)
	var streak := Grafts.counters(player, "monster:hollowback")
	check(streak.contacts == 1 and streak.spawn == game.encounter.spawn_identity(0),
		"two damaging contacts from the same volley count once for that enemy")
	captured_hit(1, volley, next + 2)
	captured_hit(0, volley, next + 3)
	check(streak.contacts == 1 and streak.spawn == game.encounter.spawn_identity(1),
		"a second victim starts its own streak and a replay on the first cannot steal it")
	captured_hit(0, game.weapon_attack_world.capture_attack(1, next + 100), next + 100)
	captured_hit(0, game.weapon_attack_world.capture_attack(1, next + 200), next + 200)
	check(streak.contacts == 2 and int(game.encounter.scout(0).rooted_until) <= next + 200,
		"returning to the first enemy requires three new contacts")
	captured_hit(0, game.weapon_attack_world.capture_attack(1, next + 300), next + 300)
	check(int(game.encounter.scout(0).rooted_until) == next + 1100 and int(game.encounter.scout(1).rooted_until) <= next + 300,
		"only the surviving scout that received three consecutive attacks is rooted")

	var kill := next + 400
	player[Protection.STATE] = Protection.State.new()
	game.encounter.scout(1).summoned = true
	game.encounter.set_hp(1, 1)
	captured_hit(1, game.weapon_attack_world.capture_attack(1, kill), kill)
	check(game.encounter.hp(1) == 0 and player[Protection.STATE].charge_count() == 0
		and not Grafts.counters(player, "monster:willow").has("ready_at"),
		"a slain summoned enemy grants no Ward and consumes no graft cooldown")
	var existing := Protection.State.new().grant(kill + 450, 2, kill, game.participation.epoch())
	player[Protection.STATE] = existing
	game.encounter.set_hp(2, 1)
	captured_hit(2, game.weapon_attack_world.capture_attack(1, kill + 100), kill + 100)
	check(game.encounter.hp(2) == 0 and player[Protection.STATE] == existing
		and not Grafts.counters(player, "monster:willow").has("ready_at"),
		"a kill while warded preserves the existing charges and duration without spending the graft cooldown")
	game.encounter.set_hp(-1, 1)
	kill += 500
	strike(kill)
	var ward: Protection.State = player[Protection.STATE]
	check(game.enemy_health() == 0 and ward.charge_count() == 1 and ward.guard_until_ms() == kill + 2000,
		"a native basic kill grants exactly one two-second Ward")
	check(not ward.allows_block(player.pos, Vector3.INF, kill + 2000)
		and int(Grafts.counters(player, "monster:willow").ready_at) == kill + 6000,
		"the Ward expires and the graft owns a six-second cooldown")
	game.encounter.set_hp(0, 1)
	captured_hit(0, game.weapon_attack_world.capture_attack(1, kill + 2100), kill + 2100)
	check(game.encounter.hp(0) == 0 and player[Protection.STATE].guard_until_ms() == kill + 2000
		and int(Grafts.counters(player, "monster:willow").ready_at) == kill + 6000,
		"an eligible kill after Ward expiry cannot refresh it during the six-second cooldown")


func roster_graft(id: String) -> int:
	game.garden_action(1, "abandon_run")
	start_expedition()
	var item: String = Improvements.ADAPTATIONS[id].item
	stock(item, 1)
	buy(8, id, item)
	arena()
	return Time.get_ticks_msec() + 2000


func roster_hit(target: int, now: int) -> Dictionary:
	var stats: Dictionary = game.weapon_attack_world.capture_attack(1, now)
	# Hold the weapon roll/displacement constant to isolate the bought augment.
	stats.damage = 1.0
	stats.preview_roll_delta = 0
	stats.knockback = -.35
	stats.windup_damage = 0
	stats.stagger = 0
	stats.erase("pull")
	return preload("res://outgoing_hits.gd").hit_world(game, 1, target, player.pos, stats, now)


func earn_bramble_hook() -> int:
	game.garden_action(1,"abandon_run")
	start_expedition()
	arena()
	var now := Time.get_ticks_msec() + 2000
	var part := Parts.monster_part(0)
	check(player.carried_parts[part] == 0, "a fresh traveler starts without a Brambleknot Hook")
	var balance: Dictionary = game.Director.config()
	var chance: float = balance.trophy_chance
	var cap: float = balance.trophy_cap
	balance.trophy_chance = 1.0
	balance.trophy_cap = 1.0
	game.encounter.set_hp(0, 1)
	roster_hit(0, now)
	balance.trophy_chance = chance
	balance.trophy_cap = cap
	check(game.encounter.hp(0) == 0 and game.flush_kill_rewards(), "settle a real Brambleknot kill")
	var drops: Array = game.inventory_floor_snapshot(player).filter(func(drop): return drop.item == "monster_0")
	if drops.size() != 1:
		check(false, "the confirmed kill creates one personal Brambleknot Hook to pick up")
		return now
	player.pos = game.enemy_position(0)
	game.pickup_inventory_drop(1, player, drops[0].id)
	check(player.carried_parts[part] == 1 and game.inventory_floor_snapshot(player).is_empty(), "pick up the earned hook exactly once")
	floor_at(8)
	game.send_garden_action("graft")
	var panel: Control = UIFixture.control(game, "graft_view")
	if not panel.choice_buttons.has("bramble_hook"):
		check(false, "the earned hook reveals its adaptation at the next altar")
		return now
	panel.choice_buttons.bramble_hook.pressed.emit()
	panel.confirm.pressed.emit()
	check(player.carried_parts[part] == 0 and receipts().size() == 1 and receipts()[0].id == "bramble_hook",
		"the altar exchanges the recovered trophy for one active Bramble Hook")
	game.ui.close_panels()
	arena()
	return now + 5000


func roster_strikes() -> void:
	var now := earn_bramble_hook()
	game.tactics.position = Vector3(0,0,-2.4)
	roster_hit(-1, now)
	check(is_equal_approx(game.tactics.position.z, -1.6), "Bramble Hook physically draws the target 0.8 m")
	roster_hit(-1, now + 500)
	check(is_equal_approx(game.tactics.position.z, -1.6), "Bramble Hook waits through its cooldown")
	now = roster_graft("lantern_draw")
	game.tactics.position = Vector3(0,0,-2.7)
	roster_hit(-1, now)
	check(is_equal_approx(game.tactics.position.z, -2.7), "Lantern Draw ignores targets inside 3 m")
	game.tactics.position = Vector3(0,0,-4)
	roster_hit(-1, now + 1)
	check(is_equal_approx(game.tactics.position.z, -2.2), "Lantern Draw draws a distant target 1.8 m")

	now = roster_graft("timber_impact")
	roster_hit(0, now)
	check(game.encounter.scout(0).pos.distance_to(Vector3(1.65,0,-1.65)) > .85
		and game.encounter.scout(0).stagger_until == now + 240, "Timber Blow displaces the target and extends its real stagger")

	now = roster_graft("wicker_punish")
	var normal: int = roster_hit(-1, now).applied_hp
	game.tactics.winding_up = true
	check(roster_hit(-1, now+1).applied_hp == normal+4, "Wicker Riposte adds 4 damage to a winding target")
	now = roster_graft("sprout_lunge")
	game.encounter.set_hp(0, int(game.encounter.scout(0).max_hp))
	var opening: int = roster_hit(0, now).applied_hp
	check(opening == int(roster_hit(0, now+1).applied_hp)+3, "Stalkling Sprout adds 3 damage to the opening hit only")
	now = roster_graft("orchard_anchor")
	player.still_point = player.pos
	player.still_since = now
	normal = roster_hit(-1, now+999).applied_hp
	check(roster_hit(-1, now+1000).applied_hp == normal+5, "Orchard Stance adds 5 damage only after a full second standing still")
	player.pos += Vector3.RIGHT
	check(roster_hit(-1, now+1001).applied_hp == normal, "movement breaks the stance before the next timeline update")


func roster_control_and_sustain() -> void:
	var now := roster_graft("mire_hold")
	roster_hit(0, now)
	check(int(game.encounter.scout(0).rooted_until) <= now, "Clinging Mould ignores a distant basic hit")
	roster_hit(-1, now+1)
	check(game.tactics.rooted_until == now+601, "Clinging Mould roots its surviving close target for 0.6 s")

	now = roster_graft("spindle_bind")
	roster_hit(-1, now)
	check(game.encounter.scout(0).rooted_until == now+1200 and game.tactics.rooted_until <= now,
		"Spindle Bind roots the closest other visible enemy for 1.2 s")

	now = roster_graft("pollen_mend")
	game.add_player(8)
	var ally: Dictionary = game.players[8]
	ExpeditionCase.set_membership(game, ally, true)
	ally.pos = player.pos + Vector3.RIGHT
	ally[PlayerVitals.STATE] = ally[PlayerVitals.STATE].with_hp(15)
	var before: float = PlayerVitals.current_hp(ally)
	for index in 2: roster_hit(-1, now+index)
	check(PlayerVitals.current_hp(ally)==before, "Sheltering Pollen waits for three hits")
	roster_hit(-1, now+2)
	check(PlayerVitals.current_hp(ally)==before+4, "Sheltering Pollen heals the most wounded visible traveler")
	ExpeditionCase.remove_actor(game, 8)
	player[PlayerVitals.STATE] = player[PlayerVitals.STATE].with_hp(15)
	for index in 3: roster_hit(-1, now+3+index)
	check(PlayerVitals.current_hp(player)==19, "a lone wounded traveler receives their own Sheltering Pollen")

	now = roster_graft("blight_patch")
	roster_hit(-1, now)
	var hp: int = game.encounter.hp(-1)
	game.effect_timeline.advance_native(game.native_effects_world, now)
	game.effect_timeline.advance_native(game.native_effects_world, now+1000)
	check(game.encounter.hp(-1)==hp-8, "two Blightbed field pulses deal 4 HP each")
	now = roster_graft("drowned_spring")
	player[PlayerVitals.STATE] = player[PlayerVitals.STATE].with_hp(10)
	var conditions = preload("res://player_hit_conditions.gd")
	player[conditions.STATE] = player[conditions.STATE].with_slow_until(now + 2000)
	game.encounter.scout(0).summoned = true
	game.encounter.set_hp(0, 1)
	roster_hit(0, now)
	check(game.effect_timeline.native_count(true)==0, "a summoned kill spends no Pearl Spring cooldown")
	game.encounter.set_hp(-1, 1)
	roster_hit(-1, now+1)
	game.effect_timeline.advance_native(game.native_effects_world, now+1)
	check(PlayerVitals.current_hp(player)>=13 and PlayerVitals.current_hp(player)<=15 and not player[conditions.STATE].slow_active(now+1),
		"an eligible kill opens Pearl Spring and its first pulse heals and cleanses the traveler inside")


func roster_bursts() -> void:
	var now := roster_graft("afterbloom")
	roster_hit(-1, now)
	check(game.effect_timeline.native_count(true)==0, "Afterbloom waits for its second contact")
	roster_hit(-1, now+1)
	var hp: int = game.encounter.hp(-1)
	game.effect_timeline.advance_native(game.native_effects_world, now+400)
	check(game.encounter.hp(-1)==hp, "the Afterbloom spore does not strike early")
	game.effect_timeline.advance_native(game.native_effects_world, now+401)
	check(game.encounter.hp(-1)==hp-5 and game.combat_events.any(func(event):
		return event.shape=="afterbloom" and event.get("pattern")=="echo" and event.get("form")=="adaptation"),
		"Afterbloom deals 5 HP to the original target with its named spore echo")
	roster_hit(0, now+405)
	roster_hit(0, now+406)
	game.encounter.despawn(0)
	var replacement: Dictionary = game.make_scout(0, Vector3(1.65,0,-1.65), 1)
	replacement.hp = 80
	game.encounter.register_scout(replacement, 0)
	game.effect_timeline.advance_native(game.native_effects_world, now+806)
	check(game.encounter.hp(0)==80, "a fresh spawn in the same scout slot cannot inherit the spore hit")
	roster_hit(-1, now+807)
	roster_hit(-1, now+808)
	var ledger := Improvements.active_ledger(player)
	player[Improvements.STATE] = Improvements.Ledger.new(ledger.identity()+1)
	hp = game.encounter.hp(-1)
	game.effect_timeline.advance_native(game.native_effects_world, now+1208)
	check(game.encounter.hp(-1)==hp and game.effect_timeline.native_count(true)==0,
		"a stale graft effect cannot act in a different expedition even within the same life")
	player[Improvements.STATE] = ledger

	now = roster_graft("shell_ring")
	game.encounter.scout(0).pos = Vector3(1,0,0)
	game.encounter.scout(1).pos = Vector3(2.5,0,0)
	for index in 3: roster_hit(-1, now+index)
	game.effect_timeline.advance_native(game.native_effects_world, now+142)
	check(game.encounter.hp(0)==2995 and game.encounter.hp(1)==3000,
		"Shellwhorl strikes other enemies inside the traveler's two-metre ring")
	now = roster_graft("brood_burst")
	game.encounter.set_hp(-1, 1)
	roster_hit(-1, now)
	game.effect_timeline.advance_native(game.native_effects_world, now+200)
	check(game.encounter.hp(0)==2994 and game.encounter.hp(1)==2994 and game.encounter.hp(2)==3000,
		"Broodburst releases only the two nearest visible spores on a kill")

	now = roster_graft("seam_lash")
	roster_hit(-1, now)
	game.effect_timeline.advance_native(game.native_effects_world, now+180)
	check(game.encounter.hp(2)==2994 and game.encounter.hp(0)==3000 and game.encounter.hp(1)==3000,
		"Seam Lash hits only the enemy aligned beyond the direct target")
	now = roster_graft("bloom_corona")
	roster_hit(-1, now)
	hp = game.encounter.hp(-1)
	game.effect_timeline.advance_native(game.native_effects_world, now+350)
	check(game.encounter.hp(0)==2992 and game.encounter.hp(1)==2992 and game.encounter.hp(2)==2992 and game.encounter.hp(-1)==hp,
		"Bloom Corona deals 8 to every other nearby enemy without re-hitting its source target")
	var renderer: Node = game.stage.get_node("CombatEffects")
	var pulses: Array = game.combat_events.filter(func(event): return event.shape == "bloom_corona")
	renderer.sync(pulses, [], "graft-burst-view", player.pos)
	var captions: Array = renderer.feedback.labels.filter(func(label): return label.get("caption") == "Bloom Corona")
	check(pulses.size()==3 and pulses.all(func(event):
		var glyph: MeshInstance3D = renderer.active.get(event.id, {}).get("build_payoff")
		return glyph != null and glyph.get_meta("payoff_kind") == "chorus"),
		"each resolved target receives its own named shader trail")
	check(captions.size()==1 and captions[0].node.text=="Bloom Corona ×3",
		"ordinary burst feedback groups the three actual hits in one caption")


func run() -> void:
	var menu := preload("res://main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.new_game()
	menu.create_character("GA01A Grafting",0,preload("res://character_appearance.gd").DEFAULT)
	var deadline := Time.get_ticks_msec()+6500
	while current_scene==menu and Time.get_ticks_msec()<deadline:
		await process_frame
	if current_scene==menu:
		check(false,"real isolated affinity title")
		quit(1)
		return
	game = current_scene
	game.app_settings.values.garden_cinematics = false
	game.set_process(false)
	game.set_physics_process(false)
	player = game.players[1]
	player.pos = Vector3(0,0,1.5)
	game.act(1,false)
	check(game.heart_awakened(),"ordinary first awakening opens the Gate for this fixture")
	var growth := preload("res://garden_growth_service.gd")
	for event: Dictionary in growth.projection(game,1).get("pending",[]):
		check(growth.acknowledge(game,1,str(event.sequence)),"acknowledge the First Awakening presentation")
	player = game.players[1]
	player.pos=game.stage.gate_position()
	game.send_garden_action("learn_0_64")
	check(game.weapon_stats(game.players[1]).affinity_build.ruleset==Rules.ID and SessionCase.has_guarded_session(game),"guarded affinity session")
	start_expedition()
	purchases()
	simultaneous_effects()
	lifecycle()
	reinforcements()
	rootlet()
	botanical_adaptations()
	roster_strikes()
	roster_control_and_sustain()
	roster_bursts()
	await altar_discovery()
	game.return_to_main_menu()
	await process_frame
	if failures==0:
		print("PASS: GA01A cumulative purchases, shared combat capacity and lifetimes (%d checks)" % checks)
	quit(int(failures>0))
