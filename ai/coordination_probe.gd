extends SceneTree
## Measures what teamwork is worth: plays the same seeded fights as ai/evaluate_policies.gd (same settings and seed) with
## hand-written squad tactics (ai/squad_tactics_brain.gd) and writes one JSON line per fight, the fight's report plus
## "squad" (below). ai/training/coordination_probe.py runs it and compares the brains fight by fight.
##
## godot --headless --path <project> --script res://ai/coordination_probe.gd -- --policy <policy.bin> --seed <n>
##   --episodes <n> --out <results.jsonl> --tactic <name> [--squad-mix <f>] [--episodes-file <settings.json>]
##
## --tactic  scripted  the game's native scripted brain
##           control, focus, gather, surround  the scripted brain's GDScript copy with that squad rule
##           net       the policy as the game samples it
##           net_focus the same, with the squad's focus as the target of whatever it does to a player
##
## Only the brain is swapped: the fight's setup draws the same random numbers for every tactic, and the measurements
## only read. Nothing here touches a run folder. "squad" holds:
## - first_down: seconds until the first player went down (-1: none);
## - concentration: while two or more players stand and two or more mobs target one, the mean share of those mobs on the
##   most targeted player, and the samples behind it (concentration_samples). It means the same for every brain;
## - counts: the tactic's own counts (squad_tactics_brain.gd), absent for scripted and net.

const NavWorld = preload("res://mob_sim/mob_nav_world.gd")
const Recorder = preload("res://ai/rollout_recorder.gd")
const Schema = preload("res://ai/mob_schema.gd")
const Clock = preload("res://mob_sim/mob_clock.gd")
const EvalEnv = preload("res://ai/evaluation_env.gd")
const GameTemperatureBrain = preload("res://ai/game_temperature_brain.gd")
const SquadBrain = preload("res://ai/squad_tactics_brain.gd")

const SETTINGS_PATH := "res://ai/training/training.json"
const LOCAL_SETTINGS_PATH := "res://ai/training/training.local.json"
const TACTICS := ["scripted", "control", "focus", "gather", "surround", "net", "net_focus"]

var policy_path := ""
var out_path := ""
var seed_value := 1
var episode_count := 0
var tactic := ""
var squad_mix := -1.0
var episodes_file := ""


## The evaluation episodes with the tactic's brain in place of the usual one.
class SquadEnv extends EvalEnv:
	var tactic := "scripted"
	var squad: SquadBrain
	var _began := 0
	var _first_down := -1
	var _share := 0.0
	var _samples := 0

	func _new_map() -> bool:
		if not super():
			return false
		squad = null
		if tactic != "scripted" and tactic != "net":
			squad = SquadBrain.new()
			if tactic == "net_focus":
				squad.tactic = "focus"
				squad.inner = brain
			else:
				squad.tactic = tactic
			awake_counter.inner = squad
			idle_counter.inner = squad
		return true

	## Runs as each fight starts, before any mob decides.
	func _spawn_mobs(start: Vector2, explore: bool, mobs := -1) -> Dictionary:
		if squad != null:
			squad.start_fight()
		_began = sim.clock.tick
		_first_down = -1
		_share = 0.0
		_samples = 0
		return super(start, explore, mobs)

	func _sample_time(time: Dictionary) -> bool:
		_sample_squad()
		return super(time)

	func _sample_squad() -> void:
		if _first_down < 0 and party.alive_count() < party.count:
			_first_down = sim.clock.tick - _began
		if party.alive_count() < 2:
			return
		var on := PackedInt32Array()
		on.resize(sim.contract.players)
		on.fill(0)
		var aiming := 0
		for slot in sim.pool.active:
			var player: int = sim.pool.enemy_target[slot] - 1
			if player >= 0 and sim.party.targetable(player):
				on[player] += 1
				aiming += 1
		if aiming >= 2:
			var most := 0
			for count in on:
				most = maxi(most, count)
			_share += float(most) / aiming
			_samples += 1

	func run_episode() -> Dictionary:
		var report := super()
		if report.is_empty():
			return report
		# A fight can end on a down between samples.
		if _first_down < 0 and int(report.downs) > 0:
			_first_down = sim.clock.tick - _began
		var measured := {"first_down": snappedf(Clock.to_seconds(_first_down), 0.01) if _first_down >= 0 else -1.0,
			"concentration": snappedf(_share / _samples, 0.0001) if _samples > 0 else -1.0, "concentration_samples": _samples}
		if squad != null:
			measured["counts"] = squad.counts.duplicate()
		report["squad"] = measured
		return report


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	if not _parse_arguments():
		printerr("Usage: --script res://ai/coordination_probe.gd -- --policy <file> --seed <n> --episodes <n> --out <file> --tactic <", "|".join(TACTICS), ">")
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
	var env := SquadEnv.new(schema, Recorder.new(schema), settings.episodes.duplicate(true), seed_value)
	env.tactic = tactic
	env.use_scripted = tactic == "scripted"
	if tactic in ["net", "net_focus"]:
		env.brain_script = GameTemperatureBrain
	env.set_policy(weights, 1)
	if squad_mix >= 0.0:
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
		out.store_line(JSON.stringify(report))
	out.close()
	env.close()
	if code != 0:
		DirAccess.remove_absolute(out_path + ".tmp")
		return code
	if Recorder.rename_retrying(out_path + ".tmp", out_path) != OK:
		printerr("Could not finish ", out_path)
		return 1
	print("Played %d episodes (%s, seed %d)" % [episode_count, tactic, seed_value])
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
			"--tactic":
				tactic = value
			"--squad-mix":
				squad_mix = float(value)
			"--episodes-file":
				episodes_file = value
	return not policy_path.is_empty() and not out_path.is_empty() and episode_count > 0 and tactic in TACTICS
