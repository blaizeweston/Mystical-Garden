extends "res://neural_arena/tests/arena_checks.gd"
## Focused origin reconciliation, with no trained policy or training output.
const Isolation = preload("res://tests/support/orchard_case.gd")
const Balance = preload("res://game_balance.gd")
const Catalog = preload("res://enemy_catalog.gd")
const Training = preload("res://ai/training_env.gd")
const Schema = preload("res://ai/mob_schema.gd")
const Recorder = preload("res://ai/rollout_recorder.gd")
const Sim = preload("res://mob_sim/mob_sim.gd")
const StandIns = preload("res://ai/stand_in_party.gd")
const Battlefield = preload("res://battlefield.gd")

func run()->void:
	if not Isolation.isolated("neural_arena_reconcile"):
		printerr("FAIL isolated fixture root required");quit(1);return
	check(MobNavWorld.ensure_loaded(),"shared native executor available")
	var combat:Dictionary=Balance.values.combat
	check(is_equal_approx(float(combat.speed_multiplier),1.12) and is_equal_approx(float(combat.speed_cap),4.5),"ordinary balance remains unchanged")
	check(is_equal_approx(Pace.SPEED_MULTIPLIER,1.9) and is_equal_approx(Pace.SPEED_CAP,4.2),"origin training pace retained")
	var valid:=true
	for floor_number in range(1,31):
		for definition:Dictionary in Catalog.combat_all():
			var base:=float(definition.speed)
			if base<=0:continue
			var expected:=minf(4.2,base*(1.9+minf(.5,(floor_number-1)*float(combat.speed_per_floor))))
			valid=valid and is_equal_approx(base*Pace.speed_scale(base,floor_number),expected)
	check(valid,"independent training speed formula on floors 1–30")
	check(training_spawn(),"actual training spawn uses independent speed, wind-up and recovery without a model or rollout")
	var before:=write_canaries()
	await test_pace()
	var world:=make_world(make_config(Config.SCRIPTED_BRAIN,{"rootbound":2,"nightbloom":1},1))
	var sandbox:String=world._sandbox
	check(SaveBatch.active and world.progress.save_garden()!=OK and world.local_character.save_profile()!=OK,"arena never persists training resources")
	for _tick in 12:world.step_once()
	await close_world(world)
	check(not SaveBatch.active and not DirAccess.dir_exists_absolute(sandbox),"arena returns to ordinary clock/save mode and retires temporary files")
	for path:String in before:check(FileAccess.get_sha256(path)==before[path],"ordinary-shaped disposable canary unchanged: "+path)
	check(is_equal_approx(float(combat.speed_multiplier),1.12) and is_equal_approx(float(combat.speed_cap),4.5),"arena does not rewrite ordinary speed")
	if failures==0:print("PASS: separate training pace, actual scripted arena and save isolation")
	quit(1 if failures else 0)

func training_spawn()->bool:
	var settings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://ai/training/training.json")).episodes.duplicate(true)
	settings.mutation_chance=0.0
	var schema:=Schema.new()
	var env:=Training.new(schema,Recorder.new(schema),settings,9)
	# Exercise the real training admission owner without constructing a
	# policy, playing an episode, writing rollouts, or touching the model.
	env.floor_number=12;env.field=Battlefield.new();env.field.configure(1,6,137)
	env.sim=Sim.new(8)
	if env.sim.configure(env.field)!=OK:env.close();return false
	env.party=StandIns.new(env.sim,env.field,9)
	var entry:Vector3=env.field.entry
	env.party.reset(["warden"],[Vector2(entry.x,entry.z)],.5)
	env._species=PackedInt32Array([0,1])
	var at:Vector3=env.field.leader
	var slot:=env._spawn(Vector2(at.x,at.z),-1,false)
	var ok:=slot>=0
	if ok:
		var kind:=int(env.sim.pool.species[slot]);var base:float=env.sim.species.speed[kind]
		ok=is_equal_approx(env.sim.pool.speed[slot],base*Pace.speed_scale(base,12)) and is_equal_approx(env.sim.pool.windup_scale[slot],Pace.windup_scale(12)) and is_equal_approx(env.sim.pool.recovery_scale[slot],Pace.recovery_scale(12))
	env.close()
	return ok
