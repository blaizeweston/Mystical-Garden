extends SceneTree

const Case = preload("res://tests/support/affinity_card_case.gd")
const Checkpoint = preload("res://tests/support/checkpoint_card_acquisition.gd")
const Synergies = preload("res://part_synergy_cards.gd")
const Fire = preload("res://fire_combat.gd")
const Water = preload("res://water_combat.gd")
const Frost = preload("res://frost_combat.gd")
const Wood = preload("res://wood_affinity.gd")
const Vital = preload("res://vital_combat.gd")
const Thorn = preload("res://thorn_affinity.gd")
const Storm = preload("res://storm_affinity.gd")
const Spirit = preload("res://spirit_affinity.gd")
const Void = preload("res://void_affinity.gd")
const Effects = preload("res://enemy_affinity_effects.gd")
const Clock = preload("res://combat_clock.gd")
const LOADOUTS := {
	"winters_hinge":{"core":"frost","form":"frost"},
	"bed_of_embers":{"core":"fire","form":"fire"},
	"heartwood_knuckle":{"core":"wood","form":"wood"},
	"winter_runoff":{"core":"water","form":"frost"},
	"sapfed_briars":{"form":"thorn","catalyst":"vital"},
	"storm_in_the_hollow":{"core":"storm","catalyst":"void"},
	"fleetwater":{"form":"water","catalyst":"spirit"},
	"canopy_circuit":{"core":"wood","form":"storm","catalyst":"vital"},
	"moonlit_relay":{"core":"spirit","catalyst":"spirit"},
}

var c := Case.new()
var world: Node
var checks := 0
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed = true
		printerr("FAIL: Cross-part cards: ", label)


func loadout(id: String, missing := "") -> void:
	c.reset()
	world.effect_timeline.clear_native()
	world.effect_timeline.clear_cores()
	for player: Dictionary in world.players.values():
		Wood.clear(player)
		Vital.clear(world, player)
		Spirit.clear(player)
		Storm.clear(player)
	for slot: String in LOADOUTS[id]:
		if slot != missing:
			c.equip(1, LOADOUTS[id][slot], [slot])


func buy(id: String, grade := 0) -> void:
	check(Checkpoint.take(world, 1, id, grade), id + " is accepted through the checkpoint")
	var definition: Dictionary = Synergies.DEFINITIONS[id]
	var expected: int = definition.fixed if definition.policy == "unique" else definition.values[grade]
	check(c.Cards.amount(world.players[1], id) == expected,
		id + " records exactly the selected rarity")


func contact(slot: String, channel: String, detail: Dictionary) -> RefCounted:
	var event := c.action(1, slot)
	check(event.publish(world, channel, "contact", "leader", Clock.now(), detail), slot + " publishes " + channel)
	return event


func basic() -> void:
	contact("form", "weapon_contact", {"enemy":-1,"point":world.tactics.position,"forward":Vector3.FORWARD})


func spark() -> void:
	contact("core", "core_action", {"enemy":-1,"point":world.tactics.position,"origin":Vector3.ZERO})


func verify_requirements() -> void:
	check(LOADOUTS.size() == Synergies.DEFINITIONS.size(), "every authored cross-part card has a scenario")
	for id: String in LOADOUTS:
		for missing: String in LOADOUTS[id]:
			loadout(id, missing)
			check(not Checkpoint.take(world, 1, id), id + " requires its " + missing)
		loadout(id)
		buy(id, 3)
		var receiver: String = Synergies.DEFINITIONS[id].scope
		var parameter: String = Synergies.DEFINITIONS[id].parameter
		var partner: String = LOADOUTS[id].keys().filter(func(slot): return slot != receiver)[0]
		c.equip(1, "frost" if LOADOUTS[id][partner] != "frost" else "void", [partner])
		check(int(c.action(1, receiver).potency().get(parameter, 0)) == 0,
			id + " stops applying to new actions after its partner slot changes")


func verify_fire_and_wood() -> void:
	loadout("bed_of_embers")
	buy("bed_of_embers")
	spark()
	var fire_core := int(Fire.APPLICATION_STACKS.core)
	check(Fire.count(Effects.read(world, -1)[Fire.BURNING]) == fire_core, "first Ember Wake cannot feed its own ignition")
	basic()
	var before := Fire.count(Effects.read(world, -1)[Fire.BURNING])
	spark()
	check(Fire.count(Effects.read(world, -1)[Fire.BURNING]) == before + fire_core + 2, "Ember Wake adds two actual stacks on a burning target")

	loadout("heartwood_knuckle")
	buy("heartwood_knuckle", 1)
	var hp: int = world.enemy_health()
	var impact := int(c.action(1, "form").potency().impact_hp)
	basic()
	check(world.enemy_health() == hp - impact, "unarmored Splintering Strikes keeps baseline impact")
	c.Clock.advance(world, Wood.FORM_INTERVAL_MS / 1000.0)
	contact("core", "core_action", {"center":Vector3.ZERO})
	hp = world.enemy_health()
	basic()
	check(world.enemy_health() == hp - impact - 3, "the accepted Ironbark grant empowers the first splinter impact")


func verify_water_and_briars() -> void:
	loadout("winter_runoff")
	buy("winter_runoff", 2)
	var impact := int(c.action(1, "core").potency().impact_hp)
	var before: int = world.enemy_health()
	spark()
	check(world.enemy_health() == before - impact, "Dewfall keeps baseline against an unmarked target")
	basic()
	before = world.enemy_health()
	spark()
	check(world.enemy_health() == before - impact - 4 and Frost.clean(world, -1, Clock.now()).stacks.size() == 1,
		"Dewfall gains four damage without consuming the real Brittle stack")

	loadout("sapfed_briars")
	buy("sapfed_briars", 2)
	basic()
	check(Thorn.active_fields(world, 0)[0].until == Thorn.LIFETIME.form, "the first thicket uses baseline lifetime")
	c.Clock.advance(world, Thorn.FORM_INTERVAL_MS / 1000.0)
	contact("catalyst", "class_contact", {"enemy":-1})
	basic()
	var now := c.Clock.now(world)
	var last: Dictionary = Thorn.active_fields(world, now).back()
	check(last.until == now + int(Thorn.LIFETIME.form) + 550, "Vitality adds the promised 0.55 s to the new thicket")
	Vital.clear(world, world.players[1])
	var extended := Thorn.hints(world).filter(func(field): return field.id == last.id)
	check(extended.size() == 1 and is_equal_approx(float(extended[0].remaining), (Thorn.LIFETIME.form + 550) / 1000.0)
		and extended[0].core_phase == 0, "the actual field and its visible lifetime survive loss of Vitality")


func verify_storm_and_stride() -> void:
	loadout("storm_in_the_hollow")
	buy("storm_in_the_hollow")
	var initial := int(c.action(1, "core").potency().initial)
	var hp: int = world.enemy_health()
	spark()
	check(world.enemy_health() == hp - initial, "a spark receives no bonus against an uncontrolled enemy")
	contact("catalyst", "class_action", {"response":"compression","enemies":[-1],"center":Vector3.ZERO})
	Void.resolve_motion(world, c.Clock.now(world), Clock.now())
	check(Void.controlled(world, -1), "the Void Catalyst actually displaced the target")
	hp = world.enemy_health()
	var next := c.scout(world.tactics.position + Vector3.RIGHT)
	spark()
	check(world.enemy_health() == hp - initial - 2 and world.encounter.hp(next) == 10000 - roundi((initial + 2) * Storm.FALLOFF),
		"Chain Spark starts two damage stronger and the next real jump uses that damage")

	loadout("fleetwater")
	buy("fleetwater", 1)
	basic()
	var unwound: int = Water.clean(world, -1, 0).saturation
	contact("catalyst", "class_contact", {"enemy":-1})
	basic()
	check(Water.clean(world, -1, 0).saturation == 2 * unwound + 5, "Spiritstride adds five actual shared Saturation")
	c.Clock.advance(world, Spirit.STRIDE_MS / 1000.0)
	basic()
	check(Water.clean(world, -1, c.Clock.now(world)).saturation == 3 * unwound + 5, "expired Spiritstride cannot add pressure")


func verify_canopy_and_relay() -> void:
	loadout("canopy_circuit")
	buy("canopy_circuit", 3)
	var arc := int(c.action(1, "form").potency().arc)
	contact("core", "core_action", {"center":Vector3.ZERO})
	var hp: int = world.enemy_health()
	basic()
	check(world.enemy_health() == hp - arc, "Bark alone cannot charge Canopy Circuit")
	c.Clock.advance(world, Storm.FORM_INTERVAL / 1000.0)
	Wood.clear(world.players[1])
	contact("catalyst", "class_contact", {"enemy":-1})
	hp = world.enemy_health()
	basic()
	check(world.enemy_health() == hp - arc, "Vitality alone cannot charge Canopy Circuit")
	c.Clock.advance(world, Storm.FORM_INTERVAL / 1000.0)
	contact("catalyst", "class_contact", {"enemy":-1})
	contact("core", "core_action", {"center":Vector3.ZERO})
	hp = world.enemy_health()
	basic()
	check(world.enemy_health() == hp - arc - 6, "both personal grants add six damage to the actual arc")

	loadout("moonlit_relay")
	buy("moonlit_relay", 3)
	contact("catalyst", "class_contact", {"enemy":-1})
	var player: Dictionary = world.players[1]
	check(player[Spirit.STRIDES]["1/catalyst"].until == Spirit.STRIDE_MS, "fresh catalyst stride keeps baseline lifetime")
	c.Clock.advance(world, Spirit.STRIDE_MS / 1000.0)
	contact("core", "core_action", {"start":Vector3.ZERO,"center":Vector3.FORWARD})
	contact("catalyst", "class_contact", {"enemy":-1})
	var deadline := c.Clock.now(world) + Spirit.STRIDE_MS + 700
	check(player[Spirit.STRIDES]["1/catalyst"].until == deadline, "Phantom Step enables the full 0.7 s renewal bonus")
	contact("catalyst", "class_contact", {"enemy":-1})
	check(player[Spirit.STRIDES]["1/catalyst"].until == deadline, "repeated renewal cannot accumulate prior duration")


func open_rime() -> Dictionary:
	var core := preload("res://core_combat.gd")
	var p: Dictionary = world.players[1]
	p.core_ready_at = 0
	p.core_cast_until = 0
	p.cast_until = 0
	world.garden_action(1, core.request(world, p, Vector2.UP, 2.0))
	var cast: Dictionary = world.effect_timeline.core(1)
	check(not cast.is_empty(), "the equipped Frost Core accepts the real cast request")
	if cast.is_empty(): return {}
	core.tick(world, int(cast.armed))
	return world.effect_timeline.core(1)


func frost_contact(peer: int, target: int, now: int) -> void:
	var event := c.action(peer, "form")
	check(event.publish(world, "weapon_contact", "strike", world.encounter.contact_key(target), now, {"enemy":target}),
		"direct Frost Form contact reaches the enemy")


func verify_hinge() -> void:
	loadout("winters_hinge")
	buy("winters_hinge")
	check(not Checkpoint.take(world, 1, "winters_hinge"), "Winter’s Hinge can only be acquired once")
	# The normal Rime Bloom seed lands two meters ahead. Only the new circle
	# reaches the outer scout. The old-only scout starts with the opening stacks.
	world.tactics.position = Vector3(1.7, 0, -2)
	var new_only := c.scout(Vector3(3.55, 0, -2))
	var old_only := c.scout(Vector3(-1.8, 0, -2))
	var cast := open_rime()
	if cast.is_empty(): return
	var opened := int(cast.armed)
	check(Frost.clean(world, -1, opened).get("stacks", []).size() == 2 and Frost.clean(world, new_only, opened).is_empty(),
		"the original opening reaches only the initial footprint")
	# Launch a real basic attack from a neighboring legal tile toward the leader.
	var p: Dictionary = world.players[1]
	p.pos = world.tactics.position + Vector3.BACK * 1.05
	p.facing = Vector3.FORWARD
	var start := maxi(opened, int(p.core_cast_until))
	check(world.weapon_attacks.try_start(world.weapon_attack_world, 1, p.pos, start), "the normal weapon queue accepts the owner’s aimed basic attack")
	var port := preload("res://tests/support/weapon_attack_case.gd")
	for time in range(start, int(cast.closes_at), 16):
		port.advance(world, time)
		if world.effect_timeline.core(1).has("closing_center"): break
	var moved: Dictionary = world.effect_timeline.core(1)
	check(moved.has("closing_center") and Vector3(moved.get("closing_center",Vector3.INF)).is_equal_approx(world.tactics.position),
		"the direct Frost Form rupture centers the owned cast on its struck target")
	if not moved.has("closing_center"): return
	var destination: Vector3 = moved.closing_center
	var remaining: Array = world.combat_events.filter(func(e): return e.kind == "ability" and e.shape == "frost_open")
	check(remaining.size() == 2 and remaining.back().to == [destination.x,destination.y,destination.z]
		and remaining.back().reach == Frost.BLOOM_RADIUS and world.combat_events.any(func(e): return e.kind == "field_end" and e.shape == str(cast.open_petal_event)),
		"the old telegraph retires and the replacement shows the new center and full close radius")
	frost_contact(1, old_only, int(cast.closes_at) - 1)
	check(world.effect_timeline.core(1).closing_center == destination, "another direct rupture cannot pivot this cast twice")
	preload("res://core_combat.gd").tick(world, int(cast.closes_at))
	var close_fx: Array = world.combat_events.filter(func(e): return e.shape == "frost_close")
	check(not world.effect_timeline.core_active(1) and Frost.clean(world, new_only, int(cast.closes_at)).get("stacks",[]).size() == 1
		and Frost.clean(world, old_only, int(cast.closes_at)).is_empty() and close_fx.back().to == [destination.x,destination.y,destination.z],
		"the new-only target gains the closing stack on time and the old-only target receives none")

	loadout("winters_hinge")
	buy("winters_hinge")
	c.equip(2, "frost")
	check(Checkpoint.take(world, 2, "winters_hinge"), "the ally owns a separate Winter’s Hinge")
	cast = open_rime()
	if cast.is_empty(): return
	var now := int(cast.armed) + 5
	frost_contact(2, -1, now)
	check(not world.effect_timeline.core(1).has("closing_center"), "an ally's qualifying rupture cannot move the owner's bloom")
	var own_form := c.action(1, "form")
	Frost.apply(world, own_form, -1, 2, now)
	var replica: RefCounted = own_form.replicated(world, own_form.potency(), now)
	replica.publish(world, "weapon_contact", "replica", "leader", now, {"enemy":-1})
	check(Frost.clean(world, -1, now).is_empty() and not world.effect_timeline.core(1).has("closing_center"),
		"a replica can rupture stacks without moving the bloom")
	check(Checkpoint.take(world, 1, "avalanche"), "the owner acquires Avalanche through the checkpoint")
	var outside := c.scout(Vector3(2.5, 0, -2))
	var inside := c.scout(Vector3(1.5, 0, -2))
	Frost.apply(world, c.action(1, "form"), inside, 2, now)
	Frost.apply(world, c.action(1, "form"), outside, 2, now)
	frost_contact(1, outside, now)
	check(Frost.clean(world, inside, now).is_empty() and not world.effect_timeline.core(1).has("closing_center"),
		"an outside hit and the Avalanche rupture it causes inside the original radius both leave the bloom in place")
	world.tactics.position = Vector3(1.8, 0, -2)
	preload("res://tests/support/terrain_case.gd").add_wall(world.battlefield, Rect2(.7,-2.5,.35,1.0))
	Frost.apply(world, c.action(1, "form"), -1, 2, now)
	frost_contact(1, -1, now)
	check(not world.effect_timeline.core(1).has("closing_center"), "cover between the bloom and the ruptured target blocks the redirect")
	preload("res://tests/support/terrain_case.gd").walls(world.battlefield, [])
	Frost.apply(world, c.action(1, "form"), -1, 2, now)
	frost_contact(1, -1, int(cast.closes_at))
	check(not world.effect_timeline.core(1).has("closing_center"), "a hit at the closing deadline cannot redirect the cast")


func verify_card_widths() -> void:
	loadout("canopy_circuit")
	var ledger := c.Cards.Ledger.new()
	var stats: Dictionary = world.weapon_stats(world.players[1])
	var ids := ["canopy_circuit", "run_health", "thickened_growth"]
	var options: Array = []
	for id: String in ids: options.append(ledger.option_for_grade(id, "Uncommon", stats, world.DODGE_COOLDOWN_MS))
	ledger = c.Cards.Ledger.new([], {"floor":3,"revision":1,"cards":options,"rerolls":0})
	var offer := c.Cards.checkpoint_view(ledger, stats, world.DODGE_COOLDOWN_MS, 0, false)
	var previous := root.size
	for dimensions in [Vector2i(1100,720),Vector2i(800,600)]:
		root.size = dimensions
		world.ui.show_checkpoint_offer(offer, 0, 3, false)
		for _frame in 3: await process_frame
		var frames: Control = preload("res://tests/support/gameplay_ui_case.gd").control(world, "checkpoint_cards")
		var first: Control = frames.get_child(0)
		var label: Label = first.find_child("Grade",true,false)
		check(is_equal_approx(first.size.x, frames.get_child(1).size.x) and is_equal_approx(first.size.x, frames.get_child(2).size.x)
			and label.get_line_count() > 1 and first.get_global_rect().encloses(label.get_global_rect()),
			"all three frames keep their ordinary width and the full scope fits at %s" % dimensions)
	root.size = previous
	world.ui.close_panels()


func run() -> void:
	c.create(self)
	world = c.game
	verify_requirements()
	verify_fire_and_wood()
	verify_water_and_briars()
	verify_storm_and_stride()
	verify_canopy_and_relay()
	verify_hinge()
	await verify_card_widths()
	world.queue_free()
	await process_frame
	if not failed:
		print("PASS: Cross-part card purchases, loadouts, combat and lifetime checks: ", checks)
	quit(int(failed))
