extends RefCounted
## Contributions are frozen at ordinary attack admission. Contacts below use the native
## target order, aim, release timing and receipt of that same attack.
const DEFINITIONS := {
	"bulwark_root_fence": {
		"title": "Root Fence", "scope": "weapon", "policy": "stackable",
		"trigger": "Shield crescent hit", "consumer": ["res://warden_ranger_cards.gd", "melee_contact"],
		"requires": {"all": [{"weapon": "0_0"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "bulwark_root_fence_cm", "label": "Shield push",
		"values": [20, 30, 40, 50], "unit": "cm", "limit": 3,
		"description": "The Living Bulwark pushes enemies an extra %s m.",
		"detail": "Repeated pulses can keep a crowd outside your shield. Heavy enemies resist the push.",
	},
	"bulwark_thicket_teeth": {
		"title": "Thicket Teeth", "scope": "weapon", "policy": "stackable",
		"trigger": "Shield crescent catches a group", "consumer": ["res://warden_ranger_cards.gd", "melee_contact"],
		"requires": {"all": [{"weapon": "0_0"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "bulwark_thicket_teeth_hp",
		"values": [3, 5, 7, 9], "unit": "hp", "limit": 3,
		"description": "When your shield hits a group, every enemy after the nearest takes +%s damage.",
		"detail": "Each pulse counts its own targets, starting with the closest enemy in the crescent.",
	},
	"spear_longthorn": {
		"title": "Longthorn", "scope": "weapon", "policy": "stackable",
		"trigger": "Briar Spear thrust begins", "consumer": ["res://warden_ranger_cards.gd", "spear_reach"],
		"requires": {"all": [{"weapon": "0_1"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "spear_longthorn_cm", "label": "Thrust reach",
		"values": [30, 45, 60, 75], "unit": "cm", "limit": 3,
		"description": "Briar Spear thrusts reach an extra %s m.",
		"detail": "Only the straight thrust gains reach. Your next attack still sweeps.",
	},
	"spear_reaping_bough": {
		"title": "Reaping Bough", "scope": "weapon", "policy": "stackable",
		"trigger": "Briar Spear sweep hits", "consumer": ["res://warden_ranger_cards.gd", "melee_contact"],
		"requires": {"all": [{"weapon": "0_1"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "spear_reaping_bough_ms", "label": "Root duration",
		"values": [250, 375, 500, 625], "unit": "ms", "limit": 3,
		"description": "Briar Spear sweeps root enemies for %s s.",
		"detail": "Catch enemies with the sweep, then use the next thrust to keep them at a distance.",
	},
	"maul_heartquake": {
		"title": "Heartquake", "scope": "weapon", "policy": "stackable",
		"trigger": "Fully charged Maul hit", "consumer": ["res://warden_ranger_cards.gd", "melee_contact"],
		"requires": {"all": [{"weapon": "0_2"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "maul_heartquake_cm", "label": "Charged push",
		"values": [40, 55, 70, 85], "unit": "cm", "limit": 3,
		"description": "A fully charged Maul pushes enemies an extra %s m.",
		"detail": "Hold the Maul until it finishes charging. Heavy enemies resist the push.",
	},
	"maul_quick_hew": {
		"title": "Quick Hew", "scope": "weapon", "policy": "stackable",
		"trigger": "Quick Maul hit", "consumer": ["res://warden_ranger_cards.gd", "melee_contact"],
		"requires": {"all": [{"weapon": "0_2"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "maul_quick_hew_hp",
		"values": [3, 5, 7, 9], "unit": "hp", "limit": 3,
		"description": "Release the Maul below half charge to deal +%s damage.",
		"detail": "A tap qualifies. The bonus ends when the Maul reaches half charge.",
	},
	"bow_briar_pin": {
		"title": "Briar Pin", "scope": "weapon", "policy": "stackable",
		"trigger": "Timed Vine Bow release hits", "consumer": ["res://warden_ranger_cards.gd", "ray_contact"],
		"requires": {"all": [{"weapon": "2_0"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "bow_briar_pin_ms", "label": "Root duration",
		"values": [300, 450, 600, 750], "unit": "ms", "limit": 3,
		"description": "A well-timed Vine Bow shot roots its target for %s s.",
		"detail": "Release during the bow's glow to pin the target. Holding past the glow misses the timing.",
	},
	"bow_snapthorn": {
		"title": "Snapthorn", "scope": "weapon", "policy": "stackable",
		"trigger": "Close-range quick arrow hits", "consumer": ["res://warden_ranger_cards.gd", "ray_contact"],
		"requires": {"all": [{"weapon": "2_0"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "bow_snapthorn_hp",
		"values": [4, 6, 8, 10], "unit": "hp", "limit": 3,
		"description": "Vine Bow shots below half draw deal +%s damage within 3 m.",
		"detail": "Tap or release early when an enemy closes in. Distance is measured from where you fired.",
	},
	"bow_twin_barbs": {
		"title": "Twin Barbs", "scope": "weapon", "policy": "unique",
		"trigger": "Briar Pin arrow hits a second body", "consumer": ["res://warden_ranger_cards.gd", "bow_targets"],
		"requires": {"all": [{"weapon": "2_0"}, {"capability": {"producer": "weapon", "id": "strike"}}, {"owned": {"kind": "card", "id": "bow_briar_pin"}}]}, "parameter": "bow_twin_barbs_unlock", "label": "Timed arrow piercing",
		"fixed": 1, "unit": "unlock", "limit": 1,
		"description": "Your Briar Pin arrow can pierce and pin a second enemy.",
		"detail": "Line up two enemies and release during the bow's glow. A solid barrier still stops the arrow.",
	},
	"arbalest_barkstop": {
		"title": "Barkstop", "scope": "weapon", "policy": "stackable",
		"trigger": "First Arbalest target struck", "consumer": ["res://warden_ranger_cards.gd", "ray_contact"],
		"requires": {"all": [{"weapon": "2_1"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "arbalest_barkstop_ms", "label": "First-target stagger",
		"values": [100, 175, 250, 325], "unit": "ms", "limit": 3,
		"description": "The first enemy hit by each Arbalest bolt staggers for an extra %s s.",
		"detail": "The bolt can still pierce enemies beyond the first.",
	},
	"arbalest_heartdrill": {
		"title": "Heartdrill", "scope": "weapon", "policy": "stackable",
		"trigger": "Arbalest bolt pierces its first target", "consumer": ["res://warden_ranger_cards.gd", "ray_contact"],
		"requires": {"all": [{"weapon": "2_1"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "arbalest_heartdrill_hp",
		"values": [3, 5, 7, 9], "unit": "hp", "limit": 3,
		"description": "After piercing its first enemy, an Arbalest bolt deals +%s damage to each enemy behind it.",
		"detail": "Line enemies up along the same bolt path. The first target takes the usual damage.",
	},
	"disc_farcast": {
		"title": "Farcast", "scope": "weapon", "policy": "stackable",
		"trigger": "Disc starts its outward flight", "consumer": ["res://warden_ranger_cards.gd", "disc_reach"],
		"requires": {"all": [{"weapon": "2_2"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "disc_farcast_cm", "label": "Disc reach",
		"values": [40, 60, 80, 100], "unit": "cm", "limit": 3,
		"description": "The Briar Disc flies %s m farther before it turns back.",
		"detail": "Move after throwing to bend the return path through another group. Terrain still clips both legs.",
	},
	"disc_homehook": {
		"title": "Homehook", "scope": "weapon", "policy": "stackable",
		"trigger": "Returning Disc hits an enemy", "consumer": ["res://warden_ranger_cards.gd", "ray_contact"],
		"requires": {"all": [{"weapon": "2_2"}, {"capability": {"producer": "weapon", "id": "strike"}}]}, "parameter": "disc_homehook_cm", "label": "Return pull",
		"values": [40, 55, 70, 85], "unit": "cm", "limit": 3,
		"description": "The returning Briar Disc draws enemies up to %s m toward you.",
		"detail": "The pull follows your current position. Enemies winding up an attack resist it.",
	},
}

const CAPTURE := "weapon_card_values"

static func spear_reach(stats: Dictionary, clip: String) -> float:
	if clip != "Attack_spear": return float(stats.reach)
	return float(stats.reach) + int(stats.get(CAPTURE, {}).get("spear_longthorn", 0)) / 100.0

static func disc_reach(stats: Dictionary) -> float:
	return float(stats.reach) + int(stats.get(CAPTURE, {}).get("disc_farcast", 0)) / 100.0

static func bow_targets(stats: Dictionary, timed: bool) -> int:
	var cards: Dictionary = stats.get(CAPTURE, {})
	return 2 if timed and cards.has("bow_briar_pin") and cards.has("bow_twin_barbs") else 1

static func melee_contact(form: String, hit: Dictionary, ordinal: int) -> void:
	var cards: Dictionary = hit.get(CAPTURE, {})
	if cards.is_empty() or hit.get("spirit_replica", false) or hit.get("trait_secondary", false): return
	match form:
		"bulwark":
			_apply(hit, cards, "bulwark_root_fence", "knockback")
			if ordinal > 1: _apply(hit, cards, "bulwark_thicket_teeth", "native_bonus_hp")
		"spear":
			if hit.get("weapon_variant") == "Attack_spear_sweep":
				_apply(hit, cards, "spear_reaping_bough", "weapon_card_root_ms")
		"hammer":
			var charge := float(hit.get("charge_fraction", 0.0))
			if charge >= 1.0: _apply(hit, cards, "maul_heartquake", "knockback")
			if charge < 0.5: _apply(hit, cards, "maul_quick_hew", "native_bonus_hp")

static func ray_contact(shot: Dictionary, hit: Dictionary, returning: bool, catch_at: Vector3) -> void:
	var cards: Dictionary = shot.stats.get(CAPTURE, {})
	if cards.is_empty() or shot.get("replica", false) or shot.get("ranger_secondary", false): return
	match str(shot.form):
		"bow":
			if shot.stats.get("timed_release", false): _apply(hit, cards, "bow_briar_pin", "weapon_card_root_ms")
			if float(shot.stats.get("charge_fraction", 0.0)) < 0.5 and float(hit.shot_distance) <= 3.0:
				_apply(hit, cards, "bow_snapthorn", "native_bonus_hp")
		"crossbow":
			if shot.hits.size() == 1: _apply(hit, cards, "arbalest_barkstop", "stagger")
			else: _apply(hit, cards, "arbalest_heartdrill", "native_bonus_hp")
		"ring":
			if returning and cards.has("disc_homehook"):
				_apply(hit, cards, "disc_homehook", "pull")
				hit.graft_pull_origin = catch_at

static func _apply(hit: Dictionary, cards: Dictionary, id: String, effect: String) -> void:
	if not cards.has(id): return
	if effect in ["knockback", "pull"]:
		hit[effect] = float(hit.get(effect, 0.0)) + int(cards[id]) / 100.0
	else:
		hit[effect] = int(hit.get(effect, 0)) + int(cards[id])
	hit.weapon_card_cue = id
	hit.weapon_card_pattern = effect

static func confirm(world: Node, target: int, hit: Dictionary, receipt: Dictionary, now: int) -> void:
	if not hit.has("weapon_card_cue") or int(receipt.get("applied_hp", 0)) <= 0: return
	var duration := int(hit.get("weapon_card_root_ms", 0))
	if duration > 0 and world.encounter.alive(target, int(receipt.token)):
		load("res://combat_status.gd").root(world, target, now + duration)
	var id: String = hit.weapon_card_cue
	var point: Vector3 = receipt.point
	var warden := id.begins_with("bulwark") or id.begins_with("maul") or id.begins_with("spear")
	var shade := Color("#cfb479") if warden else Color("#a7cf79")
	world.emit_combat_event("proc", DEFINITIONS[id].title.to_lower().replace(" ", "_"),
			point, point, 0.28, shade, 0.52, target,
			{"form":"warden_card" if warden else "ranger_card", "pattern":hit.weapon_card_pattern})
