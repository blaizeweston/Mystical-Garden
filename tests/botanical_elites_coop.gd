extends "res://tests/orchard_coop.gd"

const Elite=preload("res://elite_enemy.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Expedition=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")

func run()->void:
	await execute(2,"botanical_elites_coop")
	if not failed:print("PASS: botanical elite co-op ",role," native commitment, model and scaled HP")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(not game.multiplayer.server_relay,"ordinary host publishes its own party roster"):return
	if not require(game.session_world.host()==OK,"ordinary host listening"):return
	if not require(await until(func():return game.players.size()==count and game.players.values().all(func(p):return Session.ready_for(p))),"registered ordinary participants"):return
	if count==4:
		mark("full")
		if not require(await until(func():return marked("overflow")) and game.players.size()==4,"fifth participant refused"):return
	game.set_physics_process(false);Clock.begin_stepped(30000)
	for actor in game.players.values():Expedition.set_membership(game,actor,true)
	Expedition.set_world(game,{"destination":0,"encounter_number":8,"depth":3})
	game.boss_floors[str(game.participation.floor())]=-1
	var seed_value:=1
	while Elite.choose(0,8,seed_value)!=0:seed_value+=1
	game.reset_encounter(seed_value)
	game.encounter.clear_scouts()
	Terrain.walls(game.battlefield,[])
	var body:Dictionary=game.encounter.leader_tactics()
	game.tactics.position=Vector3.ZERO;body.pos=Vector3.ZERO;game.tactics.engaged=true;body.engaged=true
	for actor in game.players.values():actor.pos=Vector3(0,0,3);Case.reset_hp(actor)
	if not require(game.enemy_kind==0 and body.has("framework_kit") and game.prepare_resumed_enemy_framework(),"ordinary selected botanical Brambleknot leader"):return
	for _i in 600:
		Case.step(game)
		if body.windup>0:break
	if not require(body.windup>0 and body.attack.has("framework_release"),"actual native windup"):return
	mark("elite",{"hp":game.encounter_health(),"hints":game.attack_hints_snapshot()})
	if not require(await until(func():return all_marked("elite")),"all guests see actual botanical elite and warning"):return
	var token:int=game.encounter.spawn_identity(-1)
	game.encounter.apply_damage(-1,5,token)
	mark("damage",game.enemy_health())
	if not require(await until(func():return all_marked("damage")),"all guests see scaled health after damage"):return
	mark("done")
	# All authoritative HP receipts have already been acknowledged. Do not
	# force expedition snapshots into connections that are now tearing down.
	require(await until(func():return game.players.size()==1,false),"guests leave normally")

func guest_run()->void:
	game.guest_character.data.name="Orchard "+role;game.guest_character.save_profile()
	if not require(game.session_world.join()==OK,"ordinary guest connects"):return
	if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()),"guest registered"):return
	if not require(not game.multiplayer.server_relay and game.multiplayer.get_peers()==PackedInt32Array([game.HOST]),
		"ordinary guest receives the roster only from the host"):return
	if not require(await until(func():return marked("elite") and game.enemy_kind==0 and game.stage.foe_model.get("botanical",false) and hints().any(func(h):return h.get("actor",h.id)==-1)),"botanical leader and committed warning arrive"):return
	if not require(game.stage.foe_model.model.get_meta("prototype_enemy_id","")==Catalog.get_kind(0).id,"correct new model"):return
	if not require(game.stage.foe_model.model.get_node("BrambleknotPresentation").loaded and game.stage.foe.scale.x>1.0,"actual scaled imported elite model"):return
	if not require(game.enemy_name()=="Elite "+Catalog.get_kind(0).name,"no legacy signature in guest label"):return
	mark("elite-"+role)
	if not require(await until(func():return marked("damage") and game.enemy_health()==int(read("damage"))),"authoritative leader HP arrives"):return
	mark("damage-"+role)
	if not require(await until(func():return marked("done")),"host completes"):return
	game.session_world.leave("Botanical elite fixture")
