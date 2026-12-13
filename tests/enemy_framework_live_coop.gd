extends SceneTree
## Independent ordinary host/guest processes, no Neural Arena or client-side
## damage. The host uses the same generator and scripted resolver as solo.
const Case = preload("res://tests/support/expedition_case.gd")
const SessionCase = preload("res://tests/support/session_case.gd")
const Clock = preload("res://combat_clock.gd")
const Vitals = preload("res://player_vitals.gd")
const Life = preload("res://player_lifecycle.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Framework = preload("res://enemy_framework_encounter.gd")
const Composition = preload("res://wilds_composition.gd")
const Elite = preload("res://elite_enemy.gd")
var game: Node
var base: String
var role: String
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed=true
		printerr("FAIL botanical co-op ",role,": ",message)

func mark(key: String, value: Variant=true) -> void:
	var file := FileAccess.open(base+key,FileAccess.WRITE)
	file.store_var(value)

func marked(key: String) -> bool:
	return FileAccess.file_exists(base+key)

func read(key: String) -> Variant:
	return FileAccess.open(base+key,FileAccess.READ).get_var()

func until(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if role=="host" and not game.is_physics_processing():
			game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()

func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		printerr("FAIL: botanical co-op requires disposable validation storage")
		quit(1)
		return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/botanical-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden"
	game.local_character.path=base+role+".character"
	game.guest_character.path=base+role+".guest"
	game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":
		await host_run()
		Clock.end_stepped()
	else:
		await guest_run()
	game.free()
	if not failed:
		print("PASS: botanical co-op ",role," ordinary spawn, matching three warnings and pools, botanical model, per-participant hit and evade")
	quit(1 if failed else 0)

func host_run() -> void:
	check(Framework.available(),"native framework present")
	check(game.session_world.host()==OK,"opens an ordinary hosted Garden")
	if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))):
		check(false,"registered guest")
		return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true)
		p[Life.STATE]=p[Life.STATE].clear_inactive()
		p[Vitals.STATE]=p[Vitals.STATE].with_hp(100)
		p[Conditions.STATE]=p[Conditions.STATE].clear_grace()
		p.pos=Vector3(0,0,4)
	Case.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	Clock.begin_stepped(20000)
	var seed := -1
	for candidate in range(1,300):
		Case.set_world(game,{"map_seed":candidate})
		game.enemy_kind=Elite.choose(1,7,candidate)
		if 6 in Composition.roster(game,game.Director.scout_count(game)):
			seed=candidate
			break
	check(seed>0,"normal roster includes the redesigned actor")
	if seed<=0: return
	game.reset_encounter(seed)
	var slot := -1
	for i in game.encounter.scout_count():
		if int(game.encounter.scout(i).kind)==6 and Framework.marked(game.encounter.scout(i)):
			slot=i
			break
	check(slot>=0,"botanical actor came from ordinary floor creation")
	if slot<0: return
	game.encounter.despawn(-1)
	for i in game.encounter.scout_count():
		if i!=slot: game.encounter.despawn(i)
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var scout: Dictionary=game.encounter.scout(slot)
	scout.pos=Vector3.ZERO
	scout.engaged=true
	for _i in 180:
		Clock.step()
		game.tick_enemies(1.0/60.0,Clock.now())
		if int(scout.windup)>0: break
	check(scout.get("attack",{}).has("framework_release"),"scripted commitment")
	if not scout.get("attack",{}).has("framework_release"): return
	var points: Array=scout.attack.patches.duplicate()
	check(points.size()==3,"three pools locked")
	if points.size()!=3: return
	mark("warning",{"slot":slot,"points":points})
	if not await until(func():return marked("warn-seen")):
		check(false,"guest saw the exact warning")
		return
	while int(scout.windup)>0:
		Clock.step()
		game.tick_enemies(1.0/60.0,Clock.now())
	check(game.enemy_hazards.size()==3,"one authoritative release")
	if game.enemy_hazards.size()!=3: return
	mark("released")
	if not await until(func():return marked("pools-seen")):
		check(false,"guest saw the three delayed pools")
		return
	var guest:int=game.players.keys().filter(func(i):return i!=1)[0]
	var hit: Dictionary=game.players[guest]
	game.players[1].pos=Vector3(points[0]).lerp(Vector3(points[1]),.5)
	hit.pos=points[0]
	var due:int=game.enemy_hazards[0].activate
	game.Bosses.tick_hazards(game,due)
	check(Vitals.current_hp(hit)<100 and Vitals.current_hp(game.players[1])==100,"only intersecting guest takes actual damage")
	mark("hit",Vitals.current_hp(hit))
	check(await until(func():return marked("hit-seen")),"guest reconciles its authoritative damage")
	mark("done")

func guest_run() -> void:
	check(game.session_world.join("127.0.0.1")==OK,"connects to ordinary Garden")
	if not await until(func():return marked("warning") and game.guest_replication.has_details()):
		check(false,"warning phase")
		return
	var expected:Dictionary=read("warning")
	var slot:int=expected.slot
	check(await until(func():return matching_hints("artillery",expected.points)),"exact three warned center/radius values")
	check(await until(func():return ((game.guest_replication.campaign_word(19+slot) & game.Enemies.BOTANICAL_PRESENTATION)!=0
		and game.stage.scout_models[slot].get("botanical",false))),"guest Stage selects the correct botanical model")
	mark("warn-seen")
	check(await until(func():return marked("released") and matching_hints("hazard",expected.points)),"exact delayed host pool geometry arrives")
	var flights:Array=game.guest_replication.details().get("attack_hints",[]).filter(func(h):return h.has("blight_origin"))
	check(flights.size()==3 and flights.all(func(h):return (h.blight_actor==slot
		and h.blight_origin[1]>2. and is_zero_approx(float(h.blight_phase)))),"guest receives the three matching high-cast origins at release")
	mark("pools-seen")
	var id:=game.multiplayer.get_unique_id()
	check(await until(func():return marked("hit") and game.players.has(id) and is_equal_approx(Vitals.current_hp(game.players[id]),float(read("hit")))),
		"health snapshot reconciles the real pool hit")
	mark("hit-seen")
	check(await until(func():return marked("done")),"host completes")

func matching_hints(role_name: String, points: Array) -> bool:
	var hints: Array=game.guest_replication.details().get("attack_hints",[])
	return points.all(func(point):return hints.any(func(h):
		return (h.role==role_name and Vector3(float(h.to[0]),0,float(h.to[2])).is_equal_approx(point)
			and is_equal_approx(float(h.radius),.5))))
