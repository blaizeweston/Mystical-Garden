extends SceneTree
const Effects = preload("res://enemy_affinity_effects.gd")
const WeaponCase = preload("res://tests/support/weapon_attack_case.gd")
const ClassActions = preload("res://native_class_actions.gd")
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Protection = preload("res://player_protection.gd")

const WeaponActions = preload("res://player_weapon_actions.gd")

const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const IncomingPlayerHit = preload("res://incoming_player_hit.gd")

const PlayerLifecycle = preload("res://player_lifecycle.gd")

const PlayerVitals = preload("res://player_vitals.gd")
const Cooldowns = preload("res://player_cooldowns.gd")

const Rules = preload("res://combat_ruleset.gd")
const Cards = preload("res://affinity_cards.gd")
const Catalog = preload("res://affinity_card_catalog.gd")
const Build = preload("res://affinity_build.gd")
const Events = preload("res://combat_action_events.gd")
const Clock = preload("res://affinity_time.gd")
const Core = preload("res://core_combat.gd")
const Frost = preload("res://frost_combat.gd")
const Aim = preload("res://ability_aim.gd")
const Footprint = preload("res://core_footprint.gd")
const FOCUSES := ["vanguard","bloomcaller","snarekeeper","blood_harvester","lifekeeper"]
const CLASS_CARDS := ["quake_impact","nova_impact","snare_root_time","siphon_impact","chime_ward_time"]
const STARTER_CARDS := ["ordinary_weapon_damage","ordinary_weapon_interval","run_health","run_dodge_recovery"]
const STARTING_WEAPON_CARDS := [
	["bulwark_root_fence","bulwark_thicket_teeth"], ["spore_canopy","stillspore"],
	["bow_briar_pin","bow_snapthorn"], ["lasting_notch","sap_return"], ["far_chime","receding_chime"],
]
var game: Node
var player: Dictionary
var ally: Dictionary
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL EC01: ",label)


func focus(class_id: int) -> void:
	player.frame = class_id
	player.character = game.Character.blank()
	var tree: RefCounted = game.Classes.connected_tree(class_id)
	player.character[tree.profile_key] = tree.state([FOCUSES[class_id]])


func reset(class_id := 0) -> void:
	ExpeditionCase.set_world(game, {"combat_epoch": game.participation.epoch() + (1)})
	ExpeditionCase.set_world(game, {"encounter_number": 1})
	ExpeditionCase.set_world(game, {"destination": game.Campaign.GROVE})
	game.encounter.set_hp(-1, 400)
	game.tactics.position = Vector3(0,0,-1.2)
	game.enemy_mutations = 0
	game.tactics.winding_up = false
	game.tactics.boss_kind = -1
	game.tactics.rooted_until = 0
	game.checkpoint_pending = false
	game.checkpoint_ready.clear()
	game.deepest_milestone = 0
	game.encounter.clear_scouts()
	game.weapon_attacks.clear()
	for records: Array in [game.effect_timeline.native_records(),game.combat_events]:
		records.clear()
	game.monster_rewards = game.MonsterRewards.new()
	game.tactics.memory.clear()
	game.enemy_traits.clear()
	game.battlefield = preload("res://battlefield.gd").new()
	game.battlefield.configure(0,1)
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	game.set_meta(Clock.CLOCK,0.0)
	game.remove_meta(Rules.Thorn.FIELDS)
	Core.reset(game)
	for p: Dictionary in [player,ally]:
		Cards.clear(p)
		p[game.ExpeditionWallet.STATE] = game.ExpeditionWallet.Wallet.new()
		for key in [Rules.Wood.GRANTS,Rules.Spirit.STRIDES,Rules.Vital.SOURCES,
				Rules.Storm.FORM_READY,Rules.Void.FORM_READY,Rules.Wood.FORM_READY,"subclass_follow","warden_block"]:
			p.erase(key)
		p[Cooldowns.STATE] = Cooldowns.Timers.new()
		p[Protection.STATE] = p[Protection.STATE].clear_expedition()
		for key in ["weapon","secondary","catalyst","graft_part","lost_health","cast_until","core_ready_at","core_cast_until","last_offer"]:
			p[key] = 0
		p[WeaponActions.STATE] = p[WeaponActions.STATE].with_ready_at(0)
		p.pos = Vector3.ZERO
		ExpeditionCase.set_membership(game, p, true)
		p[PlayerLifecycle.STATE] = p[PlayerLifecycle.STATE].clear_inactive()
		SessionCase.set_ready(game, p, true)
		p.mouse_aim = false
		p.facing = Vector3.FORWARD
		p[PlayerVitals.STATE] = PlayerVitals.Health.new(80.0,100)
	focus(class_id)
	# This suite constructs Wilds actors directly instead of using admission.
	# Supply the same reward boundary required by a real partial abandonment.
	for p: Dictionary in [player,ally]:
		var peer := ExpeditionCase.Participation.peer_for(p)
		check(game.monster_rewards.begin_expedition(game._kill_reward_identity(peer,p),game.participation.run_id(),p.character.xp,p.character.monsters),
			"synthetic expedition captures its pre-entry reward counters")


func material(family: String) -> int:
	for index: int in range(1, game.Parts.DEFINITIONS.size()):
		if Build.Affinities.for_part(index).get("primary_affinity") == family:
			return index
	return 0


func effect(id: String, rank := 0) -> int:
	var definition: Dictionary = Catalog.DEFINITIONS[id]
	return definition.fixed if definition.policy == "unique" else definition.values[rank]


func card_ledger(target: Dictionary) -> Cards.Ledger:
	var ledger := Cards.ledger(target)
	return Cards.Ledger.new() if ledger == null else ledger


func next_fixture_revision() -> int:
	var revision := int(game.get_meta(Cards.SERIAL, 0)) + 1
	game.set_meta(Cards.SERIAL, revision)
	return revision


func grant_fixture_copy(id: String, rank := 0, target: Dictionary = {}) -> int:
	var recipient := player if target.is_empty() else target
	var definition: Dictionary = Catalog.DEFINITIONS[id]
	var contribution := effect(id,rank)
	var ledger := card_ledger(recipient)
	var copies := ledger.copies()
	copies.append({"id":id,"amount":contribution,
		"rarity":"" if definition.policy == "unique" else Catalog.RARITIES[rank], "floor":game.participation.floor(),
		"acquisition_id":next_fixture_revision()})
	recipient[Cards.STATE] = Cards.Ledger.new(copies, ledger.offer(), ledger.completed_floor())
	return contribution


func fixture_offer(option: Dictionary) -> Dictionary:
	var ledger := card_ledger(player)
	var offer := {"floor":game.participation.floor(), "revision":next_fixture_revision(),
		"rerolls":0, "cards":[option], "closed":false}
	player[Cards.STATE] = Cards.Ledger.new(ledger.copies(), offer, ledger.completed_floor())
	return offer


func checkpoint_view() -> Dictionary:
	return game.checkpoint_card_data(player)[0]


func at_checkpoint(floor_number: int) -> void:
	ExpeditionCase.set_world(game, {"encounter_number": floor_number})
	game.encounter.set_hp(-1, 0)
	game.encounter.clear_scouts()
	game.encounter_rewarded = true
	game.checkpoint_ready.clear()
	game.checkpoint_pending = true
	for p: Dictionary in [player,ally]:
		p.pos = game.battlefield.advance


func action(revision: int, choice: String) -> void:
	game.garden_action(1,game.affinity_checkpoint_action(revision,choice))


func verify_offers() -> void:
	reset()
	for class_id in FOCUSES.size():
		focus(class_id)
		var available := card_ledger(player).eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS)
		var expected: Array = STARTER_CARDS + [CLASS_CARDS[class_id]] + STARTING_WEAPON_CARDS[class_id]
		if class_id == 1: expected.append("echoing_growth")
		check(available.size()==expected.size() and expected.all(func(id):return id in available),
			"level-one class %d with empty slots has real options: %s" % [class_id,available])
	var curve := Catalog.rise(1)
	check(curve==[78.0,18.0,3.0,1.0] and Catalog.rise(1_000)==Catalog.rise(90)
		and Catalog.rise(7)[3]>curve[3],"rarity interpolates and remains available at endless depth")
	var capped_stats: Dictionary = game.weapon_stats(player)
	capped_stats.interval = Cards.STRIKE_MIN_MS
	check("ordinary_weapon_interval" not in card_ledger(player).eligible(capped_stats,game.DODGE_COOLDOWN_MS),
		"an ordinary weapon already at the real interval floor cannot be offered a zero-effect card")
	ExpeditionCase.set_world(game, {"encounter_number": 90})
	var mixed := false
	for seed_value in range(1,16):
		player.upgrade_seed = seed_value
		var drawn := card_ledger(player).roll(player.upgrade_seed, game.participation.floor(), game.weapon_stats(player), game.DODGE_COOLDOWN_MS)
		if drawn.any(func(copy):return copy.rarity!=drawn[0].rarity):
			mixed = true
			break
	check(mixed,"one offer can show different independently rolled rarities")
	at_checkpoint(3)
	game.present_checkpoint_cards(1)
	var original_ledger := Cards.ledger(player)
	var original := original_ledger.offer()
	var first_message: Array = game.checkpoint_card_data(player)
	check(original.cards.size()==3 and game.ui.checkpoint_revision()==original.revision and game.run_wallet(player)==0,
		"three owner options are offered at zero Essence")
	var detached_offer := original_ledger.offer()
	detached_offer.cards[0].amount += 100
	detached_offer.closed = true
	check(original_ledger.offer()==original,"mutating an offer projection cannot alter the active offer")
	game.present_checkpoint_cards(1)
	check(Cards.ledger(player)==original_ledger and original==original_ledger.offer(),
		"opening again preserves identities, rarities and revision")
	var empty_wallet = game.wallet_for(player)
	action(original.revision,"reroll")
	check(Cards.ledger(player)==original_ledger and original==original_ledger.offer() and game.wallet_for(player)==empty_wallet,
		"insufficient currency changes neither the ledger nor the wallet")
	player[game.ExpeditionWallet.STATE] = game.ExpeditionWallet.Wallet.new(48)
	for cost in [2,4,6]:
		var before_ledger := Cards.ledger(player)
		var before := before_ledger.offer()
		var wallet: int = game.run_wallet(player)
		var before_wallet = game.wallet_for(player)
		action(before.revision,"reroll")
		var paid_wallet = game.wallet_for(player)
		var after_ledger := Cards.ledger(player)
		var after := after_ledger.offer()
		check(after_ledger!=before_ledger and before_ledger.offer()==before
			and after.revision>before.revision and game.run_wallet(player)==wallet-cost
			and paid_wallet != before_wallet and paid_wallet.spent_essence() == before_wallet.spent_essence() + cost
			and after.cards.any(func(card): return not before.cards.any(func(old): return old.id==card.id)),
			"paid replacement changes the offer set and debits %d" % cost)
		action(before.revision,"reroll")
		action(before.revision,"0")
		check(Cards.ledger(player)==after_ledger and after==after_ledger.offer()
			and game.run_wallet(player)==wallet-cost and game.wallet_for(player)==paid_wallet and after_ledger.copies().is_empty(),
			"stale selection and reroll cannot replace or mutate the current ledger")
	var final_offer := Cards.ledger(player).offer()
	var offered: Dictionary = final_offer.cards[0]
	var profile: Dictionary = player.character.duplicate(true)
	var rev: int = final_offer.revision
	action(rev,"0")
	var claimed := Cards.ledger(player)
	var receipts := claimed.copies()
	action(rev,"1")
	check(Cards.ledger(player)==claimed and receipts.size()==1 and receipts[0].acquisition_id==rev
		and receipts[0].rarity==offered.rarity and game.run_wallet(player)==0
		and claimed.offer().closed and player.character==profile,
		"selection at zero costs nothing and duplicate selection cannot affect state or profile")
	var detached_receipts := claimed.copies()
	var detached_totals := claimed.totals()
	detached_receipts[0].amount += 100
	detached_totals[offered.id] = 0
	check(claimed.copies()==receipts and claimed.amount(offered.id)==int(offered.amount),
		"mutating receipt and contribution projections cannot alter owned cards")
	at_checkpoint(6)
	game.ui.close_panels()
	game.open_checkpoint_cards(first_message,0,3,false)
	check(not UIFixture.control(game,"checkpoint_menu").visible and Cards.ledger(player)==claimed,
		"delayed offer publication for a passed floor does not reopen it")
	action(rev,"reroll")
	check(Cards.ledger(player)==claimed and not UIFixture.control(game,"checkpoint_menu").visible,
		"a delayed command from the previous floor cannot open the next checkpoint offer")
	var next := checkpoint_view()
	check(next.choices.size()==3 and next.revision>rev and next.reroll_cost==2
		and Cards.ledger(player).copies()==receipts and Cards.ledger(player).completed_floor()==3,
		"new checkpoint resets escalation and preserves the acquired copy and completed floor")
	action(next.revision,"skip")
	check(Cards.ledger(player).copies()==receipts and Cards.ledger(player).offer().closed,
		"skip uses only this checkpoint")
	game.checkpoint_ready.erase(1) # Falling clears gate readiness independently of card ownership.
	action(next.revision,"skip")
	check(Cards.ledger(player).copies()==receipts and Cards.ledger(player).completed_floor()==6
		and game.checkpoint_ready.get(1)==6 and game.run_wallet(player)==0,
		"continuing at a closed offer restores readiness without another purchase or debit")
	reset()
	at_checkpoint(3)
	player[game.ExpeditionWallet.STATE] = game.ExpeditionWallet.Wallet.new(80)
	for _copy in 4:
		grant_fixture_copy("ordinary_weapon_damage")
		grant_fixture_copy("run_health")
	for id in STARTING_WEAPON_CARDS[0]:
		for _copy in int(Catalog.DEFINITIONS[id].limit): grant_fixture_copy(id)
	var braked := checkpoint_view()
	var braked_ledger := Cards.ledger(player)
	var braked_offer := braked_ledger.offer()
	check(braked.choices.size()==3 and braked_ledger.eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS).size()==3,
		"remaining legal pool fits exactly one offer")
	var new_wallet = game.wallet_for(player)
	action(original.revision,"0")
	check(Cards.ledger(player)==braked_ledger and braked_ledger.offer()==braked_offer
		and game.wallet_for(player)==new_wallet and not game.checkpoint_ready.has(1),
		"a selection from a previous expedition cannot claim an offer on the same numbered floor")
	var funded_wallet = game.wallet_for(player)
	action(braked.revision,"reroll")
	check(Cards.ledger(player)==braked_ledger and braked_ledger.offer()==braked_offer and game.wallet_for(player)==funded_wallet,
		"no valid replacement leaves the ledger, wallet and revision intact")

	reset()
	player.weapon = material("fire")
	for index in 3:
		at_checkpoint(3*(index+1))
		var grade := 3 if index==2 else 0
		var option := {"id":"ember_impact","rarity":Catalog.RARITIES[grade],"amount":effect("ember_impact",grade)}
		var offer := fixture_offer(option)
		action(offer.revision,"0")
	var copies := card_ledger(player).copies()
	check(copies.size()==3 and copies[0].amount==2 and copies[1].amount==2 and copies[2].amount==5
		and Cards.amount(player,"ember_impact")==9 and copies[0].acquisition_id!=copies[1].acquisition_id,
		"real acquisition keeps Common + Common + Epic contributions rather than upgrading earlier copies")
	player.weapon = 0
	player.secondary = material("fire")
	var ordinary_fire := source_event("form","fire","weapon_contact",Time.get_ticks_msec())
	check(ordinary_fire.potency()==Build.for_player(player).form.potency_profile.values,
		"same-family Form never inherits a Core-only copy")
	check(Cards.project_owned(player,game.weapon_stats(player),game.DODGE_COOLDOWN_MS)[0].reason=="Equip a Fire Core.",
		"matching the wrong slot leaves Core copies owned and inactive")
	player.weapon = player.secondary
	check(Cards.project_owned(player,game.weapon_stats(player),game.DODGE_COOLDOWN_MS)[0].applied==9,
		"returning to the required slot reactivates all three copies")
	reset()
	for index in 12:
		grant_fixture_copy(STARTER_CARDS[index % STARTER_CARDS.size()])
	at_checkpoint(60)
	var offer_after_twelve := checkpoint_view()
	check(offer_after_twelve.acquired == 12 and not offer_after_twelve.choices.is_empty(),
		"the next checkpoint still offers eligible cards after twelve acquisitions")
	action(offer_after_twelve.revision,"0")
	check(card_ledger(player).count() == 13 and game.checkpoint_ready.get(1) == 60,
		"the host acquires a thirteenth card and readies the Gate")
	var suspend_codec = preload("res://expedition_suspend_codec.gd")
	var saved := suspend_codec.new().encode({"cards":card_ledger(player)})
	var restored := suspend_codec.new().decode(saved)
	check(restored.has("cards") and restored.cards.copies() == card_ledger(player).copies()
		and restored.cards.completed_floor() == 60, "suspending preserves all thirteen card receipts and readiness")
	game.checkpoint_ready[2] = 60
	check(game.expedition_transitions.commit_checkpoint(1,true) and game.participation.floor()==61,
		"the party can travel after acquiring a thirteenth card")
	# A shared clearance survives a partial return, but the returned actor
	# must neither receive its contribution nor retain portable currency.
	game.deepest_milestone = 60
	player[game.ExpeditionWallet.STATE] = game.ExpeditionWallet.Wallet.new(12, 7)
	ally[game.ExpeditionWallet.STATE] = game.ExpeditionWallet.Wallet.new(8, 2)
	var companion_wallet = game.wallet_for(player)
	var companion_balance: int = game.run_wallet(player)
	grant_fixture_copy("run_health", 0, ally)
	var companion_ledger := Cards.ledger(player)
	game.expedition_transitions.abandon(2)
	check(game.wallet_for(ally).spent_essence()==0 and game.wallet_for(ally).earned_sparks()==0
		and game.run_wallet(ally)==0 and not ally.has(Cards.STATE)
		and ExpeditionCase.is_wild(player) and Cards.ledger(player)==companion_ledger and game.wallet_for(player)==companion_wallet
		and game.run_wallet(player)==companion_balance,
		"partial party return zeroes detached wallet while the companion remains")
	at_checkpoint(66)
	check(game.expedition_transitions.commit_checkpoint(1,false) and not player.has(Cards.STATE) and game.run_wallet(player)==0,"extraction clears run ownership and purse")
	reset()
	grant_fixture_copy("run_health")
	player[game.ExpeditionWallet.STATE] = game.ExpeditionWallet.Wallet.new(60)
	check(game.expedition_transitions.finish_failed() and not player.has(Cards.STATE) and game.run_wallet(player)==0,"wipe clears run ownership and purse")


func source_event(scope: String, family: String, channel: String, now: int) -> RefCounted:
	player[{"core":"weapon","form":"secondary","catalyst":"catalyst"}[scope]] = material(family)
	var build := Build.for_player(player)
	var part: Dictionary = build[scope]
	return Events.begin(game,1,scope,part,part.potency_profile.values,[channel],now+15000)


func verify_core() -> void:
	for setup in [["frost","rime_opening"],["fire","ember_impact"],["vital","vital_bloom_time"],
			["thorn","thorn_line_bleed"],["wood","ironbark_time"],["storm","chain_spark_power"],
			["spirit","phantom_stride_time"],["void","gravity_collapse"]]:
		reset()
		var family: String = setup[0]
		var bonus := grant_fixture_copy(setup[1],3)
		var now := Time.get_ticks_msec()
		var event := source_event("core",family,"core_action",now)
		check(setup[1] in card_ledger(player).eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS),"resolved Core offer "+family)
		var baseline: Dictionary = Build.for_player(player).core.potency_profile.values
		var data := {"enemy":-1,"center":game.tactics.position, "origin":player.pos, "point":game.tactics.position,
			"recipients":[1],"start":player.pos,"shapes":[Footprint.area(game.tactics.position,1.0)]}
		match family:
			"frost":
				Frost.bloom_phase(game,{"center":game.tactics.position,"owner":1,"affinity_action":event},"open",2,now)
				check(game.enemy_health()==400-Frost.BLOOM_OPEN_HP-bonus
					and Effects.read(game,-1)[Frost.BRITTLE].stacks.size()==2
					and Effects.read(game,-1)[Frost.BRITTLE].stacks[0].numerator==baseline.max_shatter_hp*1000,"Frost opening improves damage alone")
			"fire":
				event.publish(game,"core_action","test","leader",now,data)
				check(game.enemy_health()==400-baseline.impact_hp-floori((Rules.Fire.APPLICATION_STACKS.core+baseline.stack_bonus)*Rules.Fire.TICK_HP_PER_STACK)-bonus,"Ember Wake impact leaves burn intensity unchanged")
			"vital":
				event.publish(game,"core_action","test","",now,data)
				var vitality: Dictionary = player[Rules.Vital.SOURCES].values()[0]
				check(vitality.until==Rules.Vital.DURATIONS.core+bonus and vitality.regen_per_second==baseline.regen_per_second,"Vital Core extends only grant duration")
			"thorn":
				event.publish(game,"core_action","test","",now,data)
				Clock.advance(game,.91)
				Rules.Thorn.tick(game,Clock.now(game),now+740)
				var field: Dictionary = game.get_meta(Rules.Thorn.FIELDS)[0]
				check(game.enemy_health()==400-floori((baseline.tick_hp+bonus)*.25) and field.slow==baseline.slow
					and field.until==Rules.Thorn.LIFETIME.core,"Thorn Line increases the shared personal cap without altering fields")
			"wood":
				event.publish(game,"core_action","test","",now,data)
				var bark: Dictionary = player[Rules.Wood.GRANTS][0]
				check(bark.until==Rules.Wood.CORE_MS+bonus and bark.admitted==baseline.core_capacity,"Ironbark extends only armor duration")
			"storm":
				event.publish(game,"core_action","test","leader",now,data)
				check(game.enemy_health()==400-baseline.initial-bonus,"Chain Spark uses its improved base damage")
			"spirit":
				event.publish(game,"core_action","test","",now,data)
				check(player[Rules.Spirit.STRIDES]["1/core"].until==Rules.Spirit.STRIDE_MS+bonus
					and player[Rules.Spirit.STRIDES]["1/core"].speed==baseline.speed,"Phantom Step extends stride without speed change")
			"void":
				event.publish(game,"core_action","collapse","",now,data)
				check(game.enemy_health()==400-baseline.collapse-bonus and game.tactics.position==data.center,"Gravity Well modifies collapse damage alone")


func verify_dew_shelter() -> void:
	reset()
	var water := material("water")
	player.weapon = water
	player.catalyst = material("fire")
	var baseline: Dictionary = Build.for_player(player).core.potency_profile.values
	ally.pos = Vector3(0,0,-1.3)
	at_checkpoint(3)
	var option := {"id":"dew_shelter","rarity":"","amount":effect("dew_shelter")}
	var offer := fixture_offer(option)
	action(offer.revision,"0")
	check("dew_shelter" not in card_ledger(player).eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS),"claimed Dew Shelter is withheld at later offers")
	var bonus := grant_fixture_copy("dewfall_impact",3)
	game.encounter.set_hp(-1, 400)
	player.pos = Vector3.ZERO
	ally.pos = Vector3(0,0,-1.3)
	var now := Time.get_ticks_msec()
	ally[Conditions.STATE] = ally[Conditions.STATE].with_slow_until(now+5000)
	ally[PlayerVitals.STATE] = ally[PlayerVitals.STATE].refilled()
	game.garden_action(1,Core.request(game,player,Vector2.UP,1.5))
	var cast: Dictionary = game.effect_timeline.core_records().get(1,{})
	if cast.is_empty():
		check(false,"Dewfall starts from a real B request")
		return
	Core.tick(game,cast.armed)
	Clock.advance(game,.40)
	Core.tick(game,int(cast.armed)+400)
	var expiry: int = ally[Protection.STATE].guard_until_ms()
	check(expiry==int(cast.armed)+1600 and ally[Protection.STATE].charge_count()==1 and ally[Conditions.STATE].slow_until_ms()==0 and ally[PlayerVitals.STATE].hp()==ally[PlayerVitals.STATE].max_hp()
		and game.enemy_health()==400-baseline.impact_hp-bonus,"Dewfall grants one 1.2s Ward on a real living ally contact")
	Clock.advance(game,.12)
	Core.tick(game,int(cast.armed)+520)
	check(ally[Protection.STATE].guard_until_ms()==expiry and ally[Protection.STATE].charge_count()==1,"same wave cannot renew or add an ally Ward")
	var recorded: Array = []
	game.set_meta(Events.RECORD,func(entry):recorded.append(entry))
	IncomingPlayerHit.resolve_world(game, 1, PlayerLifecycle.generation(player), int(cast.armed)+520, 1.0, 0, game.tactics.position)
	check(player[Protection.STATE].charge_count()==0 and recorded.is_empty(),"Dew Shelter blocks as a native Ward with no Catalyst response")
	game.remove_meta(Events.RECORD)


func verify_form_and_catalyst() -> void:
	for family in ["fire","wood","storm","void"]:
		reset()
		var cards_by_family := {"fire":"burning_strikes_heat","wood":"splinter_sharpness","storm":"arc_recharge","void":"drawing_pressure"}
		var bonus := grant_fixture_copy(cards_by_family[family],3)
		var now := Time.get_ticks_msec()
		var event := source_event("form",family,"weapon_contact",now)
		var plain: Dictionary = Build.for_player(player).form.potency_profile.values
		var scout: Dictionary = game.make_scout(1,Vector3(0,0,-1.9),0,0)
		scout.hp = 400
		game.encounter.register_scout(scout)
		Events.contact(game,{Events.CONTEXT:event},-1,now,false,game.tactics.position,Vector3.FORWARD)
		match family:
			"fire": check(Rules.Fire.count(Effects.read(game,-1)[Rules.Fire.BURNING])==Rules.Fire.APPLICATION_STACKS.form+plain.stack_bonus+bonus,"Fire Form adds its acquired stack contribution")
			"wood": check(game.enemy_health()==400-plain.impact_hp and game.encounter.hp_for(scout)==400-plain.fragment_hp-bonus,"Wood Form improves only fragment damage")
			"storm": check(player[Rules.Storm.FORM_READY]==Rules.Storm.FORM_INTERVAL-bonus and game.enemy_health()==400-plain.arc,"Storm Form reduces only trigger interval")
			"void": check(game.enemy_health()==400-plain.form_hp-bonus,"Void Form increases compression damage")
	for family in ["fire","water","vital","wood"]:
		reset()
		var cards_by_family := {"fire":"catalyst_ember_heat","water":"catalyst_drench_time",
			"vital":"catalyst_vital_regen","wood":"catalyst_bark_time"}
		var bonus := grant_fixture_copy(cards_by_family[family],3)
		player.catalyst = material(family)
		var plain: Dictionary = Build.for_player(player).catalyst.potency_profile.values
		check(cards_by_family[family] in card_ledger(player).eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS),"working Catalyst mapping eligible for "+family)
		ClassActions.cast_world(game, 1, 1)
		match family:
			"fire": check(Rules.Fire.count(Effects.read(game,-1)[Rules.Fire.BURNING])==Rules.Fire.APPLICATION_STACKS.catalyst+plain.stack_bonus+bonus,"Fire Catalyst adds its source-owned stack contribution")
			"water": check(Effects.read(game,-1)[Rules.Water.DRENCHED].sources.values()[0].until==Rules.Water.DURATION_MS+bonus,"Water Catalyst extends only Drenched")
			"vital": check(player[Rules.Vital.SOURCES].values()[0].regen_per_second==plain.regen_per_second+bonus
				and player[Rules.Vital.SOURCES].values()[0].bonus_hp==plain.bonus_hp,"Vital Catalyst adds regen without adding maximum health")
			"wood": check(player[Rules.Wood.GRANTS][0].until==Rules.Wood.CATALYST_MS+bonus and player[Rules.Wood.GRANTS][0].admitted==plain.catalyst_capacity,"Wood Catalyst extends only existing Bark Armor")


func class_hit(class_id: int, upgraded: bool) -> int:
	reset(class_id)
	if upgraded:
		grant_fixture_copy(CLASS_CARDS[class_id],3)
	ClassActions.cast_world(game, 1, 1)
	return 400-game.enemy_health()


func verify_native() -> void:
	for class_id in [0,1,3]:
		var baseline := class_hit(class_id,false)
		check(baseline>0 and class_hit(class_id,true)==baseline+effect(CLASS_CARDS[class_id],3),
			"real native R for class %d consumes its card damage alone" % class_id)
	reset(2)
	var bonus := grant_fixture_copy("snare_root_time",3)
	var base_skill: Dictionary = Build.for_player(player).class_skills[1].native_skill
	ClassActions.cast_world(game, 1, 1)
	var trap: Dictionary = game.effect_timeline.native_records().front()
	game.tactics.position = trap.position
	var trip: int = trap.next
	game.effect_timeline.advance_native(game.native_effects_world,trip)
	check(game.tactics.rooted_until==trip+int(base_skill.bind)+bonus and game.enemy_health()<400,"real Bramble Snare gains only root duration at contact")
	check(game.combat_events.any(func(event):return event.kind=="proc" and event.shape==base_skill.name and event.get("form","")=="trap_contact"),"a real root publishes its detailed contact cue")
	reset(4)
	bonus = grant_fixture_copy("chime_ward_time",3)
	base_skill = Build.for_player(player).class_skills[1].native_skill
	var earliest := Time.get_ticks_msec()+int(base_skill.duration)+bonus
	ClassActions.cast_world(game, 1, 1)
	check(ally[Protection.STATE].guard_until_ms()>=earliest and ally[Protection.STATE].guard_until_ms()<=Time.get_ticks_msec()+int(base_skill.duration)+bonus
		and ally[Protection.STATE].charge_count()==int(base_skill.charges),"Warding Chime gives longer native Ward with the same charges")
	reset()
	var plain_stats: Dictionary = game.weapon_stats(player)
	var faster := grant_fixture_copy("ordinary_weapon_interval",3)
	var hit_gain := grant_fixture_copy("ordinary_weapon_damage",3)
	var before := Time.get_ticks_msec()
	WeaponCase.start(game,1,player.pos)
	var attack: Dictionary = game.weapon_attacks.views().front()
	check(int(attack.stats.interval)==int(plain_stats.interval)-faster and is_equal_approx(float(attack.stats.damage),float(plain_stats.damage)+float(hit_gain)/10.0)
		and player[WeaponActions.STATE].ready_at_ms()>=before+int(plain_stats.interval)-faster,"ordinary strike commits with both weapon cards")
	WeaponCase.advance(game,int(attack.due)+1)
	check(game.enemy_health()==400-int(attack.stats.preview_strike_hp),"the improved ordinary roll is applied on a real weapon contact")
	var recovery := grant_fixture_copy("run_dodge_recovery",3)
	before = Time.get_ticks_msec()
	game.dodge_player(1,Vector2.RIGHT)
	check(player[Cooldowns.STATE].deadline(Cooldowns.DODGE)>=before+game.DODGE_COOLDOWN_MS-recovery
		and player[Cooldowns.STATE].deadline(Cooldowns.DODGE)<=Time.get_ticks_msec()+game.DODGE_COOLDOWN_MS-recovery,"real dodge timer consumes General recovery")
	var old_hp: float = player[PlayerVitals.STATE].hp()
	at_checkpoint(3)
	var extra_health := effect("run_health",3)
	var offer := fixture_offer({"id":"run_health","rarity":"Epic","amount":extra_health})
	action(offer.revision,"0")
	check(player[PlayerVitals.STATE].max_hp()==100+extra_health and game.Life.maximum(game,player)==player[PlayerVitals.STATE].max_hp()
		and player[PlayerVitals.STATE].hp()==old_hp,"acquiring General max health changes the actual maximum without immediate heal")


func verify_echo() -> void:
	reset(1)
	grant_fixture_copy("echoing_growth")
	check("echoing_growth" not in card_ledger(player).eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS),"Weaver Unique cannot return after acquisition")
	game.garden_action(1,Aim.request(game,player,0,Vector2.UP,1.3))
	var bloom: Dictionary = game.effect_timeline.native_records().front()
	game.tactics.position = bloom.position
	var other: Dictionary = game.make_scout(1,bloom.position+Vector3(.55,0,0),0,0)
	other.hp = 400
	game.encounter.register_scout(other)
	var prior: int = game.enemy_health()
	player.cast_until=0
	var now := Time.get_ticks_msec()
	ClassActions.cast_world(game, 1, 1)
	var skill: Dictionary = Build.for_player(player).class_skills[1].native_skill
	var wanted: int = game.Life.Preview.effect_hp(skill.damage)
	check(game.enemy_health()==prior-wanted-10 and game.encounter.hp_for(other)==400-wanted-10,"real Nova in Bloom deals one flat 10 HP pulse per target")
	check(not game.tactics.memory.has("marked_until") and not other.has("marked_until")
		and game.tactics.rooted_until<=now+int(skill.get("bind",0))+30,"additional pulse does not reproduce Mark or extra control")


func verify_authoring() -> void:
	check(preload("res://content_validator.gd").validate().is_empty(),"the actual title/startup validator accepts every current card and unit")
	check(Catalog.DEFINITIONS.size()>=28,"original catalog remains present after additive family expansion")
	for id: String in Catalog.DEFINITIONS:
		var definition: Dictionary = Catalog.DEFINITIONS[id]
		var consumer: Script = load(definition.consumer[0])
		var exists := consumer != null and consumer.get_script_method_list().any(func(method):return str(method.name)==definition.consumer[1])
		check(not str(definition.trigger).is_empty() and exists,"%s identifies its trigger and executable consumer" % id)
		check(str(definition.detail).length() <= 160, "%s keeps authored Details short enough to scan" % id)
		var amounts: Array = [definition.fixed] if definition.policy == "unique" else definition.values
		for amount: int in amounts:
			var face := Catalog.effect_text(definition, amount)
			check(face.length() <= 100 and not ("\n" in face) and not ("%s" in face),
				"%s has a short, fully formatted card face at magnitude %d" % [id, amount])


func verify_presentation() -> void:
	reset(1)
	var honed := "ordinary_weapon_damage"
	grant_fixture_copy(honed, 0)
	grant_fixture_copy(honed, 0)
	grant_fixture_copy(honed, 1)
	at_checkpoint(3)
	fixture_offer({"id":honed,"amount":3,"rarity":"Rare"})
	var choice: Dictionary = checkpoint_view().choices[0]
	check(choice.description == "Basic attacks gain +3 damage." and choice.scope == "Weapon"
		and choice.preview == "Acquired: 3 copies (+4 damage) → 4 copies (+7 damage)"
		and "2 Common, 1 Uncommon" in choice.detail and not "useful copies" in choice.detail,
		"picker uses actual copy data without repeating the catalog policy")
	var projected := Cards.project_owned(player,game.weapon_stats(player),game.DODGE_COOLDOWN_MS)
	var group: Dictionary = Cards.owned_rows(projected)[0]
	check(group.title == "Honed Strikes ×3" and "2 Common, 1 Uncommon · Weapon" in group.summary
		and "Damage bonus: +4 damage" in group.summary and "Uncommon · +2 damage" in group.tooltip
		and projected[0].applied == 4,"the grouped Tab summary uses the same contribution consumed by combat")
	game.present_checkpoint_cards(1)
	var face: Control = UIFixture.control(game,"checkpoint_cards").get_child(0)
	face.find_child("CardDetailsButton",true,false).button_pressed = true
	var face_details := face.find_child("CardDetail",true,false) as Label
	check("Weapon · Rare" == face.find_child("Grade",true,false).text and face_details.visible and "2 Common, 1 Uncommon" in face_details.text,
		"the rooted card face shows scope, and its Details button reveals acquired contributions")
	game.ui.close_panels()
	var tab: Control = UIFixture.control(game,"summary_view")
	tab.refresh()
	var tab_group: VBoxContainer = tab.grouped_cards.get_child(0)
	tab_group.get_child(0).button_pressed = true
	check(tab.grouped_cards.get_child_count() == 1 and "Honed Strikes ×3" == tab_group.get_child(0).text
		and "Uncommon · +2 damage" in tab_group.get_child(2).text and tab_group.get_child(2).visible,
		"the real Tab view groups copies and exposes individual contributions")
	player.catalyst = material("water")
	grant_fixture_copy("catalyst_drench_time")
	var water_offer := fixture_offer({"id":"catalyst_drench_time","amount":250,"rarity":"Common"})
	choice = checkpoint_view().choices[0]
	check(choice.preview == "Duration bonus: +0.25 s → +0.50 s" and "by 0.25 seconds" in choice.description,
		"picker presents the exact status duration extension")
	check(choice.detail.begins_with(Catalog.DEFINITIONS.catalyst_drench_time.detail),
		"picker details start with the effect instead of acquisition requirements")
	player.catalyst = 0
	var owned := Cards.project_owned(player,game.weapon_stats(player),game.DODGE_COOLDOWN_MS)
	var inactive: Dictionary = Cards.owned_rows(owned)[1]
	check("Duration bonus: +0.25 s · Active: +0 s" in inactive.summary
		and inactive.summary.ends_with("\nInactive") and owned.back().reason == "Equip a Water Catalyst."
		and inactive.tooltip.begins_with(Catalog.DEFINITIONS.catalyst_drench_time.detail),
		"owned cards show inactive state and effect while keeping the actual requirement internal")
	choice = checkpoint_view().choices[0]
	check(not choice.enabled and choice.preview == "This upgrade is currently unavailable.",
		"an outdated offer displays generic unavailability")
	var before_refusal := Cards.ledger(player)
	action(water_offer.revision,"0")
	check(Cards.ledger(player) == before_refusal and not game.checkpoint_ready.has(1)
		and game.status == "This upgrade is currently unavailable.",
		"the authoritative requirement still rejects acquisition without revealing it")
	for species in game.Seeds.DEFINITIONS.size():
		var seed: Dictionary = game.Seeds.DEFINITIONS[species]
		var plant := Build.planting_description(species)
		var actual := Build.for_player(player)
		var core := Build.slot_preview(actual,"core",int(seed.part))
		check("Ordinary:" in plant and "Refined:" in plant and str(core.summary).get_slice("\n",1).get_slice(" · ",0) in plant,
			"planting and Core share the sole family identity for %s" % seed.id)
		for slot_name: String in Build.SLOTS:
			var ordinary := Build.slot_preview(actual,slot_name,int(seed.part))
			var refined := Build.slot_preview(actual,slot_name,game.Parts.rare_part(species))
			check("Ordinary" in ordinary.summary and "Refined" in refined.summary
				and ("possible upgrade cards" in ordinary.detail or Build.Affinities.for_part(int(seed.part)).supporting_affinities.is_empty()),
				"%s shows actual %s quality and supporting-affinity semantics" % [seed.id,slot_name])

	var seeds: Array = game.Seeds.counts()
	var dewcap: int = game.Seeds.index_of("dewcap")
	seeds[dewcap] = 2
	var planting: Control=UIFixture.control(game,"planting_view")
	planting.begin(0,seeds)
	planting.grid.get_child(0).pressed.emit()
	check(planting.selected==dewcap and "Water primary affinity · Dewfall" in planting.details.tooltip_text
		and "Base growth" in planting.details.text and "While in the Wilds" in planting.details.text,
		"the Seed Shelf keeps cultivation timing visible and explains affinity on demand")

	var thorn := material("thorn")
	var weaver_catalyst := Build.slot_preview(Build.for_player(player),"catalyst",thorn)
	focus(0)
	var warden_catalyst := Build.slot_preview(Build.for_player(player),"catalyst",thorn)
	check("Cultivate Bloom" in weaver_catalyst.summary and "Spore Nova" in weaver_catalyst.summary
		and "Thorn Counter · After an actual block" in warden_catalyst.summary and "Root Quake" in warden_catalyst.summary,
		"the same Catalyst distinguishes native class abilities and their triggers before equipping it")
	ExpeditionCase.set_membership(game, player, false)
	# This synthetic loadout case is in the Garden, not a partial abandonment.
	var garden_fixture: Dictionary = game.participation.savepoint()
	garden_fixture.members[ExpeditionCase.Participation.peer_for(player)].waiting = false
	game.participation.restore_savepoint(garden_fixture)
	player.pos = game.stage.gate_position()
	game.progress.add_parts(thorn,2)
	var panel: Control = UIFixture.control(game,"loadout_view")
	panel.refresh()
	var picker: OptionButton = panel.slots[0]
	var option := picker.get_item_index(thorn)
	if option >= 0:
		picker.select(option)
		picker.item_selected.emit(option)
		check(player.prepared == 0 and "Preview" in panel.slot_summaries[0].text
			and "Thorn Line" in panel.slot_summaries[0].text,"browsing a real material does not equip it")
		panel.slot_equip_buttons[0].pressed.emit()
		check(player.prepared == thorn and not panel.slot_summaries[0].text.begins_with("Preview"),
			"explicit Equip uses the normal transaction and retains the summary")
	else:
		check(false,"Thorn material is available in the real Gate panel")


func verify_checkpoint_details() -> void:
	reset()
	player.weapon = material("fire")
	at_checkpoint(18)
	var stats: Dictionary = game.weapon_stats(player)
	fixture_offer(card_ledger(player).option_for_grade("flashover","Common",stats,game.DODGE_COOLDOWN_MS))
	var choice: Dictionary = checkpoint_view().choices[0]
	check(choice.enabled and choice.title == "Flashover", "the checkpoint offers an eligible Fire upgrade")
	var previous_size := root.size
	for window_size: Vector2i in [Vector2i(1100,720), Vector2i(800,600)]:
		root.size = window_size
		game.ui.close_panels()
		game.present_checkpoint_cards(1)
		var frame: Control = UIFixture.control(game,"checkpoint_cards").get_child(0)
		var toggle: Button = frame.find_child("CardDetailsButton",true,false)
		var detail: Label = frame.find_child("CardDetail",true,false)
		var description: Label = frame.find_child("CardDescription",true,false)
		var forecast: Label = frame.find_child("CardForecast",true,false)
		var scroll: ScrollContainer = frame.find_children("*","ScrollContainer",true,false)[0]
		for _frame in 3: await process_frame
		check(toggle.has_focus(), "the first actionable checkpoint control receives focus at %s" % window_size)
		toggle.button_pressed = true
		for _frame in 3: await process_frame
		check(root.size == window_size and toggle.has_focus() and detail.is_visible_in_tree() and detail.text == choice.detail
			and scroll.scroll_vertical == 0 and scroll.get_global_rect().encloses(detail.get_global_rect()),
			"opening Flashover Details displays the complete first-copy rules from the top at %s" % window_size)
		toggle.button_pressed = false
		for _frame in 3: await process_frame
		check(not detail.is_visible_in_tree() and description.is_visible_in_tree() and forecast.is_visible_in_tree()
			and scroll.get_global_rect().encloses(forecast.get_global_rect()) and scroll.scroll_vertical == 0,
			"closing Flashover Details restores the readable effect and forecast at %s" % window_size)
	root.size = previous_size
	game.ui.close_panels()


func verify_attack_speed() -> void:
	var card_id := "ordinary_weapon_interval"
	var grafts = preload("res://expedition_grafts.gd")
	for scenario: Dictionary in [
		{"frame":2, "weapon":1, "base":1150, "ranks":[0,0], "applied":65},
		{"frame":0, "weapon":0, "base":450, "ranks":[0,2], "applied":65},
		{"frame":3, "weapon":0, "base":320, "ranks":[3,0], "applied":5},
	]:
		reset(scenario.frame)
		player.weapon_kind = scenario.weapon
		player[grafts.STATE] = grafts.Ledger.new(1)
		player.pos = game.battlefield.graft
		var trophy: int = game.Parts.monster_part(0)
		player.carried_parts[trophy] = 2
		for improvement in [{"floor":8, "id":"strike"}, {"floor":16, "id":"cooldown"}]:
			ExpeditionCase.set_altar_floor(game, improvement.floor)
			var altar: Dictionary = grafts.owner_details(player, game.participation.floor())
			game.garden_action(1, grafts.request(altar, improvement.id, "monster_0"))
		check(player.carried_parts[trophy] == 0 and grafts.owner_details(player, 16).revision == 2,
			"the attack speed fixture acquires grafts through real purchases")
		game.ui.close_panels()
		var previous: Array[int] = []
		for rank: int in scenario.ranks:
			previous.append(grant_fixture_copy(card_id, rank))
		at_checkpoint(18)
		var stats: Dictionary = game.weapon_stats(player)
		var current_ms: int = scenario.base - previous[0] - previous[1]
		var next_ms: int = current_ms - scenario.applied
		check(int(stats.interval) == scenario.base, "%s resolves its native weapon interval" % stats.name)

		fixture_offer({"id":card_id, "rarity":"Epic", "amount":scenario.applied})
		var before_ledger := card_ledger(player)
		var view := checkpoint_view()
		var choice: Dictionary = view.choices[0]
		var before_speed := "%.2f" % (1000.0 / current_ms)
		var after_speed := "%.2f" % (1000.0 / next_ms)
		var preview := "Attack speed: %s → %s attacks/sec" % [before_speed, after_speed]
		check(choice.enabled and choice.description == "Increases basic attack speed." and choice.preview == preview,
			"Light Grip shows the resolved rate before and after for " + stats.name)
		check("between basic attacks" in choice.detail and Catalog.RARITIES[scenario.ranks[0]] in choice.detail
			and Catalog.RARITIES[scenario.ranks[1]] in choice.detail and "0.23 s" not in choice.detail,
			"Details show the acquired rarities and exact contributions without engine limits")
		game.present_checkpoint_cards(1)
		var face: Control = UIFixture.control(game,"checkpoint_cards").get_child(0)
		var face_text: String = face.find_child("CardForecast",true,false).text
		check(face.find_child("Grade",true,false).text == "Weapon · Epic" and preview in face_text and "minimum" not in face_text.to_lower()
			and "cooldown" not in face_text.to_lower(), "the rooted card face shows rate and omits technical limits")

		var tab: Control = UIFixture.control(game,"summary_view")
		tab.refresh()
		var summary := tab.shown as Dictionary
		var before_row := func(row) -> bool:
			return row[0]=="Attack speed" and row[1]==before_speed+" attacks/sec" and "4.35 attacks/sec" in row[2]
		check(summary.totals.any(before_row), "Tab shows the pre-purchase rate and its maximum in a tooltip")
		action(view.revision, "0")
		game.ui.close_panels()
		var wanted := previous.duplicate()
		wanted.append(int(scenario.applied))
		check(card_ledger(player).copies().map(func(copy):return copy.amount) == wanted
			and before_ledger.copies().map(func(copy):return copy.amount) == previous and game.wallet_for(player).spent_essence() == 0,
			"the purchase keeps each original contribution and commits the displayed clipped amount for free")
		tab.refresh()
		summary = tab.shown
		check(summary.totals.any(func(row):return row[0]=="Attack speed" and row[1]==after_speed+" attacks/sec")
			and summary.totals.any(func(row):return row[0]=="Dodge cooldown" and " s" in row[1] and "0.35 s" in row[2])
			and summary.totals.any(func(row):return row[0].ends_with(" cooldown") and "class ability cooldown is 1.8 s" in row[2]),
			"Tab matches the post-purchase rate and keeps skill and dodge cooldown limits in seconds")
		var rate_label := func(label) -> bool:
			return label.text==after_speed+" attacks/sec" and "Maximum attack speed" in label.tooltip_text
		check(tab.primary_stats.find_children("*","Label",true,false).any(rate_label), "the real Tab panel keeps the cap in the stat tooltip")
		UIFixture.control(game,"loadout_view").refresh()
		var equipment: String = UIFixture.control(game,"loadout_view").description.text
		check("Attack speed: "+after_speed+" attacks/sec" in equipment and "Class ability cooldown −0.25 s" in equipment,
			"equipment matches the post-purchase attack rate and formats its graft cooldown in seconds")
		game.encounter.set_hp(-1, 400)
		game.tactics.position = game.battlefield.advance + Vector3.FORWARD
		var now := Time.get_ticks_msec()
		WeaponCase.start(game,1,player.pos)
		var queued: Dictionary = game.weapon_attacks.views().back()
		check(int(queued.stats.interval) == next_ms and player[WeaponActions.STATE].ready_at_ms() >= now+next_ms
			and player[WeaponActions.STATE].ready_at_ms() <= Time.get_ticks_msec()+next_ms and is_equal_approx(float(queued.stats.damage),float(stats.damage)+0.3),
			"the actual basic attack uses the existing timer formula alongside graft damage")
		var count: int = game.weapon_attacks.pending_count()
		WeaponCase.start(game,1,player.pos)
		check(game.weapon_attacks.pending_count() == count, "the attack timer still rejects an immediate second launch")
		if next_ms == Cards.STRIKE_MIN_MS:
			check(not card_ledger(player).eligible(game.weapon_stats(player),game.DODGE_COOLDOWN_MS).has(card_id)
				and not card_ledger(player).roll(player.upgrade_seed, game.participation.floor(), game.weapon_stats(player), game.DODGE_COOLDOWN_MS).any(func(option):return option.id==card_id),
				"Light Grip leaves the pool at the interval floor before its copy limit is reached")
		player.erase(grafts.STATE)

	var definition: Dictionary = Catalog.DEFINITIONS[card_id]
	var almost_capped := Cards.choice_view(definition,{"amount":1},[],0,"",231)
	check(almost_capped.preview == "Attack speed: 4.33 → 4.35 attacks/sec",
		"a one-millisecond effective improvement remains visible")
	var dodge: Dictionary = Catalog.DEFINITIONS.run_dodge_recovery
	check(Catalog.effect_text(dodge,45) == "Reduces your dodge cooldown by 0.045 seconds."
		and Catalog.contribution_label(Catalog.DEFINITIONS.arc_recharge) == "Arc trigger interval reduction",
		"dodge uses cooldown terminology and Form's arc trigger keeps its own label")


func verify_unresolved_rejoin() -> void:
	reset()
	var grafts = preload("res://expedition_grafts.gd")
	var trophy: int = game.Items.get_item("monster_21").legacy_part
	ExpeditionCase.set_altar_floor(game, 8)
	ally.pos = game.battlefield.graft
	ally[grafts.STATE] = grafts.Ledger.new(2)
	ally.carried_parts[trophy] = 2
	var graft_request: String = grafts.request(grafts.owner_details(ally,8),"drowned_spring","monster_21")
	game._purchase_expedition_graft(2,ally,graft_request)
	var graft_receipt := {"id":"drowned_spring","item":"monster_21","serial":1,"floor":8}
	check(grafts.owner_details(ally,8).copies==[graft_receipt] and ally.carried_parts[trophy]==1,
		"the departing traveler has paid for one boss graft")
	at_checkpoint(9)
	var identity := "6a7c3d11180b4c4281f6bb8aef799a51"
	var ticket := "ab".repeat(32)
	SessionCase.set_identity(game, ally, identity)
	ally.rejoin_digest = ticket.sha256_text()
	var original: Dictionary = game.checkpoint_card_data(ally)[0]
	var ledger := Cards.ledger(ally)
	var wallet = game.wallet_for(ally)
	check(game.Continuation.park(game,2),"departed seat holds its unresolved offer")
	ExpeditionCase.remove_actor(game,2)
	game.add_player(3)
	SessionCase.set_identity(game,game.players[3],identity)
	game.players[3].character = ally.character.duplicate(true)
	check(game.Continuation.authorized(game,identity,ticket),"returning character can reclaim its seat")
	game.Continuation.rejoin(game,3,identity)
	var returned: Dictionary = game.players[3]
	var current: Dictionary = game.checkpoint_card_data(returned)[0]
	check(current==original and Cards.ledger(returned)==ledger and game.wallet_for(returned)==wallet
		and not game.checkpoint_ready.has(3),"new peer binding recovers the exact unresolved choices, revision and wallet")
	check(grafts.owner_details(returned,8).copies==[graft_receipt] and grafts.owner_details(returned,8).used
		and returned.carried_parts[trophy]==1 and grafts.ADAPTATIONS.drowned_spring.source in game.weapon_stats(returned).affinity_build.improvements.adaptations,
		"the ticketed guest retains the paid graft, consumed altar, remaining trophy and active combat effect")
	var command: String = game.affinity_checkpoint_action(current.revision,"0")
	game.garden_action(3,command)
	game.garden_action(3,command)
	check(Cards.ledger(returned).copies().size()==1 and Cards.ledger(returned).offer().closed
		and game.checkpoint_ready.get(3)==9 and game.wallet_for(returned)==wallet,
		"the rejoined character resolves that offer once and becomes gate-ready")


func run() -> void:
	game = preload("res://world.tscn").instantiate()

	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.add_player(2)
	player = game.players[1]
	ally = game.players[2]
	verify_offers()
	verify_core()
	verify_dew_shelter()
	verify_form_and_catalyst()
	verify_native()
	verify_echo()
	verify_authoring()
	verify_presentation()
	await verify_checkpoint_details()
	verify_attack_speed()
	verify_unresolved_rejoin()
	if failures==0:
		print("PASS: EC01 all 28 real card consumers and offer/lifecycle contracts (%d checks)" % checks)
	quit(int(failures>0))
