extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Elite=preload("res://elite_enemy.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Attack=preload("res://enemy_attack.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:failed=true;printerr("FAIL botanical elite: ",label)
	else:print("PASS ",label)
	return ok

func run()->void:
	if not Common.isolated("botanical_elites"):printerr("FAIL isolated save root required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/botanical-elite-"+Crypto.new().generate_random_bytes(6).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	var player:Dictionary=game.players[1]
	Case.set_membership(game,player,true)
	Clock.begin_stepped(30000)
	var kinds:Array[int]=[]
	for route in 3:
		for kind in Elite.pool(route,18):
			if kind in kinds:continue
			kinds.append(kind)
			var seed_value:=-1
			for seed in range(1,1000):
				if Elite.choose(route,18,seed)==kind:seed_value=seed;break
			if not check(seed_value>0,"normal selection "+str(kind)):continue
			Case.set_world(game,{"destination":route,"encounter_number":18,"depth":3})
			game.set_meta("gate_elite",{})
			game.boss_floors[str(game.participation.floor())]=-1
			game.reset_encounter(seed_value)
			if not exercise(game,player,kind):continue
	check(kinds.size()==15,"all fifteen eligible ordinary gate elites")
	verify_hookthief(game,player)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: full new elite roster, actual shared combat, visuals and existing scaling")
	quit(1 if failed else 0)

func exercise(game:Node,player:Dictionary,kind:int)->bool:
	var label:=str(Catalog.get_kind(kind).name)
	var body:Dictionary=game.encounter.leader_tactics()
	var token:int=game.encounter.spawn_identity(-1)
	if not check(game.enemy_kind==kind and Framework.marked(body) and body.gate_elite and token>0 and game.enemy_health()==game.encounter_health() and body.max_hp==game.encounter_health(),"ordinary elite admission and scaled HP: "+label):return false
	player.pos=game.battlefield.entry;game._process(.05)
	if not check(game.stage.foe_model.get("botanical",false) and game.stage.foe_model.model.get_meta("prototype_enemy_id","")==Catalog.get_kind(kind).id,"actual botanical leader model: "+label):return false
	game.encounter.clear_scouts()
	# Landing and hatch actions require a real room attachment certificate.
	# The collision-only flat fixture cannot establish that certificate.
	if kind in [8,9]:
		var target:=Vector3.INF
		var anchors:Array=game.battlefield.spawn_points.duplicate()
		anchors.push_front(game.tactics.position)
		for origin:Vector3 in anchors:
			target=preload("res://tests/support/huskwhorl_case.gd").drop_point(game,origin) if kind==8 else preload("res://tests/support/sporemidden_case.gd").target(game,origin,5.3)
			if target.is_finite() and game.battlefield.can_spawn(origin):
				game.tactics.position=origin;body.pos=origin
				break
		if not check(target.is_finite(),"certified landing/hatch terrain: "+label):return false
		player.pos=target
	else:
		Terrain.walls(game.battlefield,[])
		game.tactics.position=Vector3.ZERO;body.pos=Vector3.ZERO;player.pos=Vector3(0,0,3)
	game.tactics.engaged=true;body.engaged=true
	if kind==4:body.framework_perched=false;body.erase("framework_perch")
	Common.reset_hp(player)
	if not check(game.prepare_resumed_enemy_framework() and game.enemy_framework.drives_elite(),"native leader admitted: "+label):return false
	var released:=false
	var locked:=false
	for _i in 900:
		Common.reset_hp(player)
		Common.step(game)
		if int(body.windup)>0 and not locked:
			var attack:Dictionary=body.get("attack",{})
			if not check(attack.has("framework_release") and attack.get(Attack.SCOUT_COMMIT,{}).get("slot",-2)==-1 and attack.get(Attack.SCOUT_COMMIT,{}).get("token",0)==token,"actual committed attack: "+label):return false
			# Reconstruct the executor from the canonical captured roster, as
			# guarded resumption does. Do not ask it to choose another attack.
			var saved:Dictionary=game.encounter.savepoint()
			game.enemy_framework.invalidate()
			game.encounter.restore_savepoint(saved)
			body=game.encounter.leader_tactics()
			var restored:bool=game.prepare_resumed_enemy_framework()
			if not restored:printerr("Elite restore diagnostics: ",game.enemy_framework.error," capture=",game.enemy_framework._valid_capture(-1)," cooldowns=",game.enemy_framework._valid_cooldowns(-1)," perch=",game.enemy_framework._valid_perch(-1)," plan=",body.attack)
			if not check(restored and body.attack==attack and game.encounter.spawn_identity(-1)==token,"captured elite survives reconstruction: "+label):return false
			locked=true
		if not game.enemy_framework.sim.abilities.used.is_empty():
			released=true;break
	return check(locked and released and game.encounter.spawn_identity(-1)==token,"shared executor releases the real elite attack: "+label)

func verify_hookthief(game:Node,player:Dictionary)->void:
	const Escape=preload("res://thief_escape.gd")
	Case.set_world(game,{"destination":0,"encounter_number":18,"depth":3})
	var selected:=false
	for seed_value in range(1,300):
		if Elite.choose(0,18,seed_value)!=Escape.KIND:continue
		game.set_meta("gate_elite",{})
		game.boss_floors[str(game.participation.floor())]=-1
		game.reset_encounter(seed_value)
		game.encounter.clear_scouts()
		if not Escape.plan(game.battlefield,game.tactics.position).is_empty():selected=true;break
	if not check(selected,"real Hookthief escape corridor"):return
	var body:Dictionary=game.encounter.leader_tactics()
	var at:Vector3=body.pos
	var token:int=game.encounter.spawn_identity(-1)
	player.pos=game.battlefield.entry
	game.wild_item_drops.assign([{"id":"elite-hook-cargo","owner":1,"stack":{"item":game.Items.part_id(game.Parts.monster_part(0)),"quantity":2},"position":[at.x,0,at.z]}])
	for _i in 300:
		Common.step(game)
		if int(body.windup)>0:break
	if not check(body.get("attack",{}).get("mode","")=="trophy_grab" and body.attack[Attack.SCOUT_COMMIT].token==token,"real leader claims the original trophy"):return
	for _i in 300:
		Common.step(game)
		if not body.get("stolen",[]).is_empty():break
	if not check(body.get("stolen",[]).size()==1 and game.wild_item_drops.is_empty(),"real elite theft retains complete cargo"):return
	game.encounter.apply_damage(-1,game.enemy_health(),token)
	game.record_enemy_death(-1,body.pos,body.pos,token)
	game.record_enemy_death(-1,body.pos,body.pos,token)
	check(game.wild_item_drops.filter(func(drop):return drop.id=="elite-hook-cargo" and drop.owner==1 and drop.stack.quantity==2).size()==1,"elite death returns exact stolen cargo once")
