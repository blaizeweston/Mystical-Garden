extends "res://tests/garden_growth_coop.gd"

func finish_fixture() -> void:
	quit(1 if failed else 0)

func storage_prefix() -> String:return "heart-awakening-net-"

func host_run() -> void:
	game.progress.initialize_dormant()
	check(game.progress.save_garden()==OK,"persist fresh dormant fixture")
	game.stage.experimental_garden.sync_inventory()
	check(game.session_world.host()==OK,"host opens dormant Garden")
	if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))):
		check(false,"guest admitted");return
	var peer: int=game.players.keys().filter(func(id):return id!=1)[0]
	game.players[peer].pos=Vector3(0,0,1.4)
	mark("ready")
	if not await until(func():return game.progress.heart.awakened):check(false,"guest awakened shared Heart");return
	game.players[1].pos=Vector3(0,0,1.5)
	check(not Service.awaken(game,1) and game.progress.structures.next_id==5,"second activation cannot grant another starter set")
	check(Service.projection(game,1).pending.all(func(e):return e.kind!="awakening"),"spectator camera is independent")
	if not await until(func():return marked("received")):check(false,"initiating guest received committed state and scene");return
	if not await until(func():return marked("rejoined")):check(false,"guest rejoined completed Garden");return
	check(is_equal_approx(game.stage.experimental_garden.heart.trunk_opacity,1.) and is_equal_approx(game.stage.experimental_garden.heart.canopy_opacity,1.),"guest visibility preferences leave the host view alone")
	mark("done")
	check(await until(func():return marked("guest-offline") and game.multiplayer.get_peers().is_empty()),"guest leaves cleanly")

func guest_run() -> void:
	check(game.session_world.join()==OK,"guest joins")
	if not await until(func():return game.network_session.role()=="Guest" and marked("ready") and not game.heart_awakened()):check(false,"guest sees dormant projection");return
	game.request_action.rpc_id(1,false)
	if not await until(func():return game.heart_awakened() and Service.projection(game,game.local_player_id()).get("pending",[]).any(func(e):return e.kind=="awakening") and game.stage.experimental_garden.bed_ids.size()==3):
		check(false,"shared starter layout and private scene arrive");return
	game.app_settings.values.heart_opacity=0.25
	game.app_settings.values.canopy_opacity=0.5
	game.stage.experimental_garden._apply_ambient()
	mark("received")
	game.session_world.leave("Interrupt awakening")
	game.ui.close_panels()
	check(game.session_world.join()==OK,"rejoin after interrupting scene")
	if not await until(func():return game.network_session.role()=="Guest" and game.heart_awakened() and game.stage.experimental_garden.bed_ids.size()==3):
		check(false,"rejoin receives complete layout");return
	check(Service.projection(game,game.local_player_id()).get("pending",[]).all(func(e):return e.kind!="awakening"),"new binding does not replay the cinematic")
	check(is_equal_approx(game.stage.experimental_garden.heart.trunk_opacity,0.25) and is_equal_approx(game.stage.experimental_garden.heart.canopy_opacity,0.5),"guest retains local visibility after a host snapshot and rejoin")
	mark("rejoined")
	check(await until(func():return marked("done")),"host finishes")
