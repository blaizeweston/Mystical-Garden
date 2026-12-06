extends SceneTree
## Ordinary title/gate, actual boss admission, moving routes, and complete
## active attack sequence at the real gameplay camera. Controlled inputs only.
const Rules=preload("res://drowned_moves.gd")
const Case=preload("res://tests/support/drowned_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Fight=preload("res://drowned_fight.gd")
const Hazards=preload("res://drowned_hazards.gd")
const Clock=preload("res://combat_clock.gd")
var output:String
func _initialize()->void:call_deferred("run")
func run()->void:
	output=OS.get_environment("MYSTICAL_DROWNED_CAPTURE_ROOT")
	var disposable:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(disposable) or not DirAccess.dir_exists_absolute(output) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh isolated normal render storage and actual graphics required");quit(1);return
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed() != OK:
		printerr("FAIL: could not configure the disposable capture window");quit(1);return
	root.size=Vector2i(1100,720)
	var title:Node=load("res://main_menu.tscn").instantiate();title.storage.root_path="user://saves";title.settings_path="user://settings.cfg";title.import_legacy=false;title.restore_last_selection=false
	root.add_child(title);current_scene=title
	title.new_button.pressed.emit();title.creator.name_field.text="Basin Camera Fixture";title.creator.confirmed.emit()
	if current_scene==title:title.new_button.pressed.emit()
	var game:Node=current_scene
	if game==title or not game.persistence_session.can_simulate() or game.is_practice_world():printerr("FAIL: ordinary title entry");quit(1);return
	game.app_settings.values.garden_cinematics=false
	var actor:Dictionary=game.players[1];actor.pos=Vector3(0,0,1.5);game.act(1,false)
	var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).get("pending",[])
	if not game.heart_awakened() or pending.is_empty() or not growth.acknowledge(game,1,str(pending[0].sequence)):printerr("FAIL: normal Heart");quit(1);return
	actor.pos=game.Stage.HEART;game.handle_loadout_action(1,actor,"learn_0_64");actor.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
	if not game.participation.contains(1):printerr("FAIL: ordinary gate");quit(1);return
	game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(Clock.now());var ok:=Case.start(game) and await exercise(game)
	Clock.end_stepped();game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for i in 8:await process_frame
	if ok:print("PASS: ordinary Drowned, active phase and actual route changes at the gameplay camera")
	else:printerr("FAIL: Drowned gameplay camera sequence incomplete")
	quit(0 if ok else 1)
func capture(game:Node,name:String)->bool:
	for _i in 12:
		game._process(.05);await process_frame;await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_png(output.path_join(name+".png"))!=OK:return false
	print("CAPTURE ",name);return true

func exercise(game:Node)->bool:
	var actor:Dictionary=game.players[1];var entry:Vector3=game.battlefield.entry
	actor.pos=entry
	if not await capture(game,"01-entry"):return false
	actor.pos=Case.melee(game);Common.reset_hp(actor)
	if not Case.lock(game,Hazards.SWEEP,Rules.OPENING):return false
	var sweep:=Case.entry(game,Hazards.SWEEP)
	Common.advance(game,int(sweep.launch)+1150)
	if not await capture(game,"02-bank-sweep"):return false
	Common.advance(game,sweep.activate);Common.reset_hp(actor)
	if not Common.strike(game,1,-1):return false
	Case.recover(game);actor.pos=Vector3(4.5,0,-5.4)
	if not Case.cast(game,Hazards.BREACH):return false
	var breach:=Case.entry(game,Hazards.BREACH)
	actor.pos=Common.at_range(game,breach.point,3.4,Vector3.RIGHT)
	for i in 5:
		Common.advance(game,int(breach.launch)+300+i*390)
		if not await capture(game,"swell-%02d"%i):return false
	Common.advance(game,breach.activate);Common.reset_hp(actor)
	if not await capture(game,"03-breached-surface"):return false
	Case.recover(game);actor.pos=Vector3(5.9,0,-5.4)
	if not Case.cast(game,Fight.HATCH):return false
	actor.pos=game.tactics.memory.phase_plan.hatches[0].point.move_toward(Vector3(-10,0,-10),1.7)
	Common.advance(game,game.tactics.strike_at-380)
	if not await capture(game,"04-emerging-minion"):return false
	Common.advance(game,game.tactics.strike_at);Case.clear_minions(game);Case.recover(game)
	actor.pos=entry;Common.reset_hp(actor)
	if not Case.cast(game,Hazards.SURGE):return false
	var surge:=Case.entry(game,Hazards.SURGE)
	Common.advance(game,int(surge.launch)+1600)
	if not await capture(game,"05-threatened-crossing"):return false
	for i in 5:
		Common.advance(game,int(surge.activate)+120+i*120)
		if not await capture(game,"surge-%02d"%i):return false
	Common.advance(game,int(surge.until)+20);actor.pos=entry
	if not await capture(game,"06-same-route-flooded"):return false
	actor.pos=Vector3(-3.15,0,Rules.CROSSING_Z[1])
	if not await capture(game,"07-alternate-causeway"):return false
	Case.recover(game);actor.pos=Vector3(0,0,Rules.CROSSING_Z[1]);Common.reset_hp(actor)
	if not Common.hit_to(game,1,floori(game.encounter_health()*.29)) or not Case.lock(game,Fight.COLLAPSE,Rules.FLOODED):return false
	Common.advance(game,int(game.tactics.memory.phase_plan.began)+800)
	if not await capture(game,"08-collapse-tell"):return false
	var escape:=Fight.escape(game,{},actor.pos,Rules.COLLAPSE_WINDUP,true)
	if not escape.is_finite() or not Common.walk(game,1,escape,game.tactics.strike_at-50):return false
	Common.advance(game,game.tactics.strike_at)
	actor.pos=Vector3(-9.0,0,0)
	for i in 5:
		Common.advance(game,int(game.tactics.memory.phase_plan.began)+250+i*320)
		if not await capture(game,"vortex-%02d"%i):return false
	Common.advance(game,game.tactics.strike_at);actor.pos=Case.melee(game,Vector3.LEFT);Common.reset_hp(actor)
	if not await capture(game,"09-main-body"):return false
	if not Common.strike(game,1,-1):return false
	Case.recover(game);actor.pos=Vector3(-11.5,0,0);Common.reset_hp(actor)
	if not Case.cast(game,Hazards.SLAM):return false
	var slam:=Case.entry(game,Hazards.SLAM)
	for i in 5:
		Common.advance(game,int(slam.launch)+350+i*385)
		if not await capture(game,"slam-%02d"%i):return false
	for i in 5:
		Common.advance(game,int(slam.activate)+130+i*340)
		if not await capture(game,"crest-%02d"%i):return false
	Common.advance(game,int(slam.until)+30);actor.pos=Case.melee(game,Vector3.LEFT);Common.reset_hp(actor)
	if not Common.strike(game,1,-1) or not await capture(game,"10-melee-recovery"):return false
	return true
