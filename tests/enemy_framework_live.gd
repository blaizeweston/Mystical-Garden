extends SceneTree
## Uses the normal host floor creation, roster, scripted decision path, locked
## warning and hazard owner. Controlled clear terrain after the spawn isolates
## geometry and timing from procedural terrain differences.

const Clock = preload("res://combat_clock.gd")
const ExpeditionCase = preload("res://tests/support/expedition_case.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Vitals = preload("res://player_vitals.gd")
const Framework = preload("res://enemy_framework_encounter.gd")
const Attacks = preload("res://enemy_attack.gd")
const Codec = preload("res://expedition_suspend_codec.gd")
const Composition = preload("res://wilds_composition.gd")
const Elite = preload("res://elite_enemy.gd")
const ORCHID := 6
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL botanical host: ",message)


func step(game: Node) -> void:
	Clock.step()
	game.tick_enemies(1.0/60.0,Clock.now())


func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		printerr("FAIL: botanical host requires disposable validation storage")
		quit(1)
		return
	check(Framework.available(),"approved native framework is present")
	if failed:
		quit(1)
		return
	var game: Node = load("res://world.tscn").instantiate()
	var prefix := "res://.godot/botanical-host-" + Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path = prefix+".garden"
	game.local_character.path = prefix+".character"
	game.guest_character.path = prefix+".guest"
	game.settings_path = prefix+".settings"
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var actor: Dictionary = game.players[1]
	ExpeditionCase.set_membership(game, actor, true)
	ExpeditionCase.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	Clock.begin_stepped(10000)
	var seed := -1
	for candidate in range(1,300):
		ExpeditionCase.set_world(game,{"map_seed":candidate})
		game.enemy_kind=Elite.choose(1,7,candidate)
		if ORCHID in Composition.roster(game,game.Director.scout_count(game)):
			seed=candidate
			break
	check(seed>0,"normal composition can select Blightbell by stable catalog ID")
	if seed>0:
		game.reset_encounter(seed)
		var slot := -1
		for i in game.encounter.scout_count():
			if int(game.encounter.scout(i).kind)==ORCHID and Framework.marked(game.encounter.scout(i)):
				slot=i
				break
		check(slot>=0,"ordinary floor creation admits the actual botanical actor")
		if slot>=0:
			await exercise(game,actor,slot)
	Clock.end_stepped()
	game.free()
	if not failed:
		print("PASS: botanical host normal floor spawn, scripted lock, rollback/codec, delayed field, safe evade and visual recovery")
	quit(1 if failed else 0)


func exercise(game: Node, actor: Dictionary, slot: int) -> void:
	game.encounter.despawn(-1)
	for i in game.encounter.scout_count():
		if i!=slot:
			game.encounter.despawn(i)
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var scout: Dictionary = game.encounter.scout(slot)
	scout.pos=Vector3.ZERO
	scout.engaged=true
	actor.pos=Vector3(0,0,4)
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	for _i in 180:
		step(game)
		if int(scout.windup)>0: break
	var locked: Dictionary = scout.get("attack",{})
	check(not locked.is_empty() and locked.has("framework_release"),"scripted controller uses common locked release instead of legacy scout plan")
	if locked.is_empty() or not locked.has("framework_release"):
		return
	var patches: Array = locked.patches.duplicate()
	check(locked.framework_release.hazard_slots==patches.size(),"new committed hazard reservation explicitly matches locked points")
	check(game.Bosses.free_hazard_slots(game)==32-patches.size(),"locked pool positions reserve their real hazard slots")
	var hints: Array = Attacks.scout_hints(game.encounter,game.participation.epoch(),Clock.now(),func(_s):return {})
	check(patches.size()==3 and hints.size()==3 and hints.all(func(h):return is_equal_approx(float(h.radius),.5)),
		"three identical warning and intended pool footprints")
	check(patches[0].distance_to(patches[1])>1.0,"there is a genuine safe space between pools")
	check(game.enemy_hazards.is_empty() and Vitals.current_hp(actor)==100,"no outcome while warning is active")
	var due:int=scout.windup
	var point:Dictionary=game.encounter.savepoint()
	var encoded:=Codec.new().encode(point)
	check(not encoded.is_empty(),"locked geometry serializes as values using the actual suspension codec")
	scout.attack.framework_release.ability="obsolete_blightbell"
	game.enemy_framework.invalidate()
	check(not game.enemy_framework.prepare() and game.enemy_framework.owns(slot),"incompatible captured kit cannot silently fall back to legacy combat")
	game.encounter.restore_savepoint(Codec.new().decode(encoded))
	game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	check(int(scout.windup)==due and scout.attack.patches==patches,"restored wind-up retains its original deadline and points")
	check(scout.attack.framework_release.hazard_slots==patches.size() and game.enemy_framework.prepare(),"new reservation survives the codec and adapter rebuild")
	# Historical locked pool commitments did not have an explicit count.
	scout.attack.framework_release.erase("hazard_slots")
	# The ordinary Blightbell basic costs zero, and is the only admitted
	# slot. Older marked pool commitments with no native mana record can
	# therefore restore without crediting an unproven historical spend.
	scout.erase("framework_mana")
	game.enemy_framework.invalidate()
	check(game.enemy_framework.prepare() and game.Bosses.free_hazard_slots(game)==32-patches.size(),"historical commitment retains the same reservation after adapter rebuild")
	while Clock.now()<due:
		step(game)
	check(game.enemy_hazards.size()==patches.size(),"one release creates each locked pool exactly once after adapter rebuild")
	if game.enemy_hazards.size()!=patches.size():
		return
	for i in patches.size():
		var hazard: Dictionary=game.enemy_hazards[i]
		check(hazard.point==patches[i] and is_equal_approx(float(hazard.radius),.5) and int(hazard.activate)-Clock.now()==300
			and int(hazard.until)-int(hazard.activate)==1650,"host hazard uses the captured footprint, delay and duration")
		check(is_equal_approx(float(hazard.damage),game.Director.Balance.hazard_hit(game,"spores",1.0,"")*.5),"authored scale is applied by the existing hazard balance owner")
		check(int(hazard.source_commitment.token)==game.encounter.token(slot),"pool retains actual attacker identity")
	var flights:Array=game.Bosses.hints(game).filter(func(h):return h.has("blight_origin"))
	check(flights.size()==patches.size() and flights.all(func(h):return (h.blight_actor==slot
		and is_zero_approx(float(h.blight_phase)) and h.blight_origin[1]>2.)),"each accepted Blightbell pool has one just-released high arc")
	var activation:int=game.enemy_hazards[0].activate
	actor.pos=patches[0]
	game.Bosses.tick_hazards(game,activation-1)
	check(Vitals.current_hp(actor)==100,"standing in the warning before pool arrival does no damage")
	actor.pos=Vector3(patches[0]).lerp(Vector3(patches[1]),.5)
	game.Bosses.tick_hazards(game,activation)
	check(Vitals.current_hp(actor)==100,"evading into the real gap avoids damage")
	actor.pos=patches[0]
	game.Bosses.tick_hazards(game,activation+1000)
	check(Vitals.current_hp(actor)<100,"active pool resolves genuine incoming player damage")
	var after:float=Vitals.current_hp(actor)
	game.Bosses.tick_hazards(game,activation+1000)
	check(Vitals.current_hp(actor)==after,"no duplicate tick or release")
	game.Bosses.tick_hazards(game,activation+1650)
	check(game.enemy_hazards.is_empty(),"all expired pools clear")
	var code:int=game.encounter.scout_codes(Clock.now())[slot]
	check((code & game.Enemies.BOTANICAL_PRESENTATION)!=0 and (code & game.Enemies.BOTANICAL_RECOVERY)!=0,
		"real roster projects the botanical model and actual recovery state")
	game.stage.ensure_enemy(game.stage.support_models[slot],game.stage.scout_models[slot],code)
	check(game.stage.scout_models[slot].model.get_meta("prototype_enemy_id","")=="orchid","ordinary Stage selects the prototype only for the marked actor")
	var token:int=game.encounter.token(slot)
	var source:Vector3=scout.pos
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,source,
		{"damage":1000.0,"knockback":0.0},Clock.now())
	check(game.encounter.hp(slot)==0 and game.encounter_kill_records.any(func(row):return row.kind==ORCHID),
		"ordinary accepted player hit defeats the stable species and records its original reward kind")
	var deaths:Array=game.death_events_snapshot()
	check(deaths.size()==1 and (int(deaths[0].code)&game.Enemies.BOTANICAL_PRESENTATION)!=0,
		"botanical death uses the actual prototype rather than the historical animal body")
	game.record_enemy_death(slot,source,source,token)
	check(game.death_events_snapshot().size()==deaths.size(),"duplicate death cannot replay the reward/presentation")
	await process_frame
