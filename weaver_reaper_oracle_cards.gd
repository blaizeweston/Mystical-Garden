extends RefCounted
## Native attack adjustments for the Weaver, Reaper and Oracle. The attack record
## carries the purchased values through release; later build edits cannot change them.

const STRIKE := {"capability":{"producer":"weapon","id":"strike"}}
const STAFF := {"all":[{"weapon":"1_0"},STRIKE]}
const THREADBLOOM := {"all":[{"weapon":"1_1"},STRIKE]}
const ORB := {"all":[{"weapon":"1_2"},STRIKE]}
const KNIVES := {"all":[{"weapon":"3_0"},STRIKE]}
const SCYTHE := {"all":[{"weapon":"3_1"},STRIKE]}
const WHIP := {"all":[{"weapon":"3_2"},STRIKE]}
const BELL := {"all":[{"weapon":"4_0"},STRIKE]}
const CENSER := {"all":[{"weapon":"4_1"},STRIKE]}
const FAN := {"all":[{"weapon":"4_2"},STRIKE]}

const DEFINITIONS := {
	"spore_canopy": {
		"title":"Spore Canopy", "scope":"weapon", "policy":"stackable", "requires":STAFF,
		"parameter":"spore_canopy", "unit":"cm", "values":[20,30,40,50], "limit":2, "label":"Cloud radius",
		"trigger":"Spore Staff cloud release", "consumer":["res://weaver_reaper_oracle_cards.gd","area_profile"],
		"description":"Spore Staff clouds reach %s m farther to each side.", "detail":"The visible spore cloud and every pulse cover the larger radius."},
	"stillspore": {
		"title":"Stillspore", "scope":"weapon", "policy":"unique", "requires":STAFF,
		"parameter":"stillspore", "unit":"ms", "fixed":800, "limit":1, "label":"Extra lifetime",
		"trigger":"Spore Staff cloud placement", "consumer":["res://weaver_reaper_oracle_cards.gd","area_profile"],
		"description":"Spore Staff clouds take root at your aim point and linger %s s longer.", "detail":"The cloud takes root where the Spore Staff can reach, on your side of cover."},
	"silk_cinch": {
		"title":"Silk Cinch", "scope":"weapon", "policy":"unique", "requires":THREADBLOOM,
		"parameter":"silk_cinch", "unit":"ms", "fixed":250, "limit":1, "label":"Root duration",
		"trigger":"Damaging Threadbloom pulse", "consumer":["res://weaver_reaper_oracle_cards.gd","tether_root"],
		"description":"Threadbloom pulses root their surviving target for %s s.", "detail":"A missed or broken tether cannot apply the root."},
	"spindle_draw": {
		"title":"Spindle Draw", "scope":"weapon", "policy":"stackable", "requires":THREADBLOOM,
		"parameter":"spindle_draw", "unit":"cm", "values":[25,35,45,55], "limit":2, "label":"Pull distance",
		"trigger":"Threadbloom pulse impact", "consumer":["res://weapon_contact.gd","tether_contact"],
		"description":"Each Threadbloom pulse draws its enemy up to %s m closer.", "detail":"The thread leaves a gap beside you. Enemies winding up an attack resist the pull."},
	"cross_stitch": {
		"title":"Cross Stitch", "scope":"weapon", "policy":"unique", "requires":{"all":[THREADBLOOM,{"owned":{"kind":"card","id":"silk_cinch"}}]},
		"parameter":"cross_stitch", "unit":"ms", "fixed":200, "limit":1, "label":"Neighbor root",
		"trigger":"Silk Cinch roots a living target", "consumer":["res://weaver_reaper_oracle_cards.gd","tether_root"],
		"description":"Silk Cinch also roots one nearby enemy for %s s.", "detail":"The second root reaches the nearest visible enemy within 2 m of the first. It cannot spread again."},
	"quickening_husk": {
		"title":"Quickening Husk", "scope":"weapon", "policy":"stackable", "requires":ORB,
		"parameter":"quickening_husk", "unit":"ms", "values":[70,90,110,130], "limit":2, "label":"Earlier bloom",
		"trigger":"Seed Focus landing", "consumer":["res://weaver_reaper_oracle_cards.gd","area_profile"],
		"description":"Seed Focus seeds bloom %s s sooner after landing.", "detail":"Only the growth time changes. The seed still travels to the chosen ground first."},
	"toothed_radicle": {
		"title":"Toothed Radicle", "scope":"weapon", "policy":"unique", "requires":ORB,
		"parameter":"toothed_radicle", "unit":"ms", "fixed":600, "limit":1, "label":"Root duration",
		"trigger":"Seed Focus burst contact", "consumer":["res://weapon_attack_world.gd","area_hit"],
		"description":"Seed Focus bursts root surviving enemies for %s s.", "detail":"Roots reach the same visible enemies as the burst."},
	"lasting_notch": {
		"title":"Lasting Notch", "scope":"weapon", "policy":"stackable", "requires":KNIVES,
		"parameter":"lasting_notch", "unit":"ms", "values":[500,700,900,1100], "limit":2, "label":"Mark duration",
		"trigger":"Graft Talons leave a mark", "consumer":["res://weapon_attack_queue.gd","talon_contact"],
		"description":"Graft Talon marks last %s s longer between cuts.", "detail":"Each target keeps its own marks. Losing the target still clears its stack."},
	"sap_return": {
		"title":"Sap Return", "scope":"weapon", "policy":"unique", "requires":KNIVES,
		"parameter":"sap_return", "unit":"healing_hp", "fixed":3, "limit":1, "label":"Health restored",
		"trigger":"Third Talon cut triggers an eruption", "consumer":["res://weapon_contact.gd","melee"],
		"description":"Recover %s HP when your third Talon cut erupts a mark.", "detail":"Only a real mark eruption heals you. Striking an unmarked target starts the count."},
	"early_reaping": {
		"title":"Early Reaping", "scope":"weapon", "policy":"stackable", "requires":SCYTHE,
		"parameter":"early_reaping", "unit":"ms", "values":[65,85,105,125], "limit":2, "label":"Earlier echo",
		"trigger":"Harvest Scythe schedules its echo", "consumer":["res://weapon_attack_queue.gd","_resolve_spatial"],
		"description":"The Harvest Scythe echo swings %s s sooner.", "detail":"The spectral warning follows the shorter delay. The direct swing keeps its normal timing."},
	"cross_reap": {
		"title":"Cross-Reap", "scope":"weapon", "policy":"unique", "requires":SCYTHE,
		"parameter":"cross_reap", "unit":"unlock", "fixed":1, "limit":1, "label":"Reverse echo",
		"trigger":"Harvest Scythe marks its echo footprint", "consumer":["res://weapon_attack_queue.gd","_resolve_spatial"],
		"description":"Your Harvest Scythe echo sweeps behind the original swing.", "detail":"The warning and the returning blade keep the same reversed footprint even if you move."},
	"forked_runners": {
		"title":"Forked Runners", "scope":"weapon", "policy":"stackable", "requires":WHIP,
		"parameter":"forked_runners", "unit":"cm", "values":[10,15,20,25], "limit":2, "label":"Lash width",
		"trigger":"Grave Grasp traces its strike", "consumer":["res://weapon_contact.gd","describe"],
		"description":"Grave Grasp catches enemies %s m farther to either side of its roots.", "detail":"The wider ground trail still stops at cover."},
	"graves_tow": {
		"title":"Grave Tow", "scope":"weapon", "policy":"stackable", "requires":WHIP,
		"parameter":"graves_tow", "unit":"cm", "values":[25,35,45,55], "limit":2, "label":"Pull distance",
		"trigger":"Grave Grasp draws a struck enemy", "consumer":["res://weapon_contact.gd","melee"],
		"description":"Grave Grasp draws enemies up to %s m farther along its roots.", "detail":"Bosses and braced targets keep their normal pull resistance."},
	"far_chime": {
		"title":"Far Chime", "scope":"weapon", "policy":"stackable", "requires":BELL,
		"parameter":"far_chime", "unit":"cm", "values":[30,40,50,60], "limit":2, "label":"Wave reach",
		"trigger":"Bloom Bell releases its wave", "consumer":["res://weaver_reaper_oracle_cards.gd","area_profile"],
		"description":"Bloom Bell rings travel %s m farther.", "detail":"The wave spreads from the spot where you rang the bell."},
	"receding_chime": {
		"title":"Receding Chime", "scope":"weapon", "policy":"unique", "requires":BELL,
		"parameter":"receding_chime", "unit":"cm", "fixed":75, "limit":1, "label":"Push distance",
		"trigger":"Bloom Bell wave contact", "consumer":["res://weapon_attack_world.gd","area_hit"],
		"description":"The Bloom Bell wave pushes enemies up to %s m away from its center.", "detail":"The wave can push each enemy once. Heavy and anchored enemies resist displacement."},
	"omen_halo": {
		"title":"Omen Halo", "scope":"weapon", "policy":"stackable", "requires":CENSER,
		"parameter":"omen_halo", "unit":"cm", "values":[20,30,40,50], "limit":2, "label":"Sigil radius",
		"trigger":"Omen Lantern marks the ground", "consumer":["res://weaver_reaper_oracle_cards.gd","area_profile"],
		"description":"Omen Lantern sigils bloom %s m wider.", "detail":"The marked circle shows the full area of the coming bloom."},
	"votive_light": {
		"title":"Votive Light", "scope":"weapon", "policy":"unique", "requires":CENSER,
		"parameter":"votive_light", "unit":"healing_hp", "fixed":3, "limit":1, "label":"Health restored",
		"trigger":"Omen Lantern blooms on clear ground", "consumer":["res://weaver_reaper_oracle_cards.gd","lantern_heal"],
		"description":"When your Omen Lantern hits an enemy, travelers in its bloom regain %s HP.", "detail":"Each bloom heals once. Stand near a foe to receive the light. Walls block it."},
	"far_refrain": {
		"title":"Far Refrain", "scope":"weapon", "policy":"stackable", "requires":FAN,
		"parameter":"far_refrain", "unit":"cm", "values":[30,45,60,75], "limit":2, "label":"Jump range",
		"trigger":"Chorus Lyre seeks its next enemy", "consumer":["res://weapon_attack_queue.gd","_advance_resonance"],
		"description":"Chorus Lyre echoes can jump %s m farther between enemies.", "detail":"Only follow-up notes gain range. Each jump still needs a clear path."},
	"last_verse": {
		"title":"Last Verse", "scope":"weapon", "policy":"unique", "requires":FAN,
		"parameter":"last_verse", "unit":"targets", "fixed":1, "limit":1, "label":"Extra note",
		"trigger":"Chorus Lyre starts a resonance chain", "consumer":["res://weapon_attack_queue.gd","_begin_resonance"],
		"description":"Chorus Lyre notes can jump to one additional enemy.", "detail":"The extra note needs a fresh target. An enemy cannot receive two notes from one shot."},
}

const CAPTURE := "weapon_card_values"

static func value(stats: Dictionary, id: String) -> int:
	if stats.get("spirit_replica", false): return 0
	return int(stats.get(CAPTURE, {}).get(id, 0))


static func area_profile(form: String, stats: Dictionary, base: Dictionary) -> Dictionary:
	if not stats.has(CAPTURE) or stats.get("spirit_replica",false): return base
	var profile := base.duplicate()
	match form:
		"staff":
			profile.radius += value(stats,"spore_canopy") * .01
			var linger := value(stats,"stillspore")
			if linger > 0:
				profile.stationary = true
				profile.speed = 0.0
				profile.lifetime_ms += linger
		"orb":
			profile.grow_ms -= value(stats,"quickening_husk")
		"bell":
			profile.reach = float(stats.reach) + value(stats,"far_chime") * .01
		"censer":
			profile.radius += value(stats,"omen_halo") * .01
	return profile


static func talon_window(stats: Dictionary, mark: Dictionary) -> int:
	return int(mark.duration_ms) + value(stats, "lasting_notch")


static func scythe_delay(stats: Dictionary, echo: Dictionary) -> int:
	return int(echo.delay_ms) - value(stats, "early_reaping")


static func lyre_reach(stats: Dictionary, resonance: Dictionary) -> float:
	return float(resonance.hop_range) + value(stats, "far_refrain") * .01


static func lyre_contacts(stats: Dictionary, resonance: Dictionary) -> int:
	return clampi(int(stats.targets), 1, int(resonance.max_contacts)) + value(stats, "last_verse")


static func tether_root(game: Node, stats: Dictionary, target: int, receipt: Dictionary, now: int) -> void:
	var duration := value(stats, "silk_cinch")
	if duration <= 0 or int(receipt.get("applied_hp",0)) <= 0 or not game.encounter.alive(target, int(receipt.token)): return
	var status = load("res://combat_status.gd")
	status.root(game,target,now+duration)
	var spread := value(stats,"cross_stitch")
	if spread <= 0: return
	var point: Vector3 = game.enemy_position(target)
	var nearby: Array = load("res://native_grafts.gd").nearby(game,target,point,2.0)
	if nearby.is_empty(): return
	var neighbor: int = nearby[0]
	status.root(game,neighbor,now+spread)
	game.emit_combat_event("link","threadbloom",point,game.enemy_position(neighbor),.23,Color("#d9bce9"),0,0)


static func lantern_heal(game: Node, owner_id: int, center: Vector3, radius: float, stats: Dictionary) -> void:
	var heal := value(stats,"votive_light")
	if heal <= 0: return
	for peer in game.Life.living_ids(game):
		var recipient: Dictionary = game.players[peer]
		if center.distance_to(recipient.pos) <= radius and game.battlefield.combat_sight(center,recipient.pos):
			game.Life.Sustain.restore(game,recipient,heal,"votive_light",-1,owner_id)
