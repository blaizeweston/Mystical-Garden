extends RefCounted
const OutgoingHits = preload("res://outgoing_hits.gd")
const HitSession = preload("res://network_session.gd")
## Capture each acquired adaptation at basic attack launch. Each source
## owns its own counters, and secondaries use the bounded native effect queue.
const PlayerLifecycle = preload("res://player_lifecycle.gd")
const Protection = preload("res://player_protection.gd")
const Parts = preload("res://weapon_parts.gd")
const Preview = preload("res://combat_balance_preview.gd")
const CONTEXT = "native_graft_contact"
const STATE = "native_graft_state"
const Expedition = preload("res://expedition_grafts.gd")
# Only the contact adaptations authored in ExpeditionGrafts can enter this
# execution path. Empty lists use tuning from the altar definition.
const PROC_KEYS := {
	"monster:spore_widow": ["link"],
	"monster:pallbearer": ["death_charge"],
	"monster:ashen_hart": ["cinder_trail"],
	"monster:glasscap": ["echo", "echo_redirect"],
	"monster:root_choir": ["chorus_pulse"],
	"monster:hollowback": [],
	"monster:willow": [],
}
const TIMING := {"link":120, "cinder":4000}
const DELAYS := {"link":140, "echo":240, "chorus":180}
const ECHO_CONTACTS := 3
const CHORUS_CONTACTS := 4
const MAX_GRAFT_RECORDS := 16
const VERSION_DATA := [DELAYS,ECHO_CONTACTS,CHORUS_CONTACTS,MAX_GRAFT_RECORDS]
const DEATH_CHARGE_CAP := 3


static var botanical_sources: Dictionary = index_botanical_sources()


static func index_botanical_sources() -> Dictionary:
	var result := {}
	for id: String in Expedition.ADAPTATIONS:
		var definition: Dictionary = Expedition.ADAPTATIONS[id]
		if definition.has("mode"):
			result[definition.source] = id
	return result


static func grave_count(player: Dictionary) -> int:
	return int(player.get("grave_charges",0)) + graft_charges(player)


static func capture(player: Dictionary, adaptation_ids: Array) -> Dictionary:
	var run_id := Expedition.run_identity(player)
	if run_id < 0 or adaptation_ids.is_empty():
		return {}
	var sources: Array = []
	for component: String in adaptation_ids:
		if not PROC_KEYS.has(component) and not botanical_sources.has(component):
			continue
		var part := Parts.index_of(component)
		if not Parts.is_monster(part):
			continue
		var entry: Dictionary = Parts.DEFINITIONS[part]
		var effects := {}
		for key: String in PROC_KEYS.get(component, []):
			effects[key] = entry[key]
		var captured := {"component_id":component, "item_id":entry.item_id, "effects":effects}
		if botanical_sources.has(component):
			captured.adaptation = botanical_sources[component]
		sources.append(captured)
	return {} if sources.is_empty() else {"sources":sources, "run":run_id, "life":PlayerLifecycle.generation(player)}


static func clear(player: Dictionary) -> void:
	player.erase(STATE)


static func counters(player: Dictionary, component: String) -> Dictionary:
	return player.get(STATE, {}).get(component, {})


static func graft_charges(player: Dictionary) -> int:
	return int(counters(player, "monster:pallbearer").get("grave_charges", 0))


static func start_contact(game: Node, player: Dictionary, stats: Dictionary, target: int, now: int) -> Dictionary:
	var snapshot: Dictionary = stats.get(CONTEXT, {})
	if snapshot.is_empty() or stats.get("trait_secondary", false) or stats.get("core_hit", false) \
			or not game.multiplayer.is_server() or not game.Life.alive(player) \
			or int(snapshot.run) != Expedition.run_identity(player) or not PlayerLifecycle.matches(player,int(snapshot.life)):
		return {}
	var action: RefCounted = stats.get("cr02_action")
	if action == null or not action.source in ["form","native_weapon"] or action.epoch != game.participation.epoch() or now >= action.expires_at:
		return {}
	var token := "leader" if target == -1 else str(game.encounter.token(target))
	if not action.take_response("native_graft/" + token):
		return {}
	return {"sources":snapshot.sources, "life":snapshot.life, "run":snapshot.run, "point":game.enemy_position(target),
		"reward_eligible":game.Life.Sustain.eligible(game, target),
		"attack":action.identity, "class_charge":int(player.get("grave_charges",0)) > 0}


static func bonus(game: Node, player: Dictionary, contact: Dictionary, _now: int) -> float:
	if contact.class_charge or not contact.sources.any(func(source): return source.effects.has("death_charge")):
		return 0.0
	var state := counters(player,"monster:pallbearer")
	if int(state.get("grave_charges",0)) <= 0:
		return 0.0
	state.grave_charges -= 1
	load("res://combat_status.gd").proc(game,"momentum",player.pos,contact.point)
	return 1.0


## Tune the admitted contact before mitigation and displacement. Its cooldown is
## committed only when that same target takes damage in finish_contact.
static func tune_strike(game: Node, player: Dictionary, target: int, hit: Dictionary, contact: Dictionary, now: int) -> void:
	if contact.is_empty():
		return
	for source: Dictionary in contact.sources:
		if not source.has("adaptation"):
			continue
		var rule: Dictionary = Expedition.ADAPTATIONS[source.adaptation]
		if rule.mode != "strike" or now < int(counters(player, source.component_id).get("ready_at", 0)):
			continue
		var distance: float = player.pos.distance_to(contact.point)
		var winding: bool = hit.get("was_winding", game.tactics.winding_up if target == -1 else float(game.encounter.scout(target).windup) > 0)
		if rule.has("pull") and (winding or distance <= OutgoingHits.PULL_STANDOFF_METRES or distance < float(rule.get("min_range", 0.0))):
			continue
		match rule.get("condition", ""):
			"windup":
				if not winding: continue
			"fresh":
				var maximum: int = game.encounter_health() if target == -1 else int(game.encounter.scout(target).max_hp)
				if game.encounter.hp(target) != maximum: continue
			"braced":
				if now - int(player.get("still_since", now)) < int(rule.stationary_ms) or player.pos.distance_to(player.get("still_point", player.pos)) > .05:
					continue
		if rule.has("pull"):
			hit.pull = maxf(float(hit.get("pull", 0)), float(rule.pull))
			hit.graft_pull_origin = player.pos
		if rule.has("knockback"): hit.knockback = float(hit.get("knockback", 0)) + float(rule.knockback)
		if rule.has("stagger"): hit.stagger = int(hit.get("stagger", 0)) + int(rule.stagger)
		if rule.has("bonus_hp"): hit.native_bonus_hp = int(hit.get("native_bonus_hp", 0)) + int(rule.bonus_hp)
		contact.get_or_add("strikes", []).append(source.adaptation)


static func nearby(game: Node, exclude: int, point: Vector3, reach: float) -> Array[int]:
	var result: Array[int] = []
	for target in range(-1, game.encounter.scout_count()):
		if target == exclude or not game.Traits.valid_target(game,target):
			continue
		var at: Vector3 = game.enemy_position(target)
		if point.distance_to(at) <= reach and game.battlefield.combat_sight(point,at):
			result.append(target)
	result.sort_custom(func(a: int,b: int):
		var da: float = point.distance_squared_to(game.enemy_position(a))
		var db: float = point.distance_squared_to(game.enemy_position(b))
		return a < b if da == db else da < db)
	return result


static func has_room(game: Node) -> bool:
	# Reserve part of the shared 24-record queue for native spells and traps.
	return game.effect_timeline.native_count(true) < MAX_GRAFT_RECORDS


static func secondary_stats(points: float) -> Dictionary:
	return {"damage":points, "affinity_hp":Preview.effect_hp(points),
		"trait_secondary":true, "core_hit":true, "knockback":-.35}


static func queue_hits(game: Node, player: Dictionary, targets: Array[int], stats: Dictionary, contact: Dictionary,
		source: Dictionary, now: int, kind: String, delay_ms: int = -1, damage_hp: int = -1) -> bool:
	if targets.is_empty() or not has_room(game):
		return false
	var first := targets[0]
	var delay: int = int(DELAYS[kind]) if delay_ms < 0 else delay_ms
	var row: Dictionary=game.Traits.queue_hit(game,player,first,stats,now,delay,kind=="link",contact.point,kind,source)
	if row.is_empty():return false
	var points := float(row.stats.damage) if damage_hp < 0 else float(damage_hp) / Preview.scale()
	row.stats = secondary_stats(points)
	row.token = game.encounter.spawn_identity(first)
	if targets.size() > 1:
		# One bounded queue record for the entire pulse. Each victim keeps its
		# own spawn token and must still be visible and alive at impact.
		row.graft_targets = []
		for target in targets:
			var token: int = game.encounter.spawn_identity(target)
			row.graft_targets.append({"target":target,"token":token})
	return game.effect_timeline.update_native(row)


static func resolve_queued(game: Node, player: Dictionary, row: Dictionary, now: int) -> void:
	var victims: Array = row.get("graft_targets",[{"target":row.target,"token":row.token}])
	for victim: Dictionary in victims:
		var target: int = victim.target
		if not game.Traits.valid_target(game,target,int(victim.token)):
			continue
		var point: Vector3 = game.enemy_position(target)
		if game.battlefield.combat_sight(row.origin,point):
			var status = load("res://combat_status.gd")
			if row.graft_source.has("adaptation"):
				var rule: Dictionary = Expedition.ADAPTATIONS[row.graft_source.adaptation]
				game.emit_combat_event("proc", str(rule.name).to_snake_case(), row.origin, point, .55,
					status.tint(row.visual), 0.0, target, {"form":"adaptation", "pattern":row.visual, "height":.85})
			else:
				status.proc(game,row.visual,row.origin,point,target,0.0,"adaptation")
			OutgoingHits.hit_world(game, HitSession.peer_for(player), target, row.origin, row.stats, now)
	if game.encounter_cleared():
		game.finish_combat(int(row.owner),row.origin)


static func finish_contact(game: Node, player: Dictionary, target: int, stats: Dictionary,
		contact: Dictionary, now: int, killed: bool) -> void:
	var states: Dictionary = player.get(STATE,{})
	player[STATE] = states
	for captured: Dictionary in contact.sources:
		var component: String = captured.component_id
		var state: Dictionary = states.get_or_add(component,{})
		var source := captured.merged({"attack":contact.attack,"life":contact.life,"run":contact.run})
		if captured.has("adaptation"):
			var rule: Dictionary = Expedition.ADAPTATIONS[captured.adaptation]
			if now >= int(state.get("ready_at", 0)) and botanical_contact(game, player, target, contact, source, rule, state, now, killed):
				if rule.has("cooldown_ms"): state.ready_at = now + int(rule.cooldown_ms)
				if rule.has("contacts"): state.contacts = 0
			continue
		match component:
			"monster:hollowback":
				coil_snare(game, target, state, now, killed)
			"monster:willow":
				if killed and game.Life.Sustain.eligible(game, target):
					fern_ward(game, player, state, now)
			"monster:pallbearer":
				if killed and game.Life.Sustain.eligible(game,target) and grave_count(player) < DEATH_CHARGE_CAP:
					state.grave_charges = int(state.get("grave_charges",0)) + int(captured.effects.death_charge)
			"monster:spore_widow":
				if now >= int(state.get("ready_at",0)):
					var targets := nearby(game,target,contact.point,3.0)
					if not targets.is_empty() and queue_hits(game,player,[targets[0]],stats,contact,source,now,"link"):
						state.ready_at = now + TIMING.link
			"monster:glasscap":
				state.echo_charge = mini(ECHO_CONTACTS,int(state.get("echo_charge",0)) + 1)
				if state.echo_charge == ECHO_CONTACTS:
					var targets := nearby(game,target,contact.point,3.0)
					if not targets.is_empty() and queue_hits(game,player,[targets[0]],stats,contact,source,now,"echo"):
						state.echo_charge = 0
			"monster:root_choir":
				state.chorus_contacts = mini(CHORUS_CONTACTS,int(state.get("chorus_contacts",0)) + 1)
				if state.chorus_contacts == CHORUS_CONTACTS:
					var targets := nearby(game,target,contact.point,3.2)
					var pulse := {"damage":Preview.proc_amount(float(captured.effects.chorus_pulse),1,3)}
					if queue_hits(game,player,targets,pulse,contact,source,now,"chorus"):
						state.chorus_contacts = 0
			"monster:ashen_hart":
				if now >= int(state.get("ready_at",0)) and has_room(game):
					var field: Dictionary = game.Traits.zone(game,player,"cinder",contact.point,1.8,2600,
						Preview.proc_amount(float(captured.effects.cinder_trail),1,3),now,false,null,source)
					if not field.is_empty():
						state.ready_at = now + TIMING.cinder


static func botanical_contact(game: Node, player: Dictionary, target: int, contact: Dictionary, source: Dictionary,
		rule: Dictionary, state: Dictionary, now: int, killed: bool) -> bool:
	if rule.has("contacts"):
		state.contacts = mini(int(rule.contacts), int(state.get("contacts", 0)) + 1)
		if int(state.contacts) < int(rule.contacts): return false
	var point: Vector3 = contact.point
	match rule.mode:
		"strike":
			if not source.adaptation in contact.get("strikes", []): return false
			if state.get("feedback_attack") != contact.attack:
				load("res://combat_status.gd").proc(game, str(rule.name).to_snake_case(), player.pos, point, target, 0.0, "adaptation")
				state.feedback_attack = contact.attack
			return true
		"mend":
			return mend(game, player, rule)
		"root":
			var recipient := target
			if rule.pattern == "neighbor":
				var neighbors := nearby(game, target, point, float(rule.radius))
				if neighbors.is_empty(): return false
				recipient = neighbors[0]
			elif killed or player.pos.distance_to(point) > float(rule.radius):
				return false
			var status = load("res://combat_status.gd")
			status.root(game, recipient, now + int(rule.root_ms))
			status.proc(game, str(rule.name).to_snake_case(), point, game.enemy_position(recipient), recipient, 0.0, "adaptation")
			return true
		"field":
			if not has_room(game) or (rule.get("on_kill", false) and (not killed or not contact.reward_eligible)):
				return false
			var power := float(rule.power_hp) / Preview.scale()
			return not game.Traits.zone(game, player, rule.field, point, rule.radius, rule.duration_ms, power, now, false, null, source).is_empty()
		"burst":
			if not has_room(game) or (rule.pattern == "kill" and (not killed or not contact.reward_eligible)):
				return false
			var origin: Vector3 = player.pos if rule.pattern == "self_ring" else point
			var victims: Array[int] = []
			if rule.pattern == "repeat":
				if killed: return false
				victims.append(target)
			else:
				victims = nearby(game, target, origin, float(rule.radius))
				if rule.pattern == "lane":
					var axis := point - Vector3(player.pos)
					if axis.length_squared() < .000001: return false
					axis = axis.normalized()
					for index in range(victims.size() - 1, -1, -1):
						var delta: Vector3 = game.enemy_position(victims[index]) - origin
						var along := delta.dot(axis)
						if along <= 0.0 or (delta - axis * along).length() > float(rule.lane_width):
							victims.remove_at(index)
				if rule.has("limit") and victims.size() > int(rule.limit): victims.resize(int(rule.limit))
			return queue_hits(game, player, victims, {"damage":0.0}, {"point":origin}, source, now, rule.visual, rule.delay_ms, rule.damage_hp)
	return false


static func mend(game: Node, player: Dictionary, rule: Dictionary) -> bool:
	var recipient: Dictionary = {}
	var largest_missing := 0.0
	for id in game.Life.living_ids(game):
		var ally: Dictionary = game.players[id]
		if player.pos.distance_to(ally.pos) > float(rule.radius) or not game.battlefield.combat_sight(player.pos, ally.pos):
			continue
		var missing: float = game.Life.PlayerVitals.maximum_hp(ally) - game.Life.PlayerVitals.current_hp(ally)
		if missing > largest_missing:
			largest_missing = missing
			recipient = ally
	return not recipient.is_empty() and game.Life.Sustain.restore(game, recipient, rule.heal_hp, "pollen_mend", -1, HitSession.peer_for(player)) > 0.0


static func coil_snare(game: Node, target: int, state: Dictionary, now: int, killed: bool) -> void:
	if now < int(state.get("ready_at", 0)):
		return
	if killed:
		state.contacts = 0
		state.erase("spawn")
		return
	var spawn: int = game.encounter.spawn_identity(target)
	if spawn < 0 or not game.Traits.valid_target(game, target):
		return
	var rules: Dictionary = Expedition.ADAPTATIONS.coil_snare
	state.contacts = int(state.get("contacts", 0)) + 1 if int(state.get("spawn", -1)) == spawn else 1
	state.spawn = spawn
	if int(state.contacts) < int(rules.contacts):
		return
	state.contacts = 0
	state.ready_at = now + int(rules.cooldown_ms)
	var status = load("res://combat_status.gd")
	status.root(game, target, now + int(rules.root_ms))
	var point: Vector3 = game.enemy_position(target)
	status.proc(game, "coil_snare", point, point, target)


static func fern_ward(game: Node, player: Dictionary, state: Dictionary, now: int) -> void:
	var guard: Protection.State = player[Protection.STATE]
	if now < int(state.get("ready_at", 0)) or (guard.guard_until_ms() > now and guard.charge_count() > 0):
		return
	var rules: Dictionary = Expedition.ADAPTATIONS.fern_ward
	player[Protection.STATE] = guard.grant(now + int(rules.ward_ms), 1, now, game.participation.epoch(),
		null, {"graft": "fern_ward"})
	state.ready_at = now + int(rules.cooldown_ms)
	load("res://combat_status.gd").proc(game, "fern_ward", player.pos, player.pos)
