extends SceneTree
## Native admission, geometry, rolls and receipts following real checkpoint choices.
const Case = preload("res://tests/support/affinity_card_case.gd")
const Checkpoint = preload("res://tests/support/checkpoint_card_acquisition.gd")
const Queue = preload("res://tests/support/weapon_attack_case.gd")
const Actions = preload("res://player_weapon_actions.gd")
const Status = preload("res://combat_status.gd")
const Outgoing = preload("res://outgoing_hits.gd")
const HEALTH := 5000
var fixture := Case.new()
var world: Node
var actor: Dictionary
var clock: int
var failed := false

func _initialize() -> void: call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL Warden/Ranger cards: ", why)

func run() -> void:
	fixture.create(self)
	world = fixture.game
	actor = world.players[1]
	clock = preload("res://combat_clock.gd").now()
	bulwark()
	spear()
	maul()
	bow()
	arbalest()
	disc()
	world.free()
	await process_frame
	if not failed: print("PASS: 13 checkpoint Warden/Ranger weapon cards, distinct hit geometry and timings, ownership-gated piercing and actual control receipts")
	quit(int(failed))

func equip(frame: int, weapon: int) -> void:
	fixture.reset()
	world.weapon_attacks.clear()
	world.combat_events.clear()
	world.tactics.position = Vector3(18, 0, 18)
	actor.frame = frame
	actor.weapon_kind = weapon
	actor.mouse_aim = true
	actor.facing = Vector3.BACK
	actor.aim_direction = Vector3.BACK
	actor[Actions.STATE] = Actions.State.new()
	clock += 3000

func take(id: String) -> void:
	check(Checkpoint.take(world, 1, id), id + " available from the equipped weapon's checkpoint")

func scout(point: Vector3) -> int:
	return fixture.scout(point, HEALTH)

func place(target: int, point: Vector3) -> void:
	world.encounter.scout(target).pos = point
	world.encounter.set_hp(target, HEALTH)

func damage(target: int) -> int:
	return HEALTH - int(world.encounter.hp(target))

func attack(hold_ms := -1) -> Dictionary:
	clock += 3000
	var accepted: bool
	if hold_ms >= 0:
		accepted = world.weapon_attacks.begin_held(world.weapon_attack_world, 1, clock, clock)
		accepted = accepted and world.weapon_attacks.release_held(world.weapon_attack_world, 1, clock + hold_ms, clock)
	else:
		accepted = world.weapon_attacks.try_start(world.weapon_attack_world, 1, actor.pos, clock)
	check(accepted, "attack admitted for " + str(actor.weapon_kind))
	if not accepted or world.weapon_attacks.is_empty(): return {}
	var shot: Dictionary = world.weapon_attacks.views()[0]
	Queue.advance(world, int(shot.release))
	if shot.get("melee_shape", false): return shot
	var flight: Dictionary = world.weapon_attacks.inspect(int(shot.queue_id))
	if flight.is_empty(): return shot
	Queue.advance(world, int(flight.due))
	return flight

func bulwark() -> void:
	equip(0, 0)
	check(not Checkpoint.take(world, 1, "spear_longthorn"), "a spear card is refused with the shield")
	take("bulwark_root_fence")
	take("bulwark_thicket_teeth")
	var near := scout(Vector3(0, 0, 1.15))
	var far := scout(Vector3(0, 0, 1.5))
	var stamp: String = world.ActionIdentity.current_stamp(world, actor)
	world.mouse_controls.receive_charge_edge(world, 1, Vector2(0, 1), "press", stamp, 1, clock)
	check(world.weapon_attacks.has_maintained(1), "shield held pulse admitted")
	check(damage(near) > 0 and damage(far) == damage(near) + 3, "every shield target after the first takes the exact bonus")
	check(is_equal_approx(world.enemy_position(near).z, 1.15 + Outgoing.NATIVE_PUSH_METRES + 0.20), "shield pushes native plus the purchased distance")
	check_particles("warden_card", "knockback")
	Queue.advance(world, clock)
	check(damage(far) == damage(near) + 3, "same-tick advance adds no second hit")
	world.mouse_controls.receive_charge_edge(world, 1, Vector2(0, 1), "release", stamp, 1, clock + 1)

func spear() -> void:
	equip(0, 1)
	take("spear_longthorn")
	take("spear_reaping_bough")
	var base: float = world.combat_build(actor).basic_stats().reach
	var close := scout(Vector3.BACK * 1.2)
	var probe := scout(Vector3.BACK * (base + preload("res://enemy_hurtbox.gd").radius(world, close) + 0.12))
	var thrust := attack()
	check(is_equal_approx(thrust.stats.reach, base + 0.3) and damage(probe) > 0, "thrust extends the accepted footprint and hits within the added reach")
	check(int(world.encounter.scout(close).rooted_until) == 0, "straight thrust does not root")
	place(close, Vector3.BACK * 1.2)
	var sweep := attack()
	check(float(sweep.stats.reach) < base and int(world.encounter.scout(close).rooted_until) == int(sweep.release) + 250, "sweep has its ordinary reach and applies exact root time")
	Status.sync(world, int(sweep.release))
	check(Status.snapshot(world, int(sweep.release)).any(func(e): return e.shape == "rooted" and e.combo == close), "live sweep root projects the standard persistent enemy cue")

func maul() -> void:
	equip(0, 2)
	take("maul_quick_hew")
	take("maul_heartquake")
	var at := Vector3.BACK * 1.4
	var target := scout(at)
	for hold: int in [0, 399, 400, 799, 800]:
		place(target, at)
		var shot := attack(hold)
		check(damage(target) == int(shot.stats.preview_strike_hp) + (3 if hold < 400 else 0), "quick hew ends at exactly half charge: %s" % hold)
		var pushed := Outgoing.NATIVE_PUSH_METRES + (0.4 if hold == 800 else 0.0)
		check(is_equal_approx(world.enemy_position(target).z, at.z + pushed), "only a full Maul charge gains its distance: %s" % hold)

func bow() -> void:
	equip(2, 0)
	check(not Checkpoint.take(world, 1, "bow_twin_barbs"), "Twin Barbs refused before Briar Pin")
	take("bow_briar_pin")
	take("bow_snapthorn")
	var close := scout(Vector3.BACK * 1.8)
	var far := scout(Vector3.BACK * 4.0)
	var beyond := scout(Vector3.BACK * 5.3)
	var solo := attack(600)
	check(damage(close) == int(solo.stats.preview_strike_hp) and damage(far) == 0, "base Pin roots only the first target")
	check(int(world.encounter.scout(close).rooted_until) == int(solo.due) + 300, "timed arrow grants the exact root on contact")
	take("bow_twin_barbs")
	var bow_rows: Array = preload("res://ui/gameplay/player_build_projection.gd").summary(world.run_summary_ui_data(1)).totals
	check(bow_rows.any(func(row):return row[0]=="Weapon targets" and row[1]=="1 target, 2 on a timed shot"), "summary explains the timed second target")
	for target: int in [close, far, beyond]: world.encounter.set_hp(target, HEALTH)
	place(close, Vector3.BACK * 1.8)
	var piercing := attack(600)
	check(piercing.stats.targets == 2 and damage(close) > 0 and damage(far) == damage(close) and damage(beyond) == 0, "Twin Barbs adds exactly one struck body")
	check(int(world.encounter.scout(far).rooted_until) == int(piercing.due) + 300, "the pierced target also gets Briar Pin's root")
	check_particles("ranger_card", "weapon_card_root_ms")
	replica(piercing, close, far)
	for sample: Array in [[0,2.9,4], [0,3.1,0], [300,2.0,0], [850,2.0,0]]:
		place(close, Vector3.BACK * float(sample[1]))
		place(far, Vector3.BACK * 4.0)
		var deadline: int = world.encounter.scout(close).rooted_until
		var shot := attack(int(sample[0]))
		check(shot.stats.targets == 1 and damage(far) == 0 and damage(close) == int(shot.stats.preview_strike_hp) + int(sample[2]), "Snapthorn range/draw and ordinary arrow budget: %s" % [sample])
		check(int(world.encounter.scout(close).rooted_until) == deadline, "an untimed release cannot renew the pin")

func replica(primary: Dictionary, first: int, second: int) -> void:
	place(first, Vector3.BACK * 1.8)
	place(second, Vector3.BACK * 4.0)
	var deadline: int = world.encounter.scout(first).rooted_until
	var stats: Dictionary = primary.stats.duplicate(true)
	stats.spirit_replica = true
	stats.trait_secondary = true
	stats.card_secondary = true
	stats.core_hit = true
	stats.erase("cr02_action")
	var pose := {"direction":Vector3.BACK, "mouse":false, "sequence":-1, "epoch":primary.epoch,
			"life":primary.life, "binding":primary.binding}
	var emitted := int(primary.due) + 50
	var id: int = world.weapon_attacks.schedule(world.weapon_attack_world, 1, actor.pos, stats, emitted, "bow", 300, -2, pose)
	var echo: Dictionary = world.weapon_attacks.inspect(id)
	Queue.advance(world, int(echo.release))
	echo = world.weapon_attacks.inspect(id)
	Queue.advance(world, int(echo.due))
	check(damage(first) > 0 and damage(second) == 0 and int(world.encounter.scout(first).rooted_until) == deadline,
			"a Spirit replica inherits the shot without a second Pin or piercing budget")

func check_particles(source: String, pattern: String) -> void:
	var events: Array = world.combat_events.filter(func(e): return e.get("form") == source and e.get("pattern") == pattern)
	check(not events.is_empty(), source + " publishes the contact particle receipt")
	if events.is_empty(): return
	var fx = preload("res://tests/support/world_presentation_case.gd").component(world, "combat")
	var key: int = events[0].id
	fx.sync([events[0]], [], source, Vector3.ZERO)
	var effect: Dictionary = fx.active[key]
	var surface: ImmediateMesh = effect.mesh.mesh
	var full: PackedVector3Array = surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	fx.step(0.12)
	var changed: PackedVector3Array = surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(full.size() > 0 and full != changed, "accepted particles animate at their contact")
	var prefs: Dictionary = fx.local_graphics.duplicate()
	prefs.reduced_motion = true
	fx.apply_local_visuals(prefs)
	fx.pose(effect)
	var quiet: PackedVector3Array = surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(quiet.size() > 0 and quiet.size() < full.size(), "Reduced Motion retains fewer contact particles")
	prefs.reduced_motion = false
	fx.apply_local_visuals(prefs)
	fx.clear()

func arbalest() -> void:
	equip(2, 1)
	take("arbalest_barkstop")
	take("arbalest_heartdrill")
	var first := scout(Vector3.BACK * 1.8)
	var second := scout(Vector3.BACK * 2.9)
	var third := scout(Vector3.BACK * 4.1)
	var shot := attack()
	var stagger := int(shot.due) + Outgoing.NATIVE_STAGGER_MS + int(shot.stats.get("stagger", 0))
	check(int(world.encounter.scout(first).stagger_until) == stagger + 100 and int(world.encounter.scout(second).stagger_until) == stagger, "only the first bolt contact has extended stagger")
	check(damage(first) == int(shot.stats.preview_strike_hp) and damage(second) == damage(first) + 3 and damage(third) == damage(second), "all later pierced bodies gain the exact Heartdrill bonus")

func disc() -> void:
	equip(2, 2)
	take("disc_farcast")
	take("disc_homehook")
	var base: float = world.combat_build(actor).basic_stats().reach
	var disc_rows: Array = preload("res://ui/gameplay/player_build_projection.gd").summary(world.run_summary_ui_data(1)).totals
	check(disc_rows.any(func(row):return row[0]=="Reach" and is_equal_approx(row[1].to_float(),base+0.4)), "summary uses the upgraded turnaround distance")
	var target := scout(Vector3.BACK * 2.2)
	var shot := attack()
	var outbound: Vector3 = world.enemy_position(target)
	check(is_equal_approx(float(shot.stats.reach), base + 0.4) and is_equal_approx(Vector3(shot.aim).z, base + 0.4), "actual turnaround uses the enlarged flight distance")
	check(is_equal_approx(outbound.z, 2.2 + Outgoing.NATIVE_PUSH_METRES), "outward contact keeps native push")
	actor.pos = Vector3(0.28, 0, 0.1)
	var turn: Dictionary = world.weapon_attacks.inspect(int(shot.queue_id))
	Queue.advance(world, int(turn.return_tick) + 500)
	check(world.enemy_position(target).distance_to(outbound.move_toward(actor.pos, 0.4)) < 0.002, "Homehook pulls the victim toward the owner's live catch position")
	check(damage(target) == 2 * int(shot.stats.preview_strike_hp), "return pull preserves both hit budgets and captured return damage")
