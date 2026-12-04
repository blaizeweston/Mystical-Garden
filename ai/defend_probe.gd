extends SceneTree
## Measures what mobs do while they defend an ally, and what the reward pays them for it. It plays the same
## seeded fights as ai/evaluate_policies.gd (same settings, seed and brain choice) and writes one JSON line per
## fight: the fight's report plus "probe" (below). ai/training/defend_probe.py runs it and summarises the lines.
##
## godot --headless --path <project> --script res://ai/defend_probe.gd -- --policy <policy.bin> --seed <n>
##   --episodes <n> --out <probe.jsonl> [--scripted] [--squad-mix <f>] [--episodes-file <settings.json>] [--plain]
##
## --plain   plays the fights without the probe and writes only the reports. With the same arguments, its reports
##           must equal the probe's (ai/training/defend_probe.py --compare), which shows the probe only observes.
##
## The probe swaps the fight's rewards for ProbeRewards, the same rewards with the same weights and squad share
## that also record. Nothing it records feeds back: it reads the simulation, uses no random numbers and changes no
## reward. Mob time is sampled every TRICKLE_TICKS. "probe" holds, by bucket (a behaviour's name; defend_ally split
## into defend_ally:support, defend_ally:other and defend_ally:none by the ally it guards):
## - time: mob-seconds;
## - money: reward credited while in that bucket: own_gain, own_loss (the mob's own share of its rewards),
##   share_gain, share_loss (squad shares from allies) and kept_gain, kept_loss (kept whole, e.g. guard_unused);
## - loophole: squad share gained while the mob's only contribution in the contribution window was guarding a
##   support (share), and how much of it each fix would remove, where guarding counts only while that support is
##   under threat (lost_attacked, lost_targeted, lost_near; THREATS);
## - defend: for defend_ally samples, the sum of metres to the guarded ally and to the nearest standing player
##   (player_samples counts the samples with one), samples standing between the ally and the player nearest it, and
##   samples with the guarded ally under each threat; the sum of the defender's health fraction, samples below the
##   free-retreat health (hurt), seeing a standing player (sees), with the ally retreating (ally_retreating), with
##   the ally under no threat (unthreatened), and of those, with the defender healthy and not attacked in the guard
##   window (idle_healthy);
## - windows: guard windows answered and unanswered by an attack, by bucket (block_enemy included);
## - supports: support mob-seconds, health lost (in health bars) and deaths, by whether a defend_ally mob guarded
##   it at the last sample and whether a standing player was within NEAR_METRES;
## - kinds: reward credited by kind (rewards.totals' names; squad shares prefixed share_);
## - reasons: squad share gained by why the mob was eligible (_share_reason);
## - allies: defend_ally samples by the guarded ally's behaviour.

const NavWorld = preload("res://mob_sim/mob_nav_world.gd")
const Recorder = preload("res://ai/rollout_recorder.gd")
const Schema = preload("res://ai/mob_schema.gd")
const EvalEnv = preload("res://ai/evaluation_env.gd")
const Clock = preload("res://mob_sim/mob_clock.gd")
const Events = preload("res://mob_sim/mob_events.gd")

const SETTINGS_PATH := "res://ai/training/training.json"
const LOCAL_SETTINGS_PATH := "res://ai/training/training.local.json"
const REWARDS_PATH := "res://ai/training/rewards.json"
## A support counts as threatened when attacked within the guard window, targeted by a standing player, or with
## a standing player within NEAR_METRES.
const THREATS := ["attacked", "targeted", "near"]
const NEAR_METRES := 8.0

var policy_path := ""
var out_path := ""
var seed_value := 1
var episode_count := 0
var scripted := false
var plain := false
var squad_mix := -1.0
var episodes_file := ""


## The fight's rewards, unchanged, with records of who earned what while doing what.
class ProbeRewards extends EvalEnv.TallyRewards:
	var party: RefCounted
	var time := {}
	var money := {}
	var loophole := {}
	var defend := {}
	var windows := {}
	var supports := {}
	var kinds := {}
	var reasons := {}
	var ally_states := {}
	## Per slot: the tick the guard last set the contribution mark, and the last tick of any other contribution.
	var _guard_mark := PackedInt32Array()
	var _real_helped := PackedInt32Array()
	## Per threat, per slot: the last sample at which the mob guarded a support under that threat.
	var _threat_at: Array[PackedInt32Array] = []
	## Per slot, from the last sample: 0 not a support, else 1 + guarded * 2 + near.
	var _support_state := PackedByteArray()
	var _dt := 0.0

	func _init(simulation: RefCounted, stand_ins: RefCounted, mix: float) -> void:
		super(simulation)
		party = stand_ins
		squad_mix = mix
		var capacity: int = sim.pool.capacity
		for table in [_guard_mark, _real_helped]:
			table.resize(capacity)
			table.fill(-1000000)
		_guard_mark.fill(-2000000)
		for name in THREATS:
			var marks := PackedInt32Array()
			marks.resize(capacity)
			marks.fill(-1000000)
			_threat_at.append(marks)
		_support_state.resize(capacity)
		_support_state.fill(0)
		_dt = float(TRICKLE_TICKS) / Clock.TICKS_PER_SECOND

	func tick() -> void:
		super()
		if sim.clock.tick % TRICKLE_TICKS == 0:
			_sample(sim.clock.tick)

	func _event(event: Dictionary, now: int) -> void:
		super(event, now)
		var slot := int(event.slot)
		if slot < 0 or slot >= _support_state.size():
			return
		match int(event.kind):
			Events.Kind.SPAWN:
				_guard_mark[slot] = -2000000
				_real_helped[slot] = -1000000
				for marks in _threat_at:
					marks[slot] = -1000000
				_support_state[slot] = 0
			Events.Kind.DAMAGE_TAKEN:
				if _support_state[slot] != 0:
					_add(supports, _support_name(slot), "hp_lost", float(event.value) / maxf(1.0, sim.pool.max_hp[slot]))
			Events.Kind.DEATH:
				if _support_state[slot] != 0:
					_add(supports, _support_name(slot), "deaths", 1.0)

	func _guard(slot: int, now: int) -> void:
		if _last_helped[slot] != _guard_mark[slot]:
			_real_helped[slot] = _last_helped[slot]
		super(slot, now)
		if _last_helped[slot] == now:
			_guard_mark[slot] = now

	func _guard_answered(slot: int, since: int) -> bool:
		var answered := super(slot, since)
		var bucket := "block_enemy"
		if _guard_blocks[slot] == 0:
			bucket = _defend_bucket(_guard_ally[slot])
		_add(windows, bucket, "answered" if answered else "unanswered", 1.0)
		return answered

	func _give(slot: int, value: float, kind: String) -> void:
		if value != 0.0 and slot >= 0 and slot < pending.size():
			var allies := _sharers(slot, value) if squad_mix > 0.0 else PackedInt32Array()
			var own := value if allies.is_empty() else value * (1.0 - squad_mix)
			var bucket := _bucket(slot)
			_add(money, bucket, "own_gain" if own > 0.0 else "own_loss", own)
			_add(kinds, bucket, kind, own)
			if not allies.is_empty():
				var share := value * squad_mix / allies.size()
				for other in allies:
					var other_bucket := _bucket(other)
					_add(money, other_bucket, "share_gain" if share > 0.0 else "share_loss", share)
					_add(kinds, other_bucket, "share_" + kind, share)
					if share > 0.0:
						_add(reasons, other_bucket, _share_reason(other), share)
						_loophole(other, share)
		super(slot, value, kind)

	func _keep(slot: int, value: float, kind: String) -> void:
		if value != 0.0 and slot >= 0 and slot < pending.size():
			var bucket := _bucket(slot)
			_add(money, bucket, "kept_gain" if value > 0.0 else "kept_loss", value)
			_add(kinds, bucket, kind, value)
		super(slot, value, kind)

	## Why a mob receives a gain's squad share: "hurt" (below the free-retreat health), "contributed" within the
	## window, "guard" (only guarding a support counted), or "any" when the share needs no contribution.
	func _share_reason(slot: int) -> String:
		if not bool(weights.get("squad_share_needs_contribution", false)):
			return "any"
		if sim.pool.hp[slot] < float(weights.get("retreat_free_below_hp_fraction", 0.0)) * sim.pool.max_hp[slot]:
			return "hurt"
		var real := _last_helped[slot] if _last_helped[slot] != _guard_mark[slot] else _real_helped[slot]
		return "contributed" if sim.clock.tick - real <= _contribution_ticks else "guard"

	## Records a squad share a mob earned only through guarding a support, and what each fix would remove.
	func _loophole(slot: int, share: float) -> void:
		if not bool(weights.get("squad_share_needs_contribution", false)):
			return
		var now: int = sim.clock.tick
		var free_below := float(weights.get("retreat_free_below_hp_fraction", 0.0))
		if sim.pool.hp[slot] < free_below * sim.pool.max_hp[slot]:
			return
		var real := _last_helped[slot] if _last_helped[slot] != _guard_mark[slot] else _real_helped[slot]
		if now - real <= _contribution_ticks:
			return
		var bucket := _bucket(slot)
		_add(loophole, bucket, "share", share)
		for index in THREATS.size():
			if now - _threat_at[index][slot] > _contribution_ticks:
				_add(loophole, bucket, "lost_" + THREATS[index], share)

	func _sample(now: int) -> void:
		var pool = sim.pool
		var guarded := {}
		for slot in pool.active:
			var bucket := _bucket(slot)
			_add(time, bucket, "seconds", _dt)
			if int(pool.behaviour[slot]) != _defend_id:
				continue
			var ally := _guarded_ally(slot)
			var row := _row(defend, bucket)
			row.samples = float(row.get("samples", 0.0)) + 1.0
			if ally < 0:
				continue
			guarded[ally] = true
			var at := _xz(slot)
			var ally_at := _xz(ally)
			row.ally_metres = float(row.get("ally_metres", 0.0)) + at.distance_to(ally_at)
			var nearest := _nearest_player(at)
			if nearest >= 0:
				row.player_samples = float(row.get("player_samples", 0.0)) + 1.0
				row.player_metres = float(row.get("player_metres", 0.0)) + at.distance_to(party.position[nearest])
			var threat_player := _nearest_player(ally_at)
			if threat_player >= 0 and at.distance_to(party.position[threat_player]) < ally_at.distance_to(party.position[threat_player]):
				row.between = float(row.get("between", 0.0)) + 1.0
			var health: float = pool.hp[slot] / maxf(1.0, pool.max_hp[slot])
			row.health = float(row.get("health", 0.0)) + health
			if health < float(weights.get("retreat_free_below_hp_fraction", 0.0)):
				row.hurt = float(row.get("hurt", 0.0)) + 1.0
			if _sees_any(slot):
				row.sees = float(row.get("sees", 0.0)) + 1.0
			var ally_behaviour := int(pool.behaviour[ally])
			_add(ally_states, bucket, sim.contract.names[ally_behaviour] if ally_behaviour >= 0 and ally_behaviour < sim.contract.names.size() else "unknown", 1.0)
			if _retreat_ids.has(ally_behaviour):
				row.ally_retreating = float(row.get("ally_retreating", 0.0)) + 1.0
			var flags := _threats(ally, now)
			var support: bool = sim.species.support[pool.species[ally]] != 0
			if not (flags[0] or flags[1] or flags[2]):
				row.unthreatened = float(row.get("unthreatened", 0.0)) + 1.0
				if health >= float(weights.get("retreat_free_below_hp_fraction", 0.0)) and _last_attacked[slot] < now - _guard_ticks:
					row.idle_healthy = float(row.get("idle_healthy", 0.0)) + 1.0
			for index in THREATS.size():
				if flags[index]:
					if support:
						_threat_at[index][slot] = now
					row["threat_" + THREATS[index]] = float(row.get("threat_" + THREATS[index], 0.0)) + 1.0
		for slot in pool.active:
			if sim.species.support[pool.species[slot]] == 0:
				_support_state[slot] = 0
				continue
			var near: bool = _threats(slot, now)[2]
			_support_state[slot] = 1 + int(guarded.has(slot)) * 2 + int(near)
			_add(supports, _support_name(slot), "seconds", _dt)

	## Whether the mob was attacked within the guard window, is a standing player's target, has one within NEAR_METRES.
	func _threats(slot: int, now: int) -> Array:
		var at := _xz(slot)
		var targeted := false
		var near := false
		for player in party.count:
			if party.down[player] != 0:
				continue
			targeted = targeted or party.target[player] == slot
			near = near or at.distance_to(party.position[player]) <= NEAR_METRES
		return [now - _last_attacked[slot] <= _guard_ticks, targeted, near]

	func _sees_any(slot: int) -> bool:
		for player in party.count:
			if party.down[player] == 0 and sim.perception.sees(slot, player):
				return true
		return false

	func _nearest_player(at: Vector2) -> int:
		var best := -1
		var best_distance := INF
		for player in party.count:
			if party.down[player] != 0:
				continue
			var distance: float = at.distance_to(party.position[player])
			if distance < best_distance:
				best_distance = distance
				best = player
		return best

	func _bucket(slot: int) -> String:
		var behaviour := int(sim.pool.behaviour[slot])
		if behaviour == _defend_id:
			return _defend_bucket(_guarded_ally(slot))
		return sim.contract.names[behaviour] if behaviour >= 0 and behaviour < sim.contract.names.size() else "unknown"

	func _defend_bucket(ally: int) -> String:
		if ally < 0:
			return "defend_ally:none"
		return "defend_ally:support" if sim.species.support[sim.pool.species[ally]] != 0 else "defend_ally:other"

	func _support_name(slot: int) -> String:
		var state := int(_support_state[slot]) - 1
		return ("guarded" if state & 2 != 0 else "unguarded") + ("_near" if state & 1 != 0 else "_far")

	func _xz(slot: int) -> Vector2:
		return Vector2(sim.pool.xz[slot * 2], sim.pool.xz[slot * 2 + 1])

	func _row(table: Dictionary, bucket: String) -> Dictionary:
		if not table.has(bucket):
			table[bucket] = {}
		return table[bucket]

	func _add(table: Dictionary, bucket: String, field: String, value: float) -> void:
		var row := _row(table, bucket)
		row[field] = float(row.get(field, 0.0)) + value

	func record() -> Dictionary:
		var result := {}
		for pair in [["time", time], ["money", money], ["loophole", loophole], ["defend", defend], ["windows", windows], ["supports", supports],
				["kinds", kinds], ["reasons", reasons], ["allies", ally_states]]:
			var table: Dictionary = pair[1]
			var rounded := {}
			for bucket: String in table:
				var row := {}
				for field: String in table[bucket]:
					row[field] = snappedf(float(table[bucket][field]), 0.00001)
				rounded[bucket] = row
			result[pair[0]] = rounded
		return result


## The evaluation episodes with ProbeRewards in place of the fight's rewards.
class ProbeEnv extends EvalEnv:
	var probe: ProbeRewards

	## Runs right after run_episode makes the fight's rewards and before anything happens, so the probe starts
	## from the same event cursor; it takes over as the fight's rewards and recorder's rewards.
	func _spawn_mobs(start: Vector2, explore: bool, mobs := -1) -> Dictionary:
		probe = ProbeRewards.new(sim, party, rewards.squad_mix)
		rewards = probe
		recorder.rewards = probe
		return super(start, explore, mobs)

	func run_episode() -> Dictionary:
		var report := super()
		if report.is_empty() or probe == null:
			return report
		var values := {}
		for kind: String in probe.values:
			values[kind] = snappedf(float(probe.values[kind]), 0.0001)
		report["reward_values"] = values
		report["probe"] = probe.record()
		return report


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	if not _parse_arguments():
		printerr("Usage: --script res://ai/defend_probe.gd -- --policy <file> --seed <n> --episodes <n> --out <file> [--scripted] [--plain]")
		return 2
	if not NavWorld.ensure_loaded():
		printerr("The native extension did not load.")
		return 2
	var schema := Schema.new()
	if not schema.errors.is_empty():
		printerr("The schema has errors: ", schema.errors)
		return 2
	var settings := _settings()
	if settings.is_empty():
		printerr("Could not read ", SETTINGS_PATH)
		return 2
	if not episodes_file.is_empty():
		var frozen: Variant = JSON.parse_string(FileAccess.get_file_as_string(episodes_file))
		if not frozen is Dictionary or not frozen.get("episodes") is Dictionary:
			printerr("Could not read the episode settings in ", episodes_file)
			return 2
		settings.episodes = frozen.episodes
	var weights := FileAccess.get_file_as_bytes(policy_path)
	if weights.size() < 72 or weights.slice(8, 72).get_string_from_ascii() != schema.hash_hex:
		printerr("The policy %s does not fit this schema." % policy_path)
		return 2
	if squad_mix < 0.0:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REWARDS_PATH))
		squad_mix = float(parsed.mob.get("squad_mix_end", 0.2)) if parsed is Dictionary and parsed.has("mob") else 0.2
	var recorder := Recorder.new(schema)
	var env: EvalEnv = EvalEnv.new(schema, recorder, settings.episodes.duplicate(true), seed_value) if plain else \
			ProbeEnv.new(schema, recorder, settings.episodes.duplicate(true), seed_value)
	env.use_scripted = scripted
	env.set_policy(weights, 1)
	env.squad_mix = squad_mix
	var out := FileAccess.open(out_path + ".tmp", FileAccess.WRITE)
	if out == null:
		printerr("Could not write ", out_path)
		return 2
	var code := 0
	for index in episode_count:
		var report := env.run_episode()
		if report.is_empty():
			printerr("Episode failed: ", env.error)
			code = 1
			break
		report["seed"] = seed_value
		report["index"] = index
		report["classes"] = Array(env.party.classes)
		out.store_line(JSON.stringify(report))
	out.close()
	env.close()
	if code != 0:
		DirAccess.remove_absolute(out_path + ".tmp")
		return code
	if Recorder.rename_retrying(out_path + ".tmp", out_path) != OK:
		printerr("Could not finish ", out_path)
		return 1
	print("Probed %d episodes (%s%s, seed %d)" % [episode_count, "scripted" if scripted else "policy", ", plain" if plain else "", seed_value])
	return 0


func _settings() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if not parsed is Dictionary:
		return {}
	var settings: Dictionary = parsed
	if FileAccess.file_exists(LOCAL_SETTINGS_PATH):
		var local: Variant = JSON.parse_string(FileAccess.get_file_as_string(LOCAL_SETTINGS_PATH))
		if local is Dictionary:
			for key: String in local:
				if local[key] is Dictionary and settings.get(key) is Dictionary:
					settings[key].merge(local[key], true)
				else:
					settings[key] = local[key]
	return settings


func _parse_arguments() -> bool:
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		var value: String = args[index + 1] if index + 1 < args.size() else ""
		match args[index]:
			"--policy":
				policy_path = value
			"--out":
				out_path = value
			"--seed":
				seed_value = int(value)
			"--episodes":
				episode_count = int(value)
			"--scripted":
				scripted = true
			"--plain":
				plain = true
			"--squad-mix":
				squad_mix = float(value)
			"--episodes-file":
				episodes_file = value
	return not policy_path.is_empty() and not out_path.is_empty() and episode_count > 0
