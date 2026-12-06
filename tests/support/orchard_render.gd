extends SceneTree
## Manual visual evidence from the ordinary gameplay camera and actual host
## attack timeline. No additional preview-only attack implementation.
const Case=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://orchard_moves.gd")
const Fight=preload("res://orchard_fight.gd")
const Clock=preload("res://combat_clock.gd")
const Lair=preload("res://boss_lair_fights.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var output:String
func _initialize()->void:call_deferred("run")

func run()->void:
	output=OS.get_environment("MYSTICAL_ORCHARD_CAPTURE_ROOT")
	var disposable:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(disposable) or not DirAccess.dir_exists_absolute(output) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh isolated ordinary render storage and actual graphics required");quit(1);return
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed() != OK:
		printerr("FAIL: could not configure the disposable capture window");quit(1);return
	root.size=Vector2i(1100,720)
	var title:Node=load("res://main_menu.tscn").instantiate()
	title.storage.root_path="user://saves";title.settings_path="user://settings.cfg";title.import_legacy=false;title.restore_last_selection=false
	root.add_child(title);current_scene=title
	title.new_button.pressed.emit();title.creator.name_field.text="Orchard Camera Fixture";title.creator.confirmed.emit()
	if current_scene==title:title.new_button.pressed.emit()
	var game:Node=current_scene
	if game==title or not game.persistence_session.can_simulate() or game.is_practice_world():printerr("FAIL: ordinary title entry ",title.notice.text);quit(1);return
	game.app_settings.values.garden_cinematics=false
	var player:Dictionary=game.players[1];player.pos=Vector3(0,0,1.5);game.act(1,false)
	var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).get("pending",[])
	if not game.heart_awakened() or pending.is_empty() or not growth.acknowledge(game,1,str(pending[0].sequence)):printerr("FAIL: ordinary Heart awakening");quit(1);return
	player.pos=game.Stage.HEART;game.handle_loadout_action(1,player,"learn_0_64");player.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
	if not game.participation.contains(1):printerr("FAIL: normal gate");quit(1);return
	game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(Clock.now())
	var ok:=Case.start(game) and await exercise(game)
	Clock.end_stepped()
	game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for _i in 8:await process_frame
	if ok and not is_instance_valid(game):print("PASS: actual Orchard combat phases rendered at the ordinary gameplay camera")
	else:printerr("FAIL: Orchard visual progression incomplete")
	quit(0 if ok else 1)

func capture(game:Node,name:String,frames:=6)->bool:
	var times:Array[float]=[];var tick:=Time.get_ticks_usec()
	for _i in frames:
		game._process(.05)
		await process_frame;await RenderingServer.frame_post_draw
		var next:=Time.get_ticks_usec();times.append(float(next-tick)/1000.0);tick=next
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty():return false
	var path:=output.path_join(name+".png")
	if frame.save_png(path)!=OK:return false
	times.sort()
	print("CAPTURE ",name," at ",Clock.now()," frames=",frames," cap=",Engine.max_fps," p50_ms=",snappedf(times[floori(float(frames-1)*.5)],.01)," p95_ms=",snappedf(times[ceili(float(frames-1)*.95)],.01)," max_ms=",snappedf(times.back(),.01)," primitives=",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," draws=",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	return true

func exercise(game:Node)->bool:
	var player:Dictionary=game.players[1]
	player.pos=game.battlefield.entry
	if not await capture(game,"00-orchard-entry",16):return false
	if not Case.walk(game,1,Vector3(0,0,-15.0),Clock.now()+3500):return false
	if game.tactics.engaged or not await capture(game,"00-broken-rows",16):return false
	var origin:Vector3=game.tactics.position
	player.pos=Case.at_range(game,origin,5.5,Vector3.BACK)
	if not await capture(game,"01-grove-rest"):return false
	player.pos=Case.at_range(game,origin,3.5,Vector3.LEFT)
	if not await capture(game,"01-grove-close"):return false
	player.pos=Case.at_range(game,origin,7.5,Vector3.LEFT)
	# Fixed observer position during the ordinary approach: no attack plan.
	var walk_start:=Clock.now()
	for index in 30:
		Case.advance(game,walk_start+roundi(float(index+1)*1000.0/12.0))
		if not await capture(game,"walk-%02d"%index,2 if index>0 else 8):return false
	if not Case.lock(game,"orchard_spin"):return false
	var plan:Dictionary=game.tactics.memory.lair_plan
	for index in 32:
		Case.advance(game,int(plan.began)+roundi(float(plan.windup)*float(index)/32.0))
		if not await capture(game,"spin-%02d"%index,2 if index>0 else 8):return false
	Case.advance(game,game.tactics.strike_at)
	if not await capture(game,"02-spin-hit"):return false
	var spin_released:=Clock.now()
	for index in 26:
		Case.advance(game,spin_released+roundi(float(index+1)*1000.0/12.0))
		if not await capture(game,"spin-recovery-%02d"%index,2):return false
	player.pos=Case.at_range(game,game.tactics.position,6.0,Vector3.LEFT);Case.reset_hp(player)
	if not Case.lock(game,"orchard_slam"):return false
	plan=game.tactics.memory.lair_plan;var due:int=game.tactics.strike_at;origin=plan.origin
	player.pos=Case.at_range(game,origin,6.0,Vector3.LEFT)
	for index in 30:
		Case.advance(game,int(plan.began)+roundi(float(plan.windup)*float(index)/31.0))
		if not await capture(game,"slam-%02d"%index,2 if index>0 else 8):return false
		if index==24 and not await capture(game,"03-slam-hang"):return false
	Case.advance(game,due)
	if not await capture(game,"03-slam-body-contact"):return false
	Case.advance(game,due+350)
	if not await capture(game,"04-root-slam-crest"):return false
	if not Case.dodge(game,1,origin):return false
	Case.advance(game,due+600)
	if not await capture(game,"05-wave-dodge"):return false
	Case.advance(game,due+Rules.HEAVY_WAVE.duration+60)
	if not await capture(game,"06-slam-recovery"):return false
	player.pos=Case.at_range(game,game.tactics.position,4.8,Vector3.BACK);Case.reset_hp(player)
	if not Case.lock(game,"orchard_spin"):return false
	plan=game.tactics.memory.lair_plan
	Case.advance(game,int(plan.began)+850)
	if not await capture(game,"07-spin-windup"):return false
	Case.advance(game,int(game.tactics.strike_at)-60)
	if not await capture(game,"08-spin-commit"):return false
	Case.advance(game,game.tactics.strike_at)
	if not await capture(game,"09-spin-recovery"):return false
	Case.reset_hp(player)
	if not Case.hit_to(game,1,floori(float(game.encounter_health())*.63)):return false
	player.pos=Case.at_range(game,game.tactics.position,6.5,Vector3.BACK)
	if not Case.lock(game,"orchard_slam",5000):return false
	Case.advance(game,game.tactics.strike_at)
	var first:=Case.wave(game,"small")
	if first.is_empty():return false
	var released:int=first.activate;origin=first.point
	player.pos=Case.at_range(game,origin,6.0,Vector3.BACK)
	Case.advance(game,released+420)
	if not await capture(game,"10-middle-small-wave"):return false
	player.pos=Case.at_range(game,origin,7.4,Vector3.BACK)
	Case.advance(game,released+Rules.SMALL_DELAYS_MS[1]+1000)
	if Case.rockfall(game).is_empty() or not await capture(game,"11-rockfall-in-flight"):return false
	player.pos=player.pos.move_toward(origin,3.2)
	Case.advance(game,released+Rules.SMALL_DELAYS_MS[1]+Rules.ROCK_DELAY_MS+40)
	if not await capture(game,"12-rockfall-contact"):return false
	Case.reset_hp(player);player.pos=Case.at_range(game,origin,6.0,Vector3.BACK)
	for index in 26:
		Case.advance(game,released+Rules.FINISHER_DELAY_MS-2150+roundi(float(index)*2150.0/26.0))
		if not await capture(game,"finisher-%02d"%index,2 if index>0 else 8):return false
		if index==22 and not await capture(game,"13-finisher-anticipation"):return false
	Case.advance(game,released+Rules.FINISHER_DELAY_MS+400)
	if not await capture(game,"14-finisher-front"):return false
	Case.advance(game,released+Rules.FINISHER_DELAY_MS+Rules.HEAVY_WAVE.duration+80)
	Case.reset_hp(player)
	if not Case.hit_to(game,1,floori(float(game.encounter_health())*.29)):return false
	# Same normal camera and location before and after the physical wall.
	var comparison:=Vector3(-11.45,0,-2.0)
	player.pos=comparison
	if not await capture(game,"15a-seam-before-cage",16):return false
	# Stay completely idle at the extreme entrance. The camera follows the
	# actual host's non-damaging displacement, not a fixture-set position.
	player.pos=Vector3(0,0,-24.3)
	if not Case.lock(game,"orchard_cage_rise",12000):return false
	plan=game.tactics.memory.lair_plan
	Case.advance(game,int(plan.began)+roundi(float(plan.windup)*.12))
	if not await capture(game,"15-future-root-cage"):return false
	for index in 7:
		Case.advance(game,int(plan.began)+roundi(float(plan.windup)*(.22+.115*index)))
		if not await capture(game,"cage-contraction-%02d"%index,8):return false
	Case.advance(game,game.tactics.strike_at-120)
	if not await capture(game,"15-late-emerging-roots",12):return false
	Case.advance(game,game.tactics.strike_at)
	if not await capture(game,"15c-carried-player-inside",12):return false
	var wall_slots:=Case.wall_slots(game)
	if wall_slots.size()!=3:return false
	player.pos=comparison
	if not await capture(game,"15b-same-route-closed",16):return false
	var wall:Vector3=game.encounter.position(wall_slots[0])
	player.pos=wall.move_toward(Vector3.ZERO,2.8)
	if not await capture(game,"16-cage-wall-and-tendril"):return false
	player.pos=wall.normalized()*3.7
	if not Case.lock(game,"root_sweep",4000):return false
	plan=game.tactics.memory.lair_plan
	Case.advance(game,int(plan.began)+950)
	if not await capture(game,"17-anchored-short-sweep"):return false
	player.pos=wall.move_toward(Vector3.ZERO,4.7)
	Case.advance(game,game.tactics.strike_at)
	var active:Array[int]=Case.wall_slots(game).filter(func(slot):return int(game.encounter.scout(slot).windup)>0)
	if active.is_empty():return false
	var slot:int=active[0];var scout:Dictionary=game.encounter.scout(slot)
	Case.advance(game,int(scout.windup)-220)
	if not await capture(game,"18-wall-lash"):return false
	player.pos=Vector3(scout.pos).move_toward(Vector3.ZERO,2.5);Case.reset_hp(player)
	Outgoing.hit_world(game,1,slot,player.pos,{"affinity_hp":game.encounter.hp(slot),"damage":0.0,"knockback":0.0},Clock.now())
	if game.encounter.alive(slot):return false
	if not await capture(game,"19-destroyed-tendril"):return false
	player.pos=Vector3(0,0,-5)
	if not Case.lock(game,"orchard_slam",5000):return false
	plan=game.tactics.memory.lair_plan;Case.advance(game,int(plan.began)+1000)
	return await capture(game,"20-anchored-slam")
