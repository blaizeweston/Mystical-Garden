extends SceneTree
## Ordinary gate entry, normally generated bosses and actual HUD at the
## gameplay camera. Controlled fixture positioning and real health changes.
const Common=preload("res://tests/support/orchard_case.gd")
const Drowned=preload("res://tests/support/drowned_case.gd")
const Matriarch=preload("res://tests/support/matriarch_case.gd")
const Bloom=preload("res://tests/support/bloom_case.gd")
const Discovery=preload("res://boss_discovery.gd")
const Clock=preload("res://combat_clock.gd")
var output: String

func _initialize()->void:call_deferred("run")
func run()->void:
	output=OS.get_environment("MYSTICAL_BOSS_HUD_CAPTURE_ROOT")
	var disposable:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(disposable) or not DirAccess.dir_exists_absolute(output) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh isolated rendered root required");quit(1);return
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed() != OK:
		printerr("FAIL: could not configure the disposable capture window");quit(1);return
	root.size=Vector2i(1100,720)
	var title:Node=load("res://main_menu.tscn").instantiate()
	title.storage.root_path="user://saves";title.settings_path="user://settings.cfg";title.import_legacy=false;title.restore_last_selection=false
	root.add_child(title);current_scene=title
	title.new_button.pressed.emit();title.creator.name_field.text="Boss HUD Camera Fixture";title.creator.confirmed.emit()
	if current_scene==title:title.new_button.pressed.emit()
	var game:Node=current_scene
	if game==title or not game.persistence_session.can_simulate() or game.is_practice_world():printerr("FAIL ordinary title");quit(1);return
	game.app_settings.values.garden_cinematics=false
	var actor:Dictionary=game.players[1];actor.pos=Vector3(0,0,1.5);game.act(1,false)
	var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).get("pending",[])
	if not game.heart_awakened() or pending.is_empty() or not growth.acknowledge(game,1,str(pending[0].sequence)):printerr("FAIL ordinary Heart");quit(1);return
	actor.pos=game.Stage.HEART;game.handle_loadout_action(1,actor,"learn_0_64");actor.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
	if not game.participation.contains(1):printerr("FAIL ordinary gate");quit(1);return
	game.set_process(false);game.set_physics_process(false);Clock.begin_stepped(Clock.now())
	var ok:=await exercise(game)
	Clock.end_stepped();game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for i in 8: await process_frame
	if ok:print("PASS: four ordinary boss HUDs rendered")
	else:printerr("FAIL: incomplete HUD evidence")
	quit(0 if ok else 1)

func capture(game:Node,name:String,frames:=12)->bool:
	for i in frames:
		game._process(.05);await process_frame;await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_png(output.path_join(name+".png"))!=OK:return false
	print("CAPTURE ",name," ",frame.get_size()," ",game.ui._player_hud.boss_panel.view);return true

func exercise(game:Node)->bool:
	for kind in [20,21,22,23]:
		var fixture={20:Common,21:Drowned,22:Matriarch,23:Bloom}[kind]
		if not fixture.start(game):return false
		var actor:Dictionary=game.players[1]
		var panel:Control=game.ui._player_hud.boss_panel
		var margin:=Discovery.body_margin(kind,game.tactics.boss_phase,true)
		actor.pos=Common.at_range(game,game.tactics.position,6.8+margin+.65)
		if not Vector3(actor.pos).is_finite():return false
		if not await capture(game,"%d-hidden"%kind) or panel.visible:return false
		actor.pos=Common.at_range(game,game.tactics.position,4.0 if kind!=21 else 5.8)
		if not Vector3(actor.pos).is_finite():return false
		Common.step(game)
		if not await capture(game,"%d-full"%kind) or not panel.visible:return false
		if not Common.hit_to(game,1,maxi(1,floori(game.encounter_health()*.08))):return false
		if not await capture(game,"%d-low"%kind) or panel.view.hp!=game.enemy_health():return false
		for width in [760,1280]:
			root.size=Vector2i(width,650 if width==760 else 800)
			if not await capture(game,"%d-low-%d"%[kind,width]):return false
		root.size=Vector2i(1100,720)
	return true
