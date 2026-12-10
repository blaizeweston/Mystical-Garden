extends RefCounted

const Participation = preload("res://expedition_participation.gd")
## The host's per-player ledger owns all purchased expedition improvements.
const STATE := "expedition_grafts"
const SERIAL := &"graft_run_serial"
const COMMAND := "graft_buy:"
const EXPIRED := "That altar offer expired. Check the current choices."
const Parts = preload("res://weapon_parts.gd")
const Items = preload("res://item_catalog.gd")
const Enemies = preload("res://enemy_catalog.gd")
const Balance = preload("res://class_skill_balance.gd")

const PLAYTEST := {"purchase_limit": 6, "cost": 1}
const REINFORCEMENTS := {
	"strike": {"name":"Honed Edge", "stat":"damage", "amount":3, "cap":12,
		"text":"Add 3 damage to your basic attack roll.", "detail":"Applies before weapon delivery and mitigation. The graft bonus is capped at +12 damage. It stacks with active weapon cards."},
	"health": {"name":"Reinforced Frame", "stat":"health", "amount":5, "cap":40,
		"text":"Gain up to 5 Max HP without healing.", "detail":"Shares the +40 HP native capacity limit with other native bonuses. Existing revive loss and separately sourced health effects still apply."},
	"cooldown": {"name":"Quickened Ritual", "stat":"cooldown", "amount":250, "cap":900,
		"text":"Start native class ability cooldowns up to 0.25 s shorter.", "detail":"Up to 0.9 s total from grafting. A timer already running keeps its deadline."},
	"reach": {"name":"Extended Reach", "stat":"reach", "amount":20, "cap":60,
		"text":"Extend basic attack reach by 0.20 m.", "detail":"Up to +0.60 m from grafting. Applies to the weapon’s real hit geometry and projectile range. Cover still applies."},
}
const ADAPTATIONS := {
	"silken_link": {"name":"Thornweft Link", "item":"monster_14", "source":"monster:spore_widow",
		"text":"A basic hit links to a nearby visible enemy for half your strike roll.",
		"detail":"One other target within 3 m. Damage lands after 0.14 s, with at least 0.12 s between accepted links."},
	"prismatic_echo": {"name":"Wiltshade Echo", "item":"monster_18", "source":"monster:glasscap",
		"text":"Every third qualifying basic hit primes an Echo against another enemy.",
		"detail":"One visible target within 3 m takes half your strike roll after 0.24 s. An Echo stays ready until it finds a target and a queue slot."},
	"chorus_pulse": {"name":"Chorus Node", "item":"monster_19", "source":"monster:root_choir",
		"text":"Every fourth qualifying basic hit primes a pulse for 10 damage to nearby enemies.",
		"detail":"After 0.18 s, the pulse strikes each other eligible enemy within 3.2 m of impact and in clear sight. One pulse stays ready until it can be scheduled."},
	"funeral_charges": {"name":"Funeral Petal", "item":"monster_15", "source":"monster:pallbearer",
		"text":"Earn a Death Charge on an eligible basic-attack kill. Spend one on a qualifying hit for +10 damage.",
		"detail":"One shared limit of three with Reaper’s Death’s Due. Class charges spend first. The graft’s charges reset when you fall or change floors. Summoned enemies grant no charges."},
	"cinder_field": {"name":"Emberwood Field", "item":"monster_17", "source":"monster:ashen_hart",
		"text":"A qualifying basic hit grows a field that deals 10 damage per pulse.",
		"detail":"A 1.8 m field lasts 2.6 s and pulses once per second. One active graft field per player, with at least 4 s between accepted fields."},
	"rootlet_attraction": {"name":"Grasping Rootlet", "item":"monster_16", "source":"monster:graft_thief",
		"text":"After the floor is cleared, draw available loose loot within 3.5 m.",
		"detail":"Requires clear ground between you and the item. Personal drops retain their owner. You still pick up the loot."},
	"coil_snare": {"name":"Coil Snare", "item":"monster_11", "source":"monster:hollowback",
		"text":"Your third basic hit in a row on one enemy roots it for 0.8 s.",
		"detail":"The enemy must survive the hit. Hits count again after a 4 s cooldown.",
		"contacts":3, "root_ms":800, "cooldown_ms":4000},
	"fern_ward": {"name":"Fern Ward", "item":"monster_5", "source":"monster:willow",
		"text":"An eligible basic-attack kill grants one Ward for 2 s while you have no Ward.",
		"detail":"6 s cooldown after a grant. Summoned enemies grant no Ward.",
		"ward_ms":2000, "cooldown_ms":6000},
	"bramble_hook": {"name":"Bramble Hook", "item":"monster_0", "source":"monster:rootbound",
		"text":"A basic hit pulls its target up to 0.8 m toward you.",
		"detail":"3 s cooldown. Enemies winding up an attack resist the pull.",
		"mode":"strike", "pull":0.8, "cooldown_ms":3000},
	"afterbloom": {"name":"Afterbloom", "item":"monster_1", "source":"monster:nightbloom",
		"text":"Every second basic hit leaves a spore that strikes the surviving target for 5 damage.",
		"detail":"The spore bursts after 0.4 s. Moving behind cover breaks the follow-up.",
		"mode":"burst", "pattern":"repeat", "contacts":2, "damage_hp":5, "delay_ms":400, "visual":"echo"},
	"mire_hold": {"name":"Clinging Mould", "item":"monster_2", "source":"monster:gallhorn",
		"text":"A basic hit within 2 m roots its target for 0.6 s.",
		"detail":"4 s cooldown. The target must survive the hit.",
		"mode":"root", "pattern":"contact", "radius":2.0, "root_ms":600, "cooldown_ms":4000},
	"pollen_mend": {"name":"Sheltering Pollen", "item":"monster_3", "source":"monster:bellcap",
		"text":"Every third basic hit heals you or a nearby traveler for 4 HP.",
		"detail":"Chooses the traveler missing the most HP within 3 m and in sight. Stays ready if everyone is healthy.",
		"mode":"mend", "contacts":3, "heal_hp":4, "radius":3.0},
	"wicker_punish": {"name":"Wicker Riposte", "item":"monster_4", "source":"monster:thornmaw",
		"text":"Basic hits deal 4 extra damage while an enemy winds up an attack.",
		"detail":"The bonus applies to the direct hit before enemy defenses.",
		"mode":"strike", "condition":"windup", "bonus_hp":4},
	"blight_patch": {"name":"Blightbed", "item":"monster_6", "source":"monster:orchid",
		"text":"A basic hit plants spores that deal 4 damage per pulse within 1.5 m.",
		"detail":"The bed lasts 2.2 s and pulses once per second. 5 s cooldown.",
		"mode":"field", "field":"growth", "radius":1.5, "duration_ms":2200, "power_hp":4, "cooldown_ms":5000},
	"timber_impact": {"name":"Timber Blow", "item":"monster_7", "source":"monster:colossus",
		"text":"A basic hit adds 0.9 m of knockback and 0.15 s of stagger.",
		"detail":"3.5 s cooldown. Heavy or anchored enemies resist displacement.",
		"mode":"strike", "knockback":0.9, "stagger":150, "cooldown_ms":3500},
	"shell_ring": {"name":"Shellwhorl", "item":"monster_8", "source":"monster:wasp",
		"text":"Every third basic hit strikes other enemies within 2 m of you for 5 damage.",
		"detail":"Only enemies in sight are struck. The ring stays ready until it can hit another enemy.",
		"mode":"burst", "pattern":"self_ring", "contacts":3, "radius":2.0, "damage_hp":5, "delay_ms":140, "visual":"chorus"},
	"brood_burst": {"name":"Broodburst", "item":"monster_9", "source":"monster:broodmother",
		"text":"A basic-attack kill scatters spores for 6 damage to up to two nearby enemies.",
		"detail":"Finds visible enemies within 2.8 m of the fallen target. Summoned kills cannot trigger it.",
		"mode":"burst", "pattern":"kill", "limit":2, "radius":2.8, "damage_hp":6, "delay_ms":200, "visual":"link"},
	"sprout_lunge": {"name":"Sprout Lunge", "item":"monster_10", "source":"monster:root_shepherd",
		"text":"Your basic attack deals 3 extra damage to an enemy at full health.",
		"detail":"Checks the enemy’s health on impact. The bonus applies before enemy defenses.",
		"mode":"strike", "condition":"fresh", "bonus_hp":3},
	"lantern_draw": {"name":"Lantern Draw", "item":"monster_12", "source":"monster:lantern_lure",
		"text":"A basic hit from at least 3 m away pulls the target up to 1.8 m toward you.",
		"detail":"4 s cooldown. Enemies winding up an attack resist the pull.",
		"mode":"strike", "min_range":3.0, "pull":1.8, "cooldown_ms":4000},
	"seam_lash": {"name":"Seam Lash", "item":"monster_13", "source":"monster:seamroot",
		"text":"A basic hit lashes through its target for 6 damage to one enemy behind it.",
		"detail":"Searches a 3 m lane past impact. Walls block the lash. 2 s cooldown.",
		"mode":"burst", "pattern":"lane", "limit":1, "radius":3.0, "lane_width":0.65,
		"damage_hp":6, "delay_ms":180, "cooldown_ms":2000, "visual":"link"},
	"orchard_anchor": {"name":"Orchard Stance", "item":"monster_20", "source":"monster:orchard",
		"text":"After standing still for 1 s, your basic hits deal 5 extra damage.",
		"detail":"Moving breaks the stance. Checks your footing when the hit lands.",
		"mode":"strike", "condition":"braced", "stationary_ms":1000, "bonus_hp":5},
	"drowned_spring": {"name":"Pearl Spring", "item":"monster_21", "source":"monster:drowned",
		"text":"A basic-attack kill opens a pool that heals nearby travelers and clears their movement slow.",
		"detail":"Each pulse heals 3–5 HP within 2.2 m. Lasts 2.5 s and pulses once per second. 6 s cooldown. Summoned kills grant no pool.",
		"mode":"field", "field":"tide", "on_kill":true, "radius":2.2, "duration_ms":2500, "power_hp":4, "cooldown_ms":6000},
	"spindle_bind": {"name":"Spindle Bind", "item":"monster_22", "source":"monster:matriarch",
		"text":"A basic hit roots one other enemy near your target for 1.2 s.",
		"detail":"Finds the nearest visible enemy within 3 m. 4 s cooldown on a successful bind.",
		"mode":"root", "pattern":"neighbor", "radius":3.0, "root_ms":1200, "cooldown_ms":4000},
	"bloom_corona": {"name":"Bloom Corona", "item":"monster_23", "source":"monster:nameless",
		"text":"A basic hit blooms for 8 damage to every other visible enemy near its target.",
		"detail":"Opens after 0.35 s within 3.5 m of impact. 5 s cooldown on a successful cast.",
		"mode":"burst", "pattern":"ring", "radius":3.5, "damage_hp":8, "delay_ms":350, "cooldown_ms":5000, "visual":"chorus"},
}


## Presentation copy stays outside the shared combat fingerprint.
const ADAPTATION_PREVIEWS := {
	"silken_link": {"trigger":"A basic hit lands with another visible enemy within 3 m.", "effect":"Link to the nearby enemy for half your strike roll."},
	"prismatic_echo": {"trigger":"Every third qualifying basic hit.", "effect":"Prime an Echo for half your strike roll against another visible enemy."},
	"chorus_pulse": {"trigger":"Every fourth qualifying basic hit.", "effect":"Prime a pulse that deals 10 damage to nearby enemies."},
	"funeral_charges": {"trigger":"An eligible basic-attack kill.", "effect":"Gain a Death Charge. Spend a charge on a qualifying hit for +10 damage."},
	"cinder_field": {"trigger":"A qualifying basic hit.", "effect":"Grow a field that deals 10 damage per pulse."},
	"rootlet_attraction": {"trigger":"The floor is cleared.", "effect":"Draw available loose loot within 3.5 m."},
	"coil_snare": {"trigger":"Three consecutive basic hits on one surviving enemy.", "effect":"Root it for 0.8 s. Fires once per 4 s."},
	"fern_ward": {"trigger":"An eligible basic-attack kill while you have no Ward.", "effect":"Gain a Ward for 2 s. Fires once per 6 s."},
}


class Ledger extends RefCounted:
	# Only accepting a purchase creates a successor. Save rollback can restore
	# the prior player slot by reference because that ledger never changes.
	var _identity: int
	var _receipts: Array[Dictionary] = []

	func _init(character_identity: int) -> void:
		_identity = character_identity

	func identity() -> int:
		return _identity

	func _used_at(floor_number: int) -> bool:
		return _receipts.any(func(receipt): return receipt.floor == floor_number)

	func details(floor_number: int) -> Dictionary:
		return {"run":_identity, "floor":floor_number, "revision":_receipts.size(),
			"remaining":maxi(0, int(PLAYTEST.purchase_limit) - _receipts.size()),
			"used":_used_at(floor_number), "limit":PLAYTEST.purchase_limit,
			"copies":_receipts.duplicate(true)}

	func resolution() -> Dictionary:
		# Detached acquisition counts, derived from these same receipts.
		var result := {"bonuses":{}, "adaptations":[], "owned":{}}
		for receipt in _receipts:
			_apply_improvement(result, receipt.id)
			result.owned[receipt.id] = int(result.owned.get(receipt.id, 0)) + 1
		return result

	func _quote(id: String, before: Dictionary, project_stats: Callable) -> Dictionary:
		if ADAPTATIONS.has(id):
			var owned := _receipts.any(func(receipt): return receipt.id == id)
			return {"reason":"Already acquired this expedition." if owned else "", "comparison":[]}
		var projected := resolution()
		_apply_improvement(projected, id)
		var after: Dictionary = project_stats.call(projected)
		var stat: String = REINFORCEMENTS[id].stat
		var reason := "Your build is at this improvement's effective limit." if before[stat] == after[stat] else ""
		return {"reason":reason, "comparison":_comparison(stat, before[stat], after[stat]), "health":after.health}

	func altar_view(floor_number: int, carried: Array, status: String, project_stats: Callable) -> Dictionary:
		var data := details(floor_number)
		data.status = status
		data.options = []
		data.materials = []
		for part in range(1, Parts.DEFINITIONS.size()):
			if int(carried[part]) > 0 and Parts.is_monster(part) and not Enemies.get_kind(Parts.DEFINITIONS[part].monster).get("boss",false):
				data.materials.append(_material_row(part, int(carried[part])))
		var current: Dictionary = project_stats.call(resolution())
		for id in REINFORCEMENTS.keys() + ADAPTATIONS.keys():
			var unique := ADAPTATIONS.has(id)
			var definition: Dictionary = ADAPTATIONS[id] if unique else REINFORCEMENTS[id]
			var count := _receipts.filter(func(receipt): return receipt.id == id).size()
			var part := _material_part(definition.item, false) if unique else 0
			if unique and count == 0 and int(carried[part]) < int(PLAYTEST.cost):
				continue
			var quote := _quote(id, current, project_stats)
			var comparison: Array = quote.comparison
			var row := {"id":id, "name":definition.name, "unique":unique, "text":definition.text, "detail":definition.detail,
				"values":_change_text(comparison), "comparison":comparison, "reason":quote.reason, "count":count}
			if unique:
				row.merge(ADAPTATION_PREVIEWS.get(id,{}))
				row.material = _material_row(part, int(carried[part]))
			data.options.append(row)
		return data

	# An accepted plan carries all data the host needs for one synchronous
	# trophy debit and ledger replacement. A refused plan carries only feedback.
	func plan_purchase(request_data: Dictionary, floor_number: int, carried: Array, project_stats: Callable) -> Dictionary:
		if request_data.run != _identity or request_data.floor != floor_number:
			return {"message":EXPIRED}
		if _used_at(floor_number):
			return {"message":"You already used this altar."}
		if request_data.revision != _receipts.size():
			return {"message":"Your improvements changed. Review the current choices."}
		if _receipts.size() >= int(PLAYTEST.purchase_limit):
			return {"message":"You used all graft purchases for this expedition."}
		var id: String = request_data.id
		var item: String = request_data.item
		var unique := ADAPTATIONS.has(id)
		if not unique and not REINFORCEMENTS.has(id):
			return {"message":"That improvement is unavailable."}
		if unique and item != ADAPTATIONS[id].item:
			return {"message":"This adaptation needs its matching trophy."}
		var part := _material_part(item, not unique)
		if part == 0 or int(carried[part]) < int(PLAYTEST.cost):
			return {"message":"You need the selected trophy in your carried inventory."}
		var current: Dictionary = {} if unique else project_stats.call(resolution())
		var quote := _quote(id, current, project_stats)
		if not str(quote.reason).is_empty():
			return {"message":quote.reason}

		var receipt := {"id":id, "item":item, "floor":floor_number, "serial":_receipts.size()+1}
		var next := Ledger.new(_identity)
		next._receipts.assign(_receipts)
		next._receipts.append(receipt)
		var definition: Dictionary = ADAPTATIONS[id] if unique else REINFORCEMENTS[id]
		var result := {"ledger":next, "receipt":receipt.duplicate(), "part":part, "cost":PLAYTEST.cost,
			"message":"%s acquired for this expedition." % definition.name}
		if id == "health":
			result.health = quote.health
		return result


	static func _apply_improvement(result: Dictionary, id: String) -> void:
		if REINFORCEMENTS.has(id):
			var definition: Dictionary = REINFORCEMENTS[id]
			var stat: String = definition.stat
			var bonuses: Dictionary = result.bonuses
			bonuses[stat] = mini(int(definition.cap), int(bonuses.get(stat, 0)) + int(definition.amount))
		elif ADAPTATIONS.has(id):
			result.adaptations.append(ADAPTATIONS[id].source)


	static func _timing(milliseconds: int) -> String:
		return ("%.3f" % (milliseconds / 1000.0)).rstrip("0").trim_suffix(".") + " s"


	static func _comparison(stat: String, before: Variant, after: Variant) -> Array[Dictionary]:
		match stat:
			"cooldown":
				var rows: Array[Dictionary] = []
				for index in before.size():
					rows.append({"label":before[index].name,"before":_timing(before[index].time),"after":_timing(after[index].time)})
				return rows
			"reach":
				return [{"label":"Reach","before":"%.2f m" % (before / 100.0),"after":"%.2f m" % (after / 100.0)}]
			"damage":
				return [{"label":"Basic attack damage","before":Balance.Preview.range_label(before),"after":Balance.Preview.range_label(after)}]
			_:
				return [{"label":"Max HP","before":str(before),"after":str(after)}]


	static func _change_text(rows: Array) -> String:
		var lines: PackedStringArray = []
		for row: Dictionary in rows: lines.append("%s  %s → %s" % [row.label,row.before,row.after])
		return "
".join(lines)


	static func _material_part(item: String, ordinary: bool) -> int:
		var part := int(Items.get_item(item).get("legacy_part", 0))
		if not Parts.is_monster(part) or Parts.DEFINITIONS[part].item_id != item:
			return 0
		if ordinary and Enemies.get_kind(int(Parts.DEFINITIONS[part].monster)).get("boss", false):
			return 0
		return part


	static func _material_row(part: int, carried: int) -> Dictionary:
		var source := str(Enemies.get_kind(int(Parts.DEFINITIONS[part].monster)).name) if Parts.is_monster(part) else ""
		return {"id":Parts.DEFINITIONS[part].item_id, "name":Parts.part_name(part),
			"source":source, "carried":carried, "cost":PLAYTEST.cost}


static func active_ledger(player: Dictionary) -> Ledger:
	return player.get(STATE) if Participation.is_wild(player) else null


static func run_identity(player: Dictionary) -> int:
	var ledger := active_ledger(player)
	return ledger.identity() if ledger != null else -1


static func owner_details(player: Dictionary, floor_number: int) -> Dictionary:
	var ledger := active_ledger(player)
	return ledger.details(floor_number) if ledger != null else {}


static func tune_native(stats: Dictionary, improvements: Dictionary) -> void:
	var bonuses: Dictionary = improvements.get("bonuses", {})
	if bonuses.has("health"):
		stats.max_health = float(stats.get("max_health", 0)) + float(bonuses.health) / Balance.Preview.scale()
	if bonuses.has("cooldown"):
		stats.skill_cooldown = int(stats.get("skill_cooldown", 0)) + int(bonuses.cooldown)
	if "monster:graft_thief" in improvements.get("adaptations", []):
		stats.loot_attract = 3.5


static func tune_basic(stats: Dictionary) -> void:
	var bonuses: Dictionary = stats.get("affinity_build", {}).get("improvements", {}).get("bonuses", {})
	stats.damage = float(stats.damage) + float(bonuses.get("damage", 0)) / Balance.Preview.scale()
	stats.reach = float(stats.reach) + float(bonuses.get("reach", 0)) / 100.0


static func request(data: Dictionary, id: String, material: String) -> String:
	return COMMAND + JSON.stringify({"run":data.run, "floor":data.floor, "revision":data.revision, "id":id, "item":material})


static func decode_request(action: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(action.trim_prefix(COMMAND)) != OK or not parser.data is Dictionary:
		return {}
	var request_data: Dictionary = parser.data
	for field in ["run", "floor", "revision"]:
		var value: Variant = request_data.get(field)
		if not (value is int or value is float) or not is_finite(float(value)) or floorf(float(value)) != float(value):
			return {}
	if not request_data.get("id") is String or not request_data.get("item") is String:
		return {}
	return request_data


static func adaptation_for_item(item: String) -> Dictionary:
	for adaptation: Dictionary in ADAPTATIONS.values():
		if adaptation.item == item:
			return adaptation
	return {}
