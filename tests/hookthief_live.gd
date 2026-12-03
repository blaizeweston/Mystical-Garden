extends SceneTree
## Real ordinary floor selection, scripted directional rake, host-owned
## committed trophy grab, existing chase/recovery and escape accounting.
const Clock = preload("res://combat_clock.gd")
const Case = preload("res://tests/support/expedition_case.gd")
const Framework = preload("res://enemy_framework_encounter.gd")
const Composition = preload("res://wilds_composition.gd")
const Elite = preload("res://elite_enemy.gd")
const Escape = preload("res://thief_escape.gd")
const Attacks = preload("res://enemy_attack.gd")
const Vitals = preload("res://player_vitals.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Life = preload("res://player_lifecycle.gd")
const Codec = preload("res://expedition_suspend_codec.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed=true
		printerr("FAIL Hookthief host: ",message)

func step(game: Node) -> void:
	Clock.step()
	game.tick_enemies(1.0/60.0,Clock.now())

func until_clock(game: Node, due: int) -> void:
	while Clock.now()<due:
		step(game)

func close_position(game: Node, origin: Vector3) -> Vector3:
	for distance in [.7,.85,1.0]:
		for i in 16:
			var at: Vector3=origin+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*float(distance)
			if not game.battlefield.occupied(at,.42) and game.battlefield.clear_line(origin,at):
				return at
	return Vector3.INF

func generate(game: Node) -> int:
	Case.set_world(game,{"destination":0,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(0,7,seed,int(game.get_meta("gate_elite",{}).get("kind",-1)))
		if not Escape.KIND in Composition.roster(game,game.Director.scout_count(game)): continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			if not game.encounter.alive(slot): continue
			var body:Dictionary=game.encounter.scout(slot)
			if int(body.kind)==Escape.KIND and Framework.marked(body) and not Escape.plan(game.battlefield,body.pos).is_empty() and close_position(game,body.pos).is_finite():
				return slot
	return -1

func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		printerr("FAIL: Hookthief requires disposable validation storage")
		quit(1)
		return
	check(Framework.available(),"approved native framework present")
	if failed: quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var prefix:="res://.godot/hookthief-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=prefix+".garden"
	game.local_character.path=prefix+".character"
	game.guest_character.path=prefix+".guest"
	game.settings_path=prefix+".settings"
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var player:Dictionary=game.players[1]
	Case.set_membership(game,player,true)
	player[Vitals.STATE]=player[Vitals.STATE].with_hp(100)
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Clock.begin_stepped(10000)
	var slot:=generate(game)
	check(slot>=0,"ordinary generated roster admits a Hookthief with reachable terrain and escape")
	if slot>=0: exercise(game,player,slot)
	Clock.end_stepped()
	game.free()
	if not failed:
		print("PASS: Hookthief normal generation, rake and evade, exact committed trophy grab, carry/escape, recovery and duplicate rejection")
	quit(1 if failed else 0)

func wait_for_rake(game: Node, player: Dictionary, scout: Dictionary) -> bool:
	for _i in 240:
		var at:=close_position(game,scout.pos)
		if at.is_finite():player.pos=at
		step(game)
		if int(scout.windup)>0:
			return scout.get("attack",{}).get("framework_release",{}).has("sector")
	return false

func trophy(game: Node, key: String, at: Vector3) -> Dictionary:
	return {"id":key,"owner":1,"stack":{"item":game.Items.part_id(game.Parts.monster_part(0)),"quantity":2},
		"position":[at.x,0,at.z]}

func add_participant(game: Node, reference: Dictionary, peer: int, at: Vector3) -> Dictionary:
	var actor:Dictionary=reference.duplicate(true)
	actor.seed_owner="hookthief-test-participant-%d"%peer
	actor[Life.STATE]=Life.start_life()
	actor[Vitals.STATE]=Vitals.Health.new(100,100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	actor.pos=at
	Case.install_actor(game,peer,actor)
	return actor

func start_grab(game: Node, scout: Dictionary, key: String) -> bool:
	game.wild_item_drops.assign([trophy(game,key,scout.pos)])
	until_clock(game,int(scout.ready))
	# A skirmisher can move during recovery. Wait for the real host approach
	# instead of assuming it is still within 1.15 m on the first ready tick.
	for _i in 240:
		step(game)
		if int(scout.windup)>Clock.now():break
	var plan:Dictionary=scout.get("attack",{})
	var accepted:bool=(int(scout.windup)>Clock.now() and plan.get("mode","")=="trophy_grab"
		and plan.get("drop_id","")==key and plan.has(Attacks.SCOUT_COMMIT) and game.wild_item_drops.size()==1)
	if not accepted:
		print("GRAB_DIAGNOSTIC ",{"key":key,"now":Clock.now(),"ready":scout.ready,"windup":scout.windup,"mode":plan.get("mode",""),
			"actor":scout.pos,"drop_position":game.wild_item_drops[0].position if not game.wild_item_drops.is_empty() else [],"rooted":scout.rooted_until})
	return accepted

func exercise(game: Node, player: Dictionary, slot: int) -> void:
	game.encounter.despawn(-1)
	for i in game.encounter.scout_count():
		if i!=slot: game.encounter.despawn(i)
	var scout:Dictionary=game.encounter.scout(slot)
	scout.engaged=true
	check(wait_for_rake(game,player,scout),"scripted base rake locks the actual directional sector")
	if failed: return
	var plan:Dictionary=scout.attack
	var sector:Dictionary=plan.framework_release.sector
	check(plan.role=="enemy_sweep" and is_equal_approx(float(plan.span),1.65) and is_equal_approx(float(plan.radius),float(sector.radius)),
		"warning has exact committed sector angle and radius")
	var from:=Vector3(sector.from.x,0,sector.from.y)
	var forward:=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from+forward*.45
	var due:int=scout.windup
	var token:int=game.encounter.token(slot)
	var save:=Codec.new().encode(game.encounter.savepoint())
	check(not save.is_empty(),"sector commitment is a value-only suspension record")
	game.encounter.restore_savepoint(Codec.new().decode(save))
	game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	check(game.encounter.token(slot)==token and scout.attack.framework_release.sector==sector,"locked rake restores exact source and area")
	var ally:=add_participant(game,player,2,from+forward*.35)
	var outside:=add_participant(game,player,3,from-forward*.35)
	until_clock(game,due)
	check(Vitals.current_hp(player)<100 and Vitals.current_hp(ally)<100 and Vitals.current_hp(outside)==100 and int(scout.windup)==0,
		"accepted rake hits all intersecting participants and excludes the one behind")
	Case.remove_actor(game,2)
	Case.remove_actor(game,3)
	var hp:float=Vitals.current_hp(player)
	until_clock(game,int(scout.ready))
	check(wait_for_rake(game,player,scout),"second rake independently locks")
	if failed: return
	sector=scout.attack.framework_release.sector
	from=Vector3(sector.from.x,0,sector.from.y)
	forward=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=from-forward*.4
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	until_clock(game,int(scout.windup))
	check(Vitals.current_hp(player)==hp,"an ordinary player sidesteps behind the sector and is not hit")
	until_clock(game,int(scout.ready))
	check(wait_for_rake(game,player,scout),"third cast commits the original target life")
	if failed: return
	sector=scout.attack.framework_release.sector
	from=Vector3(sector.from.x,0,sector.from.y)
	forward=Vector3(sector.facing.x,0,sector.facing.y)
	player[Life.STATE]=Life.start_life()
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	player.pos=from+forward*.4
	until_clock(game,int(scout.windup))
	check(Vitals.current_hp(player)==hp,"new target life is not hit by a commitment to the previous life")
	player.pos=game.battlefield.entry
	check(start_grab(game,scout,"withdrawn"),"host-owned loot grab locks a real drop without removing it early")
	if failed: return
	game.wild_item_drops.clear()
	until_clock(game,int(scout.windup))
	check(scout.get("stolen",[]).is_empty(),"a drop picked up before the grab does not reappear")
	check(start_grab(game,scout,"fixture-cargo"),"next accepted grab locks the next exact drop")
	if failed: return
	due=int(scout.windup)
	save=Codec.new().encode(game.encounter.savepoint())
	game.encounter.restore_savepoint(Codec.new().decode(save))
	game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	until_clock(game,due)
	check(game.wild_item_drops.is_empty() and scout.get("stolen",[]).size()==1 and scout.has("escape"),"genuine host release transfers exactly one accepted cargo into the existing thief owner")
	if failed: return
	var carry_code:int=game.encounter.scout_codes(Clock.now())[slot]
	check((carry_code&game.Enemies.BOTANICAL_CARRY)!=0,"carrier state is present in the existing roster packet")
	var visual:Dictionary=game.stage.scout_models[slot]
	game.stage.ensure_enemy(game.stage.support_models[slot],visual,carry_code)
	game.stage.animate_enemy(game.stage.support_models[slot],visual,game.stage.WILD_OFFSET+scout.pos,false,.1)
	check(visual.model.get_node("LowBody/CarrySocket").visible,"visible cargo follows the real carried trophy state")
	var before:Vector3=scout.pos
	for _i in 20: step(game)
	check(not scout.pos.is_equal_approx(before) or int(scout.escape.burrow_until)>0,"existing chase advances on the canonical route")
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	check(game.encounter.hp(slot)==0 and game.wild_item_drops.filter(func(drop):return drop.id=="fixture-cargo" and drop.owner==1 and drop.stack.quantity==2).size()==1,
		"defeating the carrier restores the exact original drop once")
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	check(game.wild_item_drops.filter(func(drop):return drop.id=="fixture-cargo").size()==1,"duplicate defeat cannot restore a second trophy")
	# A second marked actor exercises the natural escape outcome, without
	# creating a synthetic death or reward receipt.
	var runner:Dictionary=game.make_scout(Escape.KIND,before,3)
	Framework.mark_new(runner)
	game.encounter.clear_scouts()
	game.encounter.register_scout(runner)
	clock_ready(game,runner)
	check(start_grab(game,runner,"escape-cargo"),"next grounded Hookthief commits another grab")
	if failed:return
	until_clock(game,int(runner.windup))
	check(runner.has("escape"),"second carrier enters real escape route")
	if failed:return
	var kills:int=game.encounter_kill_records.size()
	for _i in 1800:
		step(game)
		if not game.encounter.alive(0):break
	check(not game.encounter.alive(0) and runner.get("escaped",false) and game.encounter_kill_records.size()==kills and game.wild_item_drops.is_empty(),
		"escape removes the carrier and cargo without duplicating a kill or reward")

func clock_ready(game: Node, scout: Dictionary) -> void:
	scout.ready=Clock.now()
	game.enemy_framework.invalidate()
