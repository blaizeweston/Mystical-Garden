extends SceneTree
## Checks the enemy framework definitions: they load cleanly, cover every legacy capability,
## inherit catalog values, compile deterministically and reject broken data.

const Attacks = preload("res://enemy_attack.gd")
const Catalog = preload("res://enemy_catalog.gd")
const Elite = preload("res://elite_enemy.gd")
const Enums = preload("res://mob_sim/definitions/definition_enums.gd")
const Loader = preload("res://mob_sim/definitions/definition_loader.gd")
const Pool = preload("res://mob_sim/mob_pool.gd")
const Tables = preload("res://mob_sim/definitions/definition_tables.gd")
const Tactics = preload("res://wilds_skill_tactics.gd")
const Variants = preload("res://enemy_variants.gd")

## Legacy tactic names for variants and responses, mapped to unlock evidence names.
const LEGACY_EVIDENCE := {"ranged": "ranged", "late": "late", "choke": "choke", "burst": "burst", "kite": "kite",
	Tactics.CAST_DENIAL: "cast_denial", Tactics.ROUTE_DENIAL: "route_denial", Tactics.SHELTER_BREAK: "shelter_break",
	Tactics.AREA_PRESSURE: "area_pressure"}
const COMPILE_BUDGET_MS := 100

var failures := 0
var checks := 0


func _initialize() -> void:
	var definitions := Loader.shared()
	check(definitions.ok(), "the project's enemy definitions load without errors")
	for error in definitions.errors:
		print("  ", error)
	if not definitions.ok():
		finish()
		return
	var tables = Tables.shared()
	check_catalog_coverage(definitions, tables)
	check_legacy_coverage(definitions)
	check_catalog_inheritance(tables)
	check_kits(definitions, tables)
	check_mutations(tables)
	check_movement(definitions, tables)
	check_compile(definitions)
	check_rejections()
	finish()


func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)


func finish() -> void:
	print("PASSED: %d checks, %d failures" % [checks, failures] if failures == 0 else "FAILED: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func ability_for_legacy(definitions, legacy: String) -> Object:
	for ability in definitions.abilities:
		if ability.legacy == legacy:
			return ability
	return null


func check_catalog_coverage(definitions, tables) -> void:
	check(definitions.species.size() == Catalog.combat_all().size() and Catalog.all().size()==24, "every combat species has a framework entry, permanent species IDs are unchanged")
	var missing := PackedStringArray()
	for kind in tables.species_count:
		if not tables.has_ability(tables.row(kind, Enums.Slot.BASIC)):
			missing.append(str(Catalog.get_kind(kind).id))
	check(missing.is_empty(), "every species has a basic ability %s" % missing)


## Each legacy variant, learned response and elite signature must have a framework ability.
func check_legacy_coverage(definitions) -> void:
	var gaps := PackedStringArray()
	var wrong_unlock := PackedStringArray()
	var wrong_species := PackedStringArray()
	for kind in Variants.PROFILES:
		var profile: Dictionary = Variants.PROFILES[kind]
		_compare(definitions, kind, profile.id, int(profile.floor), profile.tactic, Enums.Slot.SIGNATURE, gaps, wrong_unlock, wrong_species)
	for kind in Tactics.REGULAR_RESPONSES:
		var response: Dictionary = Tactics.REGULAR_RESPONSES[kind]
		_compare(definitions, kind, response.id, int(response.floor), response.tactic, Enums.Slot.COUNTER, gaps, wrong_unlock, wrong_species)
	for id in Tactics.RESPONSES:
		var response: Dictionary = Tactics.RESPONSES[id]
		_compare(definitions, int(response.kind), id, int(response.floor), response.tactic, Enums.Slot.COUNTER, gaps, wrong_unlock, wrong_species)
	check(gaps.is_empty(), "every legacy variant and learned response has a framework ability %s" % gaps)
	check(wrong_unlock.is_empty(), "framework unlock floors and evidence match legacy %s" % wrong_unlock)
	check(wrong_species.is_empty(), "each legacy move sits in its own species' kit %s" % wrong_species)
	var elite_gaps := PackedStringArray()
	for kind in Elite.SIGNATURES:
		if ability_for_legacy(definitions, Elite.SIGNATURES[kind]) == null:
			elite_gaps.append(Elite.SIGNATURES[kind])
	check(elite_gaps.is_empty(), "every elite signature has a framework ability %s" % elite_gaps)
	var roles := PackedStringArray()
	for kind in Catalog.all().size():
		var entry := Catalog.get_kind(kind)
		if entry.get("boss", false):
			continue
		var basic = definitions.ability(definitions.species[kind].kit[Enums.Slot.BASIC])
		var expected: Array = [str(entry.role)]
		if kind == 13:
			expected = ["burrow"]
		elif kind == 15:
			expected = ["corpse_tether"]
		elif kind == 19:
			expected = ["choir"]
		if not expected.has(basic.legacy):
			roles.append("%s:%s" % [entry.id, basic.legacy])
	check(roles.is_empty(), "every basic ability reproduces its species' legacy role %s" % roles)
	var bosses := PackedStringArray()
	for kind in Catalog.all().size():
		var entry := Catalog.get_kind(kind)
		if entry.get("boss", false) and definitions.ability(definitions.species[kind].kit[Enums.Slot.BASIC]).legacy != "lair:" + str(entry.lair):
			bosses.append(str(entry.id))
	check(bosses.is_empty(), "every boss keeps its lair plan %s" % bosses)


func _compare(definitions, kind: int, legacy: String, floor_number: int, tactic: String, slot: int,
		gaps: PackedStringArray, wrong_unlock: PackedStringArray, wrong_species: PackedStringArray) -> void:
	var ability = ability_for_legacy(definitions, legacy)
	if ability == null:
		gaps.append(legacy)
		return
	# The approved Chorusreed base chain replaces the old learned split
	# chorus for newly admitted actors; the historical variant remains.
	var promoted:bool=ability.id=="root_choir_split_chorus" and ability.unlock_floor==1 and ability.unlock_evidence==Enums.Evidence.NONE and ability.relay.get("chain_count",0)==3
	promoted=promoted or (ability.id=="glasscap_crossfire" and ability.unlock_floor==1 and ability.unlock_evidence==Enums.Evidence.NONE and ability.manifest.get("mode","")=="link")
	if not promoted and (ability.unlock_floor != floor_number or Enums.EVIDENCE_NAMES[ability.unlock_evidence] != LEGACY_EVIDENCE.get(tactic, "?")):
		wrong_unlock.append("%s (floor %d %s, legacy floor %d %s)" % [legacy, ability.unlock_floor, Enums.EVIDENCE_NAMES[ability.unlock_evidence], floor_number, tactic])
	if definitions.species[kind].kit[slot] != ability.id:
		wrong_species.append(legacy)


func check_catalog_inheritance(tables) -> void:
	var mismatched := PackedStringArray()
	for kind in tables.species_count:
		var entry := Catalog.get_kind(kind)
		var basic: int = tables.row(kind, Enums.Slot.BASIC)
		if entry.get("boss", false):
			continue
		if entry.id=="rootbound":
			check(is_equal_approx(tables.row_reach[basic],2.6) and tables.row_windup_ms[basic]==int(entry.windup)
				and tables.row_recovery_ms[basic]==int(entry.recovery)+450 and tables.row_cooldown_ms[basic]==3200
				and tables.row_shape[basic]==Enums.Shape.LINE and is_equal_approx(tables.row_width[basic],.48)
				and is_equal_approx(tables.row_motion_distance[basic],3.6) and tables.row_motion_ms[basic]==600,
				"exact Brambleknot warning, continuous path and braking contract")
			continue
		if entry.id=="thornmaw":
			# Deliberate prototype values; the saved legacy catalog is intact.
			check((is_equal_approx(tables.row_reach[basic],1.55) and tables.row_windup_ms[basic]==620 and tables.row_recovery_ms[basic]==1000
				and is_equal_approx(tables.row_radius[basic],1.65) and is_equal_approx(tables.row_span[basic],0.72)),"exact Wickerthorn ground-stab prototype geometry and cadence")
			continue
		if entry.id=="willow":
			var grasp:int=tables.row(kind,Enums.Slot.SPECIAL)
			check(tables.species_directional_screen[kind]!=0 and tables.row_windup_ms[basic]==850 and tables.row_recovery_ms[basic]==500
				and tables.effect_kind[tables.row_effect_start[basic]]==Enums.Effect.SCREEN and tables.row_effect_count[basic]==1
				and tables.row_windup_ms[grasp]==650 and tables.row_cooldown_ms[grasp]==3900 and is_equal_approx(tables.row_radius[grasp],1.45)
				and tables.row_effect_count[grasp]==1 and tables.effect_kind[tables.row_effect_start[grasp]]==Enums.Effect.ROOT and tables.effect_duration_ms[tables.row_effect_start[grasp]]==900,
				"exact directional screen and independent damage-free grasp")
			continue
		if entry.id=="ashen_hart":
			# The legacy catalog still serves unmarked saved/ordinary scouts.
			check(is_equal_approx(tables.row_reach[basic],2.30) and is_equal_approx(tables.row_radius[basic],2.60)
				and is_equal_approx(tables.row_span[basic],2.32) and tables.row_windup_ms[basic]==int(entry.windup)
				and tables.row_recovery_ms[basic]==int(entry.recovery),"exact Cinderbole grounded bough-sweep geometry and cadence")
			var blast:int=tables.row(kind,Enums.Slot.SPECIAL)
			var pressure:Dictionary=tables.species_health_pressure[kind]
			check(tables.row_shape[blast]==Enums.Shape.CIRCLE and tables.row_anchor[blast]==Enums.Anchor.SELF and is_equal_approx(tables.row_radius[blast],3.2) and tables.row_windup_ms[blast]==1600 and pressure.thresholds.size()==2 and pressure.spacing>2.0*pressure.radius,"Cinderbole dedicated warned blast and gapped short-lived pressure")
			continue
		if entry.id=="hollowback":
			var right:int=tables.row(kind,Enums.Slot.SPECIAL)
			check(is_equal_approx(tables.row_reach[basic],2.25) and is_equal_approx(tables.row_radius[basic],2.40)
				and is_equal_approx(tables.row_span[basic],1.35) and tables.row_windup_ms[basic]==850
				and tables.row_recovery_ms[basic]==1150 and tables.row_cooldown_ms[basic]==3400
				and is_equal_approx(tables.row_radius[right],2.40) and is_equal_approx(tables.row_span[right],1.35)
				and tables.row_windup_ms[right]==800 and tables.row_recovery_ms[right]==1450
				and tables.row_cooldown_ms[right]==3000 and tables.species_phase_shell[kind]!=0 and tables.species_sequence[kind]==PackedInt32Array([Enums.Slot.BASIC,Enums.Slot.SPECIAL]),"exact Coilpod conditional shell, success-gated tendril geometry, recovery and cooldowns")
			continue
		if entry.id=="seamroot":
			var lash:int=tables.row(kind,Enums.Slot.SPECIAL)
			check(tables.row_certified_landing[basic]!=0 and tables.species_sequence[kind]==PackedInt32Array([Enums.Slot.BASIC,Enums.Slot.SPECIAL]) and tables.row_anchor[basic]==Enums.Anchor.LANDING and is_equal_approx(tables.row_radius[basic],1.0) and tables.row_cooldown_ms[basic]==5800 and is_equal_approx(tables.row_radius[lash],2.8) and is_equal_approx(tables.row_span[lash],2.35) and tables.row_windup_ms[lash]==1050 and tables.row_recovery_ms[lash]==1600,"Seamroot exact certified landing circle, sequence and independently warned arc")
			continue
		if entry.id=="spore_widow":
			var effect:int=tables.row_effect_start[basic]
			var runner:Dictionary=tables.row_runner[basic]
			check(is_equal_approx(tables.row_reach[basic],4.20) and is_equal_approx(tables.row_width[basic],.56)
				and tables.row_shape[basic]==Enums.Shape.LINE and tables.row_cooldown_ms[basic]==3600
				and tables.effect_kind[effect]==Enums.Effect.DAMAGE and runner.advance_ms==900
				and runner.settled_ms==2000 and runner.retract_ms==650 and is_equal_approx(float(runner.length),3.7),
				"exact Thornweft connected path, timed front, settled and retraction contract")
			continue
		if entry.id=="root_choir":
			var chain:int=tables.row(kind,Enums.Slot.SIGNATURE)
			var charged:int=tables.row(kind,Enums.Slot.SPECIAL)
			check(is_equal_approx(tables.row_reach[basic],4.20) and is_equal_approx(tables.row_radius[basic],4.20)
				and is_equal_approx(tables.row_span[basic],1.25) and tables.row_windup_ms[basic]==int(entry.windup)
				and tables.row_recovery_ms[basic]==int(entry.recovery) and tables.row_cooldown_ms[basic]==3800
				and float(tables.row_relay[basic].extension)==2.4 and tables.row_relay[chain].chain_count==3 and tables.row_windup_ms[chain]==720 and tables.row_recovery_ms[chain]==650
				and is_equal_approx(tables.row_radius[charged],5.10) and is_equal_approx(tables.row_span[charged],1.80),
				"exact Chorusreed directed, charged and three independent relay-capable beats")
			continue
		if entry.id=="glasscap":
			var link:int=tables.row(kind,Enums.Slot.COUNTER)
			check(tables.row_manifest[basic].mode=="spell" and is_equal_approx(float(tables.row_manifest[basic].copy_hp_fraction),.25) and tables.row_manifest[link].mode=="link" and is_equal_approx(tables.row_width[link],.65) and tables.row_windup_ms[link]==1750 and tables.row_cooldown_ms[link]==4500,"real Wiltshade spell and independently available linked manifestation contract")
			continue
		if entry.id=="broodmother":
			check(is_equal_approx(tables.row_reach[basic],7.0) and tables.row_delivery[basic]==Enums.Delivery.SUMMON and tables.row_cooldown_ms[basic]==4000 and tables.row_windup_ms[basic]==int(entry.windup) and tables.row_recovery_ms[basic]==int(entry.recovery),"Sporemidden holds longer initiation range and the original hatch tell/recovery with independent cooldown")
			continue
		if entry.id=="stalkling":
			check(tables.row_certified_landing[basic]!=0 and tables.row_anchor[basic]==Enums.Anchor.LANDING and is_equal_approx(tables.row_reach[basic],3.0) and is_equal_approx(tables.row_radius[basic],.65) and tables.row_windup_ms[basic]==850 and tables.row_recovery_ms[basic]==1250 and tables.row_cooldown_ms[basic]==2400,"Stalkling has an independently authored certified lunge")
			continue
		if entry.id=="pallbearer":
			check(tables.row_revival[basic]=={"reach":5.0,"cost_fraction":.20,"restore_fraction":.35} and is_equal_approx(tables.row_reach[basic],6.5) and tables.row_windup_ms[basic]==int(entry.windup) and tables.row_recovery_ms[basic]==int(entry.recovery) and tables.row_cooldown_ms[basic]==4800 and tables.row_mana_cost[basic]==25,"Gravegraft captures one true corpse and always spends the explicit self-health fraction on accepted restoration")
			continue
		if entry.id=="wasp":
			var ring:int=tables.row(kind,Enums.Slot.SPECIAL)
			check(tables.row_delivery[basic]==Enums.Delivery.LEAP and tables.row_anchor[basic]==Enums.Anchor.LANDING
				and tables.species_layer[kind]==Enums.Layer.AIR and tables.row_sight[basic]==Enums.Sight.COMBAT and tables.species_stationary_followup[kind]!=0 and tables.row_certified_landing[basic]!=0
				and is_equal_approx(tables.row_reach[basic],3.40) and is_equal_approx(tables.row_radius[basic],1.15)
				and tables.row_windup_ms[basic]==1050 and tables.row_recovery_ms[basic]==1300 and tables.row_cooldown_ms[basic]==3600
				and tables.row_shape[ring]==Enums.Shape.SPOTS and tables.row_area_count[ring]==8 and is_equal_approx(tables.row_spot_radius[ring],.75)
				and tables.row_windup_ms[ring]==850 and tables.row_recovery_ms[ring]==1400 and tables.row_cooldown_ms[ring]==4000,
				"exact Huskwhorl certified drop and stationary follow-up with connected clear-center spots")
			continue
		if entry.id=="nightbloom":
			var second:int=tables.row(kind,Enums.Slot.SPECIAL)
			var first_effect:int=tables.row_effect_start[basic]
			var second_effect:int=tables.row_effect_start[second]
			check(tables.has_ability(second) and tables.row_shape[basic]==Enums.Shape.SPOTS and tables.row_shape[second]==Enums.Shape.SPOTS
				and tables.row_area_count[basic]==1 and tables.row_area_count[second]==1
				and is_equal_approx(tables.row_spot_radius[basic],1.45) and is_equal_approx(tables.row_spot_radius[second],1.45)
				and tables.row_recovery_ms[basic]==int(entry.recovery) and tables.row_recovery_ms[second]==int(entry.recovery)
				and tables.row_cooldown_ms[basic]==4800 and tables.row_cooldown_ms[second]==4800
				and tables.effect_duration_ms[first_effect]==16 and tables.effect_duration_ms[second_effect]==16
				and tables.effect_delay_ms[first_effect]==500 and tables.effect_delay_ms[second_effect]==500,
				"Nightbloom two separate one-tick delayed impacts retain the authored mark and recovery")
		if entry.id=="colossus":
			var center:int=tables.row(kind,Enums.Slot.SPECIAL)
			var wave:int=tables.row_effect_start[center]+1
			check(tables.has_ability(center) and tables.row_shape[center]==Enums.Shape.CIRCLE and tables.row_anchor[center]==Enums.Anchor.TARGET
				and is_equal_approx(tables.row_radius[center],1.65) and is_equal_approx(tables.row_reach[center],1.7)
				and tables.row_windup_ms[center]==1750 and tables.row_recovery_ms[center]==2900 and tables.row_cooldown_ms[basic]==6200 and tables.row_cooldown_ms[center]==6200
				and tables.row_effect_count[center]==2 and is_equal_approx(tables.effect_scale[tables.row_effect_start[center]],1.55)
				and tables.effect_kind[wave]==Enums.Effect.WAVE and is_equal_approx(tables.effect_radius[wave],4.10) and tables.effect_duration_ms[wave]==700 and is_equal_approx(tables.effect_scale[wave],.60),
				"Rootwrought independent heavy center and weaker expanding band retain their exact authored geometry and timing")
		if kind not in [3, 10, 15, 19] and not is_equal_approx(tables.row_reach[basic], float(entry.range)):
			mismatched.append("%s range" % entry.id)
		if tables.row_windup_ms[basic] != int(entry.windup):
			mismatched.append("%s windup" % entry.id)
		if tables.row_recovery_ms[basic] < int(entry.recovery):
			mismatched.append("%s recovery" % entry.id)
	check(mismatched.is_empty(), "basic abilities inherit catalog range, wind-up and recovery %s" % mismatched)
	check(tables.row_recovery_ms[tables.row(2, Enums.Slot.BASIC)] == int(Catalog.get_kind(2).recovery) + 300, "authored recovery bonuses add to the catalog value")
	check(tables.row_windup_ms[tables.row(15, Enums.Slot.SIGNATURE)] == int(Catalog.get_kind(15).windup) + 380, "authored wind-up bonuses add to the catalog value")
	check(tables.row_flags[tables.row(0, Enums.Slot.SIGNATURE)] & Tables.ROW_RADIUS_GROWS != 0, "catalog radii grow with mutations")
	check(tables.row_flags[tables.row(0,Enums.Slot.BASIC)] & Tables.ROW_RADIUS_GROWS==0,"Brambleknot's marked roll uses its authored capsule")
	check(tables.row_flags[tables.row(13, Enums.Slot.BASIC)] & Tables.ROW_RADIUS_GROWS == 0, "authored radii do not grow with mutations")
	check(is_equal_approx(tables.species_sight[0], float(preload("res://game_balance.gd").values.combat.aggro_radius)), "catalog sight uses the shared aggro radius")


func check_kits(definitions, tables) -> void:
	check(definitions.species[1].sequence==PackedInt32Array([Enums.Slot.BASIC,Enums.Slot.SPECIAL]) and tables.species_sequence[1]==definitions.species[1].sequence,
		"Nightbloom sequence is compiled from its two existing base slots")
	check(not tables.has_ability(tables.row(4, Enums.Slot.COUNTER)), "a species without a learned response has an empty counter slot")
	check(tables.has_ability(tables.row(16, Enums.Slot.SPECIAL)), "the Graft Thief's loot grab sits in its special slot")
	var supports_ok := true
	for kind in tables.species_count:
		var has_fallback: bool = tables.has_ability(tables.fallback_row[kind])
		if has_fallback != Catalog.is_support(kind):
			supports_ok = false
	check(supports_ok, "exactly the support species have an escort-less fallback attack")
	check(is_equal_approx(tables.row_reach[tables.fallback_row[3]], 1.15), "the support fallback keeps the legacy desperate reach")
	var summon_ok := false
	var start: int = tables.row_effect_start[tables.row(9, Enums.Slot.BASIC)]
	for index in tables.row_effect_count[tables.row(9, Enums.Slot.BASIC)]:
		summon_ok = summon_ok or (tables.effect_kind[start + index] == Enums.Effect.SUMMON and Catalog.get_kind(tables.effect_species[start + index]).id=="stalkling")
	check(summon_ok, "Sporemidden hatches resolve to an encounter-only Stalkling species index")
	var flying := PackedStringArray()
	for kind in tables.species_count:
		if tables.species_layer[kind] == Enums.Layer.AIR:
			flying.append(str(Catalog.get_kind(kind).id))
	check(flying == PackedStringArray(["wasp"]), "the hovering species fly; grounded Blightbell does not %s" % flying)


func check_mutations(tables) -> void:
	check(is_equal_approx(tables.mutation_speed_scale[3], Catalog.MOBILITY_SPEED_SCALE), "Mobility speed matches the shared catalog value")
	check(is_equal_approx(tables.mutation_speed_scale[4], Catalog.JUVENILE_SPEED_SCALE), "Juvenile speed matches the shared catalog value")
	check(is_equal_approx(tables.mutation_range_bonus[0], Pool.REACH_BONUS), "Reach range bonus matches the legacy value")
	check(tables.mutation_armour[1] == 1, "Bark grants armour")
	check(tables.mutation_enables[3] & (1 << Enums.Movement.VAULT) != 0, "Mobility enables the cover vault")


func check_movement(definitions, tables) -> void:
	var wrong := PackedStringArray()
	for kind in tables.species_count:
		var entry := Catalog.get_kind(kind)
		# The grounded Hookthief, Cinderbole and Seamroot omit legacy species vaults;
		# other still-legacy species retain the matching movement definitions.
		var legacy_vault: bool = Attacks.VAULT_ROLES.has(str(entry.role)) and not entry.get("boss", false) and not entry.get("summoned_only",false) and entry.id not in ["graft_thief","ashen_hart","seamroot"]
		if legacy_vault != (tables.species_movement[kind] & (1 << Enums.Movement.VAULT) != 0):
			wrong.append(str(entry.id))
	check(wrong.is_empty(), "exactly the legacy vault roles can vault %s" % wrong)
	check(tables.vault_windup_ms == Attacks.VAULT_WINDUP, "the vault wind-up matches the legacy value")


func check_compile(definitions) -> void:
	var started := Time.get_ticks_usec()
	var fresh := Loader.load_files(Loader.ABILITIES_PATH, Loader.SPECIES_PATH, Loader.MODIFIERS_PATH, Catalog.combat_all())
	var first = Tables.compile(fresh, 11.5)
	var elapsed_ms := (Time.get_ticks_usec() - started) / 1000.0
	var second = Tables.compile(Loader.load_files(Loader.ABILITIES_PATH, Loader.SPECIES_PATH, Loader.MODIFIERS_PATH, Catalog.combat_all()), 11.5)
	check(first.fingerprint() == second.fingerprint(), "compiling the same data twice gives identical tables")
	check(elapsed_ms < COMPILE_BUDGET_MS, "loading and compiling takes %.1f ms, under %d ms" % [elapsed_ms, COMPILE_BUDGET_MS])
	check(first.row_count == first.species_count * Enums.SLOTS + first.species_count, "every species has four slot rows and a fallback row")
	print("DEFINITIONS ", JSON.stringify({"species": first.species_count, "abilities": definitions.abilities.size(), "rows": first.row_count,
		"effects": first.effect_kind.size(), "compile_ms": snappedf(elapsed_ms, 0.01)}))


## Each broken document must be refused with an error naming the problem.
func check_rejections() -> void:
	var cases := {
		"an unknown ability field": ["unknown field", func(a, _s, _m): a.abilities[0]["windup"] = 700],
		"a kit naming a missing ability": ["unknown ability", func(_a, s, _m): s.species[0].kit.basic = "no_such_ability"],
		"a duplicate ability id": ["used twice", func(a, _s, _m): a.abilities.append(a.abilities[0].duplicate(true))],
		"an ability in the wrong slot": ["sits in the basic slot", func(_a, s, _m): s.species[0].kit.basic = "rootbound_bark_guard"],
		"a missing catalog species": ["has no framework entry", func(_a, s, _m): s.species.remove_at(0)],
		"a mutation bit that disagrees with the catalog": ["but the catalog uses", func(_a, _s, m): m.mutations[0].bit = 2],
		"an unknown handler": ["unknown handler", func(a, _s, _m): a.abilities[1]["handler"] = "no_such_handler"],
		"a minimum range above the range": ["larger than", func(a, _s, _m): a.abilities[0]["range_min"] = 9.0; a.abilities[0]["range"] = 2.0],
		"a signature without an unlock rule": ["need an unlock rule", func(a, _s, _m): a.abilities[1].erase("unlock")],
		"a non-hovering species that flies": ["hover", func(_a, s, _m): s.species[0].traits.layer = "air"],
		"an unknown shape kind": ["expected one of", func(a, _s, _m): a.abilities[0].shape.kind = "cone"],
		"a wrong schema version": ["version must be", func(a, _s, _m): a.version = 2],
		"a motion with mismatched cap and lane": ["motion requires",func(a,_s,_m):a.abilities[0].shape.radius=.9],
		"a motion with an unrelated effect": ["motion requires",func(a,_s,_m):a.abilities[0].effects.append({"kind":"damage"})],
		"an out-of-order base sequence": ["base sequence must be", func(_a,s,_m):s.species[1].sequence=["special","basic"]],
		"a repeated sequence slot": ["repeated slot", func(_a,s,_m):s.species[1].sequence=["basic","basic"]],
		"a sequence with a missing slot": ["must have an ability", func(_a,s,_m):s.species[0].sequence=["basic","special"]],
		"a sequence conflicting with support fallback": ["cannot replace the support fallback", func(_a,s,_m):s.species[3].sequence=["basic","special"]],
		"a shell without its two-phase sequence": ["phase shell requires",func(_a,s,_m):s.species[11].erase("sequence")],
		"a certified landing on a moving damage lane": ["a certified landing requires",func(a,_s,_m):a.abilities[0].certified_landing=true],
	}
	var base: Array = []
	for path in [Loader.ABILITIES_PATH, Loader.SPECIES_PATH, Loader.MODIFIERS_PATH]:
		base.append(JSON.parse_string(FileAccess.get_file_as_string(path)))
	for label in cases:
		var abilities: Dictionary = base[0].duplicate(true)
		var species: Dictionary = base[1].duplicate(true)
		var modifiers: Dictionary = base[2].duplicate(true)
		cases[label][1].call(abilities, species, modifiers)
		var result := Loader.parse(abilities, species, modifiers, Catalog.combat_all())
		var named := false
		for error in result.errors:
			named = named or error.contains(cases[label][0])
		check(not result.ok() and named, "rejects %s with a matching error" % label)
		if not named:
			print("  errors: ", result.errors)
