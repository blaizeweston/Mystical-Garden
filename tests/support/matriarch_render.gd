extends SceneTree
## Actual ordinary title/gate and normal gameplay camera; controlled phase
## setup, active contact and route frames. No preview-only scene.
const Case=preload("res://tests/support/matriarch_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://matriarch_moves.gd")
const Fight=preload("res://matriarch_fight.gd")
const Hazards=preload("res://matriarch_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var output:String
func _initialize()->void:call_deferred("run")
func run()->void:
	output=OS.get_environment("MYSTICAL_MATRIARCH_CAPTURE_ROOT")
	var disposable:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(disposable) or not DirAccess.dir_exists_absolute(output) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh isolated normal render storage and actual graphics required");quit(1);return
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed() != OK:
		printerr("FAIL: could not configure the disposable capture window");quit(1);return
	root.size=Vector2i(1100,720)
	var title:Node=load("res://main_menu.tscn").instantiate();title.storage.root_path="user://saves";title.settings_path="user://settings.cfg";title.import_legacy=false;title.restore_last_selection=false
	root.add_child(title);current_scene=title
	title.new_button.pressed.emit();title.creator.name_field.text="Nursery Camera Fixture";title.creator.confirmed.emit()
	if current_scene==title:title.new_button.pressed.emit()
	var game:Node=current_scene
	if game==title or not game.persistence_session.can_simulate() or game.is_practice_world():printerr("FAIL: ordinary title entry");quit(1);return
	game.app_settings.values.garden_cinematics=false
	var actor:Dictionary=game.players[1];actor.pos=Vector3(0,0,1.5);game.act(1,false)
	var growth=preload("res://garden_growth_service.gd");var pending:Array=growth.projection(game,1).get("pending",[])
	if not game.heart_awakened() or pending.is_empty() or not growth.acknowledge(game,1,str(pending[0].sequence)):printerr("FAIL: normal Heart");quit(1);return
	actor.pos=game.Stage.HEART;game.handle_loadout_action(1,actor,"learn_0_64");actor.pos=game.stage.gate_position();game.expedition_transitions.enter(1)
	if not game.participation.contains(1):printerr("FAIL: ordinary gate");quit(1);return
	game.set_process(false);game.set_physics_process(false);Clock.begin_stepped(Clock.now())
	var ok:=Case.start(game) and await exercise(game)
	Clock.end_stepped();game.expedition_transitions.abandon(1);game.return_to_main_menu()
	for i in 8:await process_frame
	if ok:print("PASS: ordinary Matriarch rendered at actual gameplay camera")
	else:printerr("FAIL: nursery render sequence incomplete")
	quit(0 if ok else 1)
func capture(game:Node,name:String,frames:=7)->bool:
	for _i in frames:
		game._process(.05);await process_frame;await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_png(output.path_join(name+".png"))!=OK:return false
	print("CAPTURE ",name," at ",Clock.now());return true
func exercise(game:Node)->bool:
	var actor:Dictionary=game.players[1]
	actor.pos=game.battlefield.entry
	if not await capture(game,"00-real-nursery-entry",12):return false
	var approach:=Vector3(0,0,-10.65)
	if not Common.walk(game,1,approach,Clock.now()+1700) or not await capture(game,"00b-nursery-approach-before-cast",12):return false
	actor.pos=game.tactics.position+Vector3(0,0,-7.4)
	for index in 5:
		Common.advance(game,Clock.now()+250)
		if not await capture(game,"pursuit-%02d"%index,4):return false
	actor.pos=Common.at_range(game,game.tactics.position,3.8)
	if not Case.lock(game,"matriarch_rake",Rules.OPENING):return false
	var rake:=Case.entry(game,Hazards.RAKE)
	Common.advance(game,int(rake.launch)+700)
	if not await capture(game,"01-rake-anticipation"):return false
	actor.pos=Case.contact_at(rake)
	Common.advance(game,int(rake.activate)+35)
	if not await capture(game,"02-rake-contact"):return false
	actor.pos=Common.at_range(game,game.tactics.position,3.0);Common.reset_hp(actor)
	if not Common.strike(game,1,-1) or not await capture(game,"03-melee-recovery"):return false
	Case.recover(game);actor.pos=Rules.rib_center(0)
	if not Case.request_cast(game,"matriarch_ribs",1):return false
	var rib:=Case.entry(game,Hazards.RIB);var slot:int=rib.slot
	if slot!=0:return false
	actor.pos=approach
	Common.advance(game,int(rib.launch)+560)
	if not await capture(game,"04a-same-approach-warning"):return false
	actor.pos=Rules.rib_center(slot)
	Common.advance(game,int(rib.launch)+600)
	if not await capture(game,"04-rib-strip-warning"):return false
	for index in 4:
		Common.advance(game,int(rib.launch)+1050+index*240)
		if not await capture(game,"ribs-rising-%02d"%index,4):return false
	Common.advance(game,int(rib.activate)+25)
	if not await capture(game,"05-closed-ribs"):return false
	Common.reset_hp(actor)
	actor.pos=approach
	if not await capture(game,"05b-same-approach-raised"):return false
	var normal:=Rules.transverse(slot);var center:=Rules.rib_center(slot)
	if not Case.cross_rows(game,rib) or not await capture(game,"06-live-gap-walk"):return false
	var end_route:=center+Rules.longitudinal(slot)*5.0
	actor.pos=end_route-normal*2.65
	if not Common.walk(game,1,end_route+normal*2.65,int(rib.activate)+4400) or not (game.battlefield.matriarch_mask&(1<<slot)) or not await capture(game,"06b-walk-around-live-row-end"):return false
	Case.recover(game)
	# Actual stride through one live physical row.
	var row:Vector3=game.Battlefield.world(Rules.bases(slot,rib.pattern)[0].get_center())
	game.tactics.position=row-normal*1.15
	actor.pos=row+normal*6.8
	for index in 4:
		Common.advance(game,Clock.now()+400)
		if not await capture(game,"stride-%02d"%index,5):return false
	# The earlier pursuit and stride shots can already fill the solo
	# brood allowance. Film the hatch with its normal limit on a fresh floor.
	if not Case.start(game):return false
	actor.pos=Vector3.ZERO;Common.reset_hp(actor)
	if not Case.request_cast(game,"matriarch_hatch",1):return false
	var site:Dictionary=game.tactics.memory.phase_plan.hatches[0]
	actor.pos=site.point.move_toward(Vector3.ZERO,3.0)
	Common.advance(game,game.tactics.strike_at-650)
	if not await capture(game,"07-brood-rising"):return false
	Common.advance(game,game.tactics.strike_at+80)
	if not await capture(game,"08-hatched-saplings"):return false
	for brood_slot in game.encounter.scout_count():
		if game.encounter.alive(brood_slot):
			Outgoing.hit_world(game,1,brood_slot,game.encounter.position(brood_slot),{"affinity_hp":game.encounter.hp(brood_slot),"damage":0.0,"knockback":0.0},Clock.now())
	actor.pos=Common.at_range(game,game.tactics.position,3.5);Common.reset_hp(actor)
	if not Common.hit_to(game,1,floori(float(game.encounter_health())*.64)) or not Case.lock(game,"matriarch_rake",Rules.MIDDLE):return false
	Common.advance(game,game.tactics.strike_at+100);Common.reset_hp(actor)
	if not Common.hit_to(game,1,floori(float(game.encounter_health())*.29)) or not Case.lock(game,"matriarch_scream",Rules.MIDDLE):return false
	actor.pos=Common.at_range(game,game.tactics.position,3.7);Common.reset_hp(actor)
	for index in 5:
		Common.advance(game,int(game.tactics.memory.phase_plan.began)+400+index*450)
		if not await capture(game,"scream-%02d"%index,5):return false
	Common.advance(game,game.tactics.strike_at+50)
	if not await capture(game,"09-final-cracks-and-tendrils"):return false
	actor.pos=approach
	if not await capture(game,"09b-same-approach-after-awakening",12):return false
	Case.recover(game);actor.pos=Rules.rib_center(0);Common.reset_hp(actor)
	if not Case.request_cast(game,"matriarch_ribs",1):return false
	rib=Case.entry(game,Hazards.RIB);Common.advance(game,rib.activate)
	Case.recover(game);actor.pos=Rules.rib_center((int(rib.slot)+1)%Rules.RIB_COUNT)
	if not Case.request_cast(game,"matriarch_ribs",1):return false
	var second:=Case.entry(game,Hazards.RIB);Common.advance(game,second.activate)
	actor.pos=Vector3(2.5,0,2.5);Common.reset_hp(actor)
	if not await capture(game,"10-two-raised-strips"):return false
	actor.pos=Common.at_range(game,game.tactics.position,2.9);Common.reset_hp(actor)
	if not Common.hit_to(game,1,4) or not Common.strike(game,1,-1):return false
	return await capture(game,"11-confirmed-victory")
