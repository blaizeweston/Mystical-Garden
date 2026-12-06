extends SceneTree
## Real normal-gameplay camera samples from a fresh disposable title/gate
## session. Captured at host deadlines, never from idle preview-only copies.
const Case=preload("res://tests/support/bloom_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://bloom_moves.gd")
const Fight=preload("res://bloom_fight.gd")
const Clock=preload("res://combat_clock.gd")
var output:String
func _initialize()->void:call_deferred("run")

func run()->void:
	output=OS.get_environment("MYSTICAL_BLOOM_CAPTURE_ROOT")
	var disposable:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(disposable) or not DirAccess.dir_exists_absolute(output) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh isolated normal render storage and actual graphics required");quit(1);return
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed() != OK:
		printerr("FAIL: could not configure the disposable capture window");quit(1);return
	root.size=Vector2i(1100,720)
	var title:Node=load("res://main_menu.tscn").instantiate();title.storage.root_path="user://saves";title.settings_path="user://settings.cfg";title.import_legacy=false;title.restore_last_selection=false
	root.add_child(title);current_scene=title
	title.new_button.pressed.emit();title.creator.name_field.text="Bloom Camera Fixture";title.creator.confirmed.emit()
	if current_scene==title:title.new_button.pressed.emit()
	var game:Node=current_scene
	if game==title or not game.persistence_session.can_simulate() or game.is_practice_world():printerr("FAIL: normal title entry");quit(1);return
	game.app_settings.values.garden_cinematics=false
	var player:Dictionary=game.players[1];player.pos=Vector3(0,0,1.5);game.act(1,false)
	var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).get("pending",[])
	if not game.heart_awakened() or pending.is_empty() or not growth.acknowledge(game,1,str(pending[0].sequence)):printerr("FAIL: ordinary Heart awakening");quit(1);return
	player.pos=game.Stage.HEART;game.handle_loadout_action(1,player,"learn_0_64");player.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
	if not game.participation.contains(1):printerr("FAIL: normal gate");quit(1);return
	game.set_process(false);game.set_physics_process(false);Clock.begin_stepped(Clock.now())
	var ok:=Case.start(game) and await exercise(game)
	Clock.end_stepped();game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for _i in 8:await process_frame
	if ok and not is_instance_valid(game):print("PASS: actual Nameless Bloom active phases rendered at normal gameplay camera")
	else:printerr("FAIL: Bloom render sequence incomplete")
	quit(0 if ok else 1)

func capture(game:Node,name:String,frames:=6)->bool:
	for _i in frames:
		game._process(.05);await process_frame;await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_png(output.path_join(name+".png"))!=OK:return false
	print("CAPTURE ",name," at ",Clock.now());return true

func advance_alive(game:Node,due:int)->void:
	while Clock.now()<due and game.participation.active():
		if Common.hp(game.players[1])<45:Common.reset_hp(game.players[1])
		Common.step(game)

func exercise(game:Node)->bool:
	var player:Dictionary=game.players[1]
	player.pos=game.battlefield.entry
	if not await capture(game,"01-garden-entry-before-combat",12):return false
	if not Common.walk(game,1,Vector3(0,0,-7.45),Clock.now()+1400):return false
	if not await capture(game,"02-approach-between-guardian-beds",12):return false
	player.pos=Case.at_ring(3.3)
	if not Case.lock_phase(game,"bloom_rings",Rules.OPENING):return false
	var first:=Case.ring(game,0);var second:=Case.ring(game,1);var third:=Case.ring(game,2);var fourth:=Case.ring(game,3)
	Common.advance(game,int(first.launch)+780)
	if not await capture(game,"03-inner-ring-warning"):return false
	Common.advance(game,int(first.activate)+40)
	if not await capture(game,"04-inner-impact"):return false
	player.pos=Case.at_ring(5.8);Common.reset_hp(player)
	if not Common.walk(game,1,Case.at_ring(3.3),int(second.activate)-75):return false
	if not await capture(game,"05-walk-into-cleared-band"):return false
	Common.advance(game,int(second.activate)+45)
	if Common.hp(player)!=100 or not await capture(game,"06-second-ring-erupts-outside"):return false
	player.pos=Case.at_ring(10.65);Common.advance(game,int(third.activate)+35);Common.reset_hp(player)
	if not await capture(game,"07-outer-ring-warning"):return false
	if not Common.walk(game,1,Case.at_ring(8.2),int(fourth.activate)-100):return false
	if not await capture(game,"07b-crossed-from-outer-bed"):return false
	Common.advance(game,int(fourth.activate)+35)
	if Common.hp(player)!=100:return false
	if not Common.walk(game,1,Case.at_ring(4.0),int(fourth.activate)+1400):return false
	if not Common.strike(game,1,-1) or not await capture(game,"08-melee-recovery"):return false
	Common.reset_hp(player);player.pos=Vector3(0,0,-4.0)
	if not Case.lock_phase(game,"bloom_cones",Rules.OPENING):return false
	var lane:Dictionary=Case.lanes(game)[0]
	player.pos=Case.midpoint(lane)+Vector3.RIGHT*.45
	for i in 7:
		Common.advance(game,int(lane.launch)+roundi(float(Rules.LANE_WINDUP_MS)*(i+1)/8.0))
		if not await capture(game,"cone-%02d"%i,3):return false
	Common.advance(game,int(lane.activate)+35)
	if not await capture(game,"09-meeting-impact"):return false
	Common.reset_hp(player);player.pos=Case.at_ring(4.0)
	if not Common.hit_to(game,1,floori(float(game.encounter_health())*.64)) or not Case.lock_phase(game,"bloom_cones",Rules.MIDDLE):return false
	var pair:=Case.lanes(game)
	player.pos=Case.midpoint(pair[0]);Common.reset_hp(player);Common.advance(game,int(pair[0].launch)+220)
	if not await capture(game,"10-two-opposite-cones"):return false
	var safe:=Fight.safe_from(game,player.pos,pair,Rules.LANE_WINDUP_MS-220)
	if not safe.is_finite() or not Common.walk(game,1,safe,int(pair[0].activate)-60):return false
	if not await capture(game,"10b-lateral-escape"):return false
	Common.advance(game,int(pair[0].activate)+40)
	if Common.hp(player)!=100:return false
	if not Common.walk(game,1,safe.normalized()*4.0,Clock.now()+900) or not Common.strike(game,1,-1):return false
	if not await capture(game,"10c-return-to-melee"):return false
	if not Case.lock_phase(game,"bloom_cones",Rules.MIDDLE):return false
	pair=Case.lanes(game)
	var slot:int=pair[0].source_commitment.slot
	if not Case.cut(game,1,slot) or not await capture(game,"11-cut-guardian-opens-lane"):return false
	var regrow:int=game.encounter.scout(slot).bloom_guardian.regrow_at
	player.pos=Rules.anchor(slot).move_toward(Vector3.ZERO,2.8);advance_alive(game,regrow-950)
	if not await capture(game,"12-bud-regrowing"):return false
	advance_alive(game,regrow+32)
	if not await capture(game,"13-guardian-restored"):return false
	Common.reset_hp(player);player.pos=Case.at_ring(4.0)
	if not Case.lock_phase(game,"bloom_cones",Rules.MIDDLE):return false
	if not Case.cut(game,1,0) or not Case.cut(game,1,2):return false
	player.pos=Rules.anchor(2).move_toward(Vector3.ZERO,2.5);Common.reset_hp(player)
	if not Common.hit_to(game,1,floori(float(game.encounter_health())*.29)) or not Case.lock_phase(game,"bloom_restore",Rules.MIDDLE):return false
	var plan:Dictionary=game.tactics.memory.phase_plan
	Common.advance(game,int(plan.began)+1300)
	if not await capture(game,"14-final-network-pulse"):return false
	Common.advance(game,int(game.tactics.strike_at)-80)
	if not await capture(game,"15-common-bud-opening"):return false
	Common.advance(game,game.tactics.strike_at)
	if not await capture(game,"16-enhanced-guardian-return"):return false
	Common.reset_hp(player);player.pos=Case.at_ring(2.8)
	if not Case.lock_phase(game,"bloom_cones",Rules.FINAL):return false
	var trio:=Case.lanes(game);var extended:Dictionary=trio.filter(func(l):return l.enhancement=="extended")[0];var echo:Dictionary=Case.lanes(game,true)[0]
	Common.advance(game,int(extended.launch)+850)
	if not await capture(game,"17-final-three-lanes"):return false
	player.pos=Case.midpoint(extended)+Vector3(extended.shape.to).normalized().cross(Vector3.UP)*1.78
	Common.advance(game,int(extended.activate)-100)
	if not await capture(game,"18-extended-inward-front"):return false
	Common.advance(game,int(extended.activate)+40)
	if not await capture(game,"19-extended-contact"):return false
	player.pos=Case.midpoint(echo);Common.reset_hp(player);Common.advance(game,int(echo.launch)+400)
	if not await capture(game,"20-delayed-repeat-tell"):return false
	Common.advance(game,int(echo.activate)+45)
	if not await capture(game,"21-repeat-contact"):return false
	Common.advance(game,int(echo.until)+35);Common.reset_hp(player);player.pos=Case.at_ring(4.0)
	if not Common.hit_to(game,1,6) or not Common.strike(game,1,-1) or not game.encounter.cleared():return false
	if not await capture(game,"22-confirmed-boss-defeat"):return false
	return true
