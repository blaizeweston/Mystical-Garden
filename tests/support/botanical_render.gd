extends SceneTree
## Manual visual evidence: real generated Wilds, actual host script, normal
## Stage and camera. Run outside headless mode with a dedicated capture root
## and APPDATA under the worktree's .godot/vd directory.
const Clock=preload("res://combat_clock.gd")
const Case=preload("res://tests/support/expedition_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Escape=preload("res://thief_escape.gd")
const Cutoff=preload("res://tests/support/hookthief_cutoff_case.gd")
const Vitals=preload("res://player_vitals.gd")
var output := ""
var failed := false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	output=OS.get_environment("MYSTICAL_BOTANICAL_CAPTURE_ROOT")
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/") or not DirAccess.dir_exists_absolute(output):
		printerr("FAIL: explicit disposable render storage required")
		quit(1)
		return
	if DisplayServer.get_name()=="headless" or not Framework.available():
		printerr("FAIL: actual renderer and native framework required")
		quit(1)
		return
	root.size=Vector2i(1100,720)
	if OS.get_environment("MYSTICAL_BOTANICAL_PRACTICE_PREVIEWS")=="1":
		var ok:=await render_practice_previews()
		Clock.end_stepped()
		if ok:print("PASS: rendered selected authorized partial practice attacks")
		quit(0 if ok else 1)
		return
	if OS.get_environment("MYSTICAL_BOTANICAL_HOOKTHIEF")=="1":
		var ok:=await render_hookthief_ordinary()
		Clock.end_stepped()
		if ok:print("PASS: rendered authorized ordinary carrying Hookthief combat")
		quit(0 if ok else 1)
		return
	if OS.get_environment("MYSTICAL_BOTANICAL_WICKERTHORN")=="1":
		var ok:=await render_hookthief_ordinary(4)
		Clock.end_stepped()
		if ok:print("PASS: actual ordinary Wickerthorn on generated terrain, source-matched bark, opening and stab")
		quit(0 if ok else 1)
		return
	if OS.get_environment("MYSTICAL_BOTANICAL_HUSKWHORL")=="1":
		var ok:=await render_hookthief_ordinary(8)
		Clock.end_stepped()
		if ok:print("PASS: ordinary generated Huskwhorl, marked landing and safe ring")
		quit(0 if ok else 1)
		return
	if OS.get_environment("MYSTICAL_BOTANICAL_CINDERBOLE")=="1":
		var ok:=await render_hookthief_ordinary(17)
		Clock.end_stepped()
		if ok:print("PASS: ordinary generated Cinderbole movement deposits, bough and both ruptures")
		quit(0 if ok else 1)
		return
	if OS.get_environment("MYSTICAL_BOTANICAL_THORNWEFT")=="1":
		var ok:=await render_hookthief_ordinary(14)
		Clock.end_stepped()
		if ok:print("PASS: rendered actual ordinary Thornweft on generated Wilds terrain")
		quit(0 if ok else 1)
		return
	var directory_error := DirAccess.make_dir_recursive_absolute("user://release-fixtures")
	if directory_error != OK:
		printerr("FAIL: could not initialize the disposable capture profile");quit(1);return
	for kind in [6,16]:
		var game:Node=load("res://world.tscn").instantiate()
		var prefix:="user://release-fixtures/botanical-render-%d"%kind
		game.progress.path=prefix+".garden"
		game.local_character.path=prefix+".character"
		game.guest_character.path=prefix+".guest"
		game.settings_path=prefix+".settings"
		if preload("res://tests/support/gameplay_ui_case.gd").set_windowed(game.settings_path) != OK:
			game.free()
			printerr("FAIL: could not configure the disposable capture window");quit(1);return
		root.add_child(game)
		game.set_process(false)
		game.set_physics_process(false)
		var player:Dictionary=game.players[1]
		Case.set_membership(game,player,true)
		var ok:=await render_kit(game,player,kind)
		game.free()
		await process_frame
		if not ok:
			failed=true
			break
	Clock.end_stepped()
	if not failed: print("PASS: rendered selected actual host combat phases")
	quit(1 if failed else 0)

## A real rendered legacy damage transaction cannot use the headless-only
## release-fixtures layout. Open an ordinary title Garden under a completely
## fresh, verified disposable OS data root; never bypass save authorization.
func render_hookthief_ordinary(kind:=16) -> bool:
	var fixture_root:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(fixture_root) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh disposable ordinary render root required")
		return false
	var title:Node=load("res://main_menu.tscn").instantiate()
	title.storage.root_path="user://saves"
	title.settings_path="user://settings.cfg"
	title.import_legacy=false;title.restore_last_selection=false
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed(title.settings_path) != OK:
		title.free()
		printerr("FAIL: could not configure the disposable capture window")
		return false
	root.add_child(title);current_scene=title
	title.new_button.pressed.emit()
	title.creator.name_field.text="Botanical Visual Fixture"
	title.creator.confirmed.emit()
	if current_scene==title:title.new_button.pressed.emit()
	var game:Node=current_scene
	if game==title or not game.persistence_session.can_simulate() or game.is_practice_world():
		printerr("FAIL: ordinary title launch ",title.notice.text)
		return false
	var player:Dictionary=game.players[1]
	game.app_settings.values.garden_cinematics=false
	player.pos=Vector3(0,0,1.5)
	game.act(1,false)
	var growth=preload("res://garden_growth_service.gd")
	var pending:Array=growth.projection(game,1).get("pending",[])
	if not game.heart_awakened() or pending.is_empty() or not growth.acknowledge(game,1,str(pending[0].sequence)):return false
	player.pos=game.Stage.HEART
	game.handle_loadout_action(1,player,"learn_0_64")
	player.pos=game.stage.gate_position()
	game.expedition_transitions.enter(1)
	if not game.participation.contains(1):return false
	game.set_process(false);game.set_physics_process(false)
	var ok:=false
	if kind==8:
		Clock.begin_stepped(180000)
		var site:=clampi(int(OS.get_environment("MYSTICAL_HUSK_SURFACE_SITE")),0,2)
		var slot:int=preload("res://tests/support/huskwhorl_world_case.gd").generate(game,player,site)
		if slot>=0:ok=await render_huskwhorl(game,game.encounter.scout(slot),player,slot)
	elif kind==17:
		Clock.begin_stepped(36000)
		var slot:int=preload("res://tests/support/cinderbole_world_case.gd").generate(game,player,true,OS.get_environment("MYSTICAL_CINDER_CLEARING") == "1")
		if slot>=0:ok=await render_cinderbole(game,game.encounter.scout(slot),player,slot)
	elif kind==14:ok=await render_thornweft_ordinary(game,player)
	elif kind==4:ok=await render_wickerthorn(game,player)
	else:ok=await render_kit(game,player,16)
	Clock.end_stepped()
	game.expedition_transitions.abandon(1)
	game.return_to_main_menu()
	for _i in 8:await process_frame
	return ok and not is_instance_valid(game)

## Use the real isolated Developer Garden / arena lifecycle. This is a visual
## inspection of supported submoves, not ordinary-world base-kit admission.
func render_practice_previews() -> bool:
	var developer=preload("res://developer_mode.gd")
	# Real rendered sessions require the normal authorized storage layout,
	# rather than the headless-only release-fixtures policy. The OS user root
	# itself must be a fresh validation directory inside this worktree.
	var fixture_root:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(fixture_root) or DirAccess.dir_exists_absolute("user://saves") or FileAccess.file_exists("user://garden.cfg"):
		printerr("FAIL: fresh self-verifying disposable render profile required")
		return false
	var menu:Node=load("res://main_menu.tscn").instantiate()
	menu.storage.root_path="user://saves"
	menu.settings_path="user://settings.cfg"
	menu.import_legacy=false;menu.restore_last_selection=false
	if preload("res://tests/support/gameplay_ui_case.gd").set_windowed(menu.settings_path) != OK:
		menu.free()
		printerr("FAIL: could not configure the disposable capture window")
		return false
	root.add_child(menu);current_scene=menu
	menu.app_settings.values.developer_mode=true
	var settings_result:Error=menu.app_settings.save_settings(menu.app_settings.values)
	var open_result:Error=developer.open_garden(menu,false) if settings_result==OK else ERR_CANT_OPEN
	if settings_result!=OK or open_result!=OK:
		printerr("FAIL: isolated Developer Garden settings=",error_string(settings_result)," launch=",error_string(open_result))
		return false
	var garden:Node=current_scene
	if not garden.progress.heart.awakened:
		garden.app_settings.values.garden_cinematics=false
		garden.players[1].pos=Vector3(0,0,1.5)
		garden.act(1,false)
		var growth=preload("res://garden_growth_service.gd")
		var pending:Array=growth.projection(garden,1).get("pending",[])
		if pending.is_empty() or pending[0].kind!="awakening":return false
		garden.garden_action(1,"growth_ack:"+str(pending[0].sequence))
		garden.stage.experimental_garden.sync_inventory()
		garden.stage.update_heart_progress(garden.heart_state())
		garden.stage.update_plots(garden.progress.plots)
	if not developer.enter_arena(garden):return false
	var session:Node=garden.get_node("TestingArena")
	var arena:Node=session.combat
	if not arena.is_practice_world() or arena.persistence_session.can_write():return false
	arena.set_process(false);arena.set_physics_process(false)
	if arena.workbench.opened:arena.workbench.toggle()
	var ok:=true
	var kits: Array=[1,4,7,8,9,11,12,13,14,15,17,18,19]
	if OS.get_environment("MYSTICAL_BOTANICAL_BRAMBLEKNOT")=="1":kits=[0]
	elif OS.get_environment("MYSTICAL_BOTANICAL_MOULDMASS")=="1":kits=[2]
	elif OS.get_environment("MYSTICAL_BOTANICAL_POLLENVEIL")=="1":kits=[3]
	elif OS.get_environment("MYSTICAL_BOTANICAL_MANTLEFERN")=="1":kits=[5]
	elif OS.get_environment("MYSTICAL_BOTANICAL_NIGHTBLOOM")=="1":kits=[1]
	elif OS.get_environment("MYSTICAL_BOTANICAL_CHANNEL")=="1":kits=[1]
	elif OS.get_environment("MYSTICAL_BOTANICAL_ROOTWROUGHT")=="1":kits=[7]
	elif OS.get_environment("MYSTICAL_BOTANICAL_CINDER_WILT")=="1":kits=[17,18]
	elif OS.get_environment("MYSTICAL_BOTANICAL_CINDERBOLE")=="1":kits=[17]
	elif OS.get_environment("MYSTICAL_BOTANICAL_WILTSHADE")=="1":kits=[18]
	elif OS.get_environment("MYSTICAL_BOTANICAL_SPOREMIDDEN")=="1":kits=[9]
	elif OS.get_environment("MYSTICAL_BOTANICAL_GRAVEGRAFT")=="1":kits=[15]
	elif OS.get_environment("MYSTICAL_BOTANICAL_LANTERN")=="1":kits=[12]
	elif OS.get_environment("MYSTICAL_BOTANICAL_SEAMROOT")=="1":kits=[13]
	elif OS.get_environment("MYSTICAL_BOTANICAL_COILPOD")=="1":kits=[11]
	elif OS.get_environment("MYSTICAL_BOTANICAL_THORNWEFT")=="1":kits=[14]
	elif OS.get_environment("MYSTICAL_BOTANICAL_CHORUSREED")=="1":kits=[19]
	elif OS.get_environment("MYSTICAL_BOTANICAL_HUSKWHORL")=="1":kits=[8]
	elif OS.get_environment("MYSTICAL_BOTANICAL_WICKERTHORN")=="1":kits=[4]
	for kind in kits:
		if kind!=kits[0]:
			var old:Node=arena
			session.rebuild()
			for _i in 4:await process_frame
			arena=session.combat
			if is_instance_valid(old) or not arena.is_practice_world():return false
			arena.set_process(false);arena.set_physics_process(false)
			if arena.workbench.opened:arena.workbench.toggle()
		if not await render_practice_kit(arena,int(kind)):
			ok=false
			break
	if ok and OS.get_environment("MYSTICAL_BOTANICAL_ENEMY_LAB")=="1":
		ok=await render_enemy_lab(arena)
	if ok and OS.get_environment("MYSTICAL_BOTANICAL_WICKERTHORN")=="1":
		Clock.end_stepped()
		ok=await render_wickerthorn_practice_tree(session)
		arena=session.combat
	Clock.end_stepped()
	session.close()
	for _i in 8:await process_frame
	if is_instance_valid(session) or is_instance_valid(arena):ok=false
	garden.return_to_main_menu()
	for _i in 8:await process_frame
	return ok and not is_instance_valid(garden)

func render_wickerthorn_practice_tree(session:Node)->bool:
	const Perches=preload("res://enemy_perches.gd")
	const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	for seed in range(1,5):
		session.terrain_seed=seed
		session.rebuild()
		for _i in 4:await process_frame
		var arena:Node=session.combat
		arena.set_process(false);arena.set_physics_process(false)
		if arena.workbench.opened:arena.workbench.toggle()
		arena.set_control("movement",true);arena.set_control("attacks",true)
		var player:Dictionary=arena.players[1]
		var trees:Array=arena.battlefield.ground.layout.get("plants",[]).duplicate()
		for prop:Dictionary in trees:
			if prop.get("kind","")!="tree" or prop.has("on_mass"):continue
			for i in 8:
				var direction:=Vector2.from_angle(i*TAU/8.)
				var point:=Perches.v3(Vector2(prop.center)+direction*(Perches.face_radius(prop)+.8))
				if not Perches.valid_anchor(arena.battlefield,prop,point):continue
				var origin:=point+Perches.v3(direction)*3.
				if not arena.battlefield.can_spawn(origin):continue
				player.pos=origin;player.facing=-Perches.v3(direction)
				if not arena.spawn_selection("Enemy",4,1,"Single",false).is_empty():continue
				var scout:Dictionary=arena.encounter.scout(0)
				if not scout.get("framework_perched",false):continue
				var at:=Wicker.approach(arena,scout)
				if not at.is_finite() or arena.battlefield.occupied(at,.34):continue
				player.pos=at
				Clock.begin_stepped(25000)
				arena.status="Wickerthorn · real seeded Developer Arena, ordinary perch admission."
				if not await capture(arena,"wickerthorn-practice-tree-wrapped",5):return false
				if not Wicker.lock(arena,0,Wicker.OPENING):return false
				var mark:Vector3=scout.attack.to
				var due:int=scout.windup
				Roll.advance(arena,Clock.now()+roundi((due-Clock.now())*.65))
				if not await capture(arena,"wickerthorn-practice-tree-peel",4):return false
				player.pos=Wicker.evade(arena,scout.pos,mark)
				if not Vector3(player.pos).is_finite():return false
				player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
				var hp:=Vitals.current_hp(player)
				Roll.advance(arena,due)
				return not scout.framework_perched and scout.pos.distance_to(mark)<.01 and Vitals.current_hp(player)==hp and await capture(arena,"wickerthorn-practice-tree-land",4)
	return false

func render_enemy_lab(arena:Node)->bool:
	var wb:Control=arena.workbench
	if not wb.opened:wb.toggle()
	wb.tabs.current_tab=wb.tabs.get_tab_idx_from_control(wb.pages["Enemy Presentation"].get_parent())
	var lab:Control=wb.enemy_presentation
	for _i in 4:await process_frame
	if not lab.loaded:return false
	var helper=preload("res://tests/support/enemy_presentation_case.gd")
	if OS.get_environment("MYSTICAL_BOTANICAL_MOULDMASS")=="1":
		if not helper.select(lab.enemy,"mouldmass") or not helper.select(lab.shader_choice,"off"):return false
		lab.camera_choice.select(2);lab.camera_choice.item_selected.emit(2)
		lab.seek(.52)
		if not await capture(arena,"mouldmass-lab-surface",4):return false
		lab.camera_choice.select(1);lab.camera_choice.item_selected.emit(1)
		if not helper.select(lab.action,"rush"):return false
		lab.seek(1.95)
		if not await capture(arena,"mouldmass-lab-rush",4):return false
		wb.toggle();return true
	if OS.get_environment("MYSTICAL_BOTANICAL_CINDERBOLE")=="1":
		if not helper.select(lab.enemy,"cinderbole") or not helper.select(lab.shader_choice,"owner:cinder_warm_coals") or not helper.select(lab.particle_choice,"owner:cinder_sparse_embers"):return false
		lab.camera_choice.select(1);lab.camera_choice.item_selected.emit(1)
		for action in ["idle","crack1","crack2","sweep","rupture2"]:
			if not helper.select(lab.action,action):return false
			lab.seek(1.18 if action=="sweep" else .85)
			if not await capture(arena,"cinderbole-lab-"+action,4):return false
		lab.seek(1.30)
		if not await capture(arena,"cinderbole-lab-rupture-burst",4):return false
		wb.toggle();return true
	if not helper.select(lab.action,"pair") or not helper.select(lab.shader_choice,"owner:lilac_charge") or not helper.select(lab.particle_choice,"collaborator:sparse_spores"):return false
	lab.seek(.9)
	if not await capture(arena,"nightbloom-lab-normal-camera",4):return false
	lab.camera_choice.select(1);lab.camera_choice.item_selected.emit(1);lab.seek(.9)
	if not await capture(arena,"nightbloom-lab-close-comparison",4):return false
	lab.camera_choice.select(2);lab.camera_choice.item_selected.emit(2);lab.seek(.9)
	if not await capture(arena,"nightbloom-lab-body-detail",4):return false
	lab.camera_choice.select(1);lab.camera_choice.item_selected.emit(1)
	lab.seek(lab.panels[0].fixture.SECOND+.91)
	if not await capture(arena,"nightbloom-lab-right-vine",4):return false
	if not helper.select(lab.action,"right"):return false
	lab.seek(.72)
	if not await capture(arena,"nightbloom-lab-strafe",4):return false
	if not helper.select(lab.action,"retreat"):return false
	lab.seek(.72)
	return await capture(arena,"nightbloom-lab-retreat",4)

func render_practice_kit(arena:Node,kind:int) -> bool:
	arena.restore_health()
	var player:Dictionary=arena.players[1]
	player.pos=Vector3.ZERO;player.facing=Vector3.BACK
	if not arena.spawn_selection("Enemy",kind,3 if kind==3 else 1,"Line" if kind==3 else "Single",false).is_empty():return false
	arena.set_control("movement",false)
	arena.set_control("attacks",true)
	arena.set_control("invincible",false)
	var scout:Dictionary=arena.encounter.scout(0)
	if scout.get(Framework.MARKER,"")!=(Framework.KIT if kind in [0,1,2,3,4,5,7,8,9,11,12,13,14,15,17,18,19] else Framework.PREVIEW_KIT):return false
	if kind==0:return await render_brambleknot(arena,scout,player)
	if kind==2:return await render_mouldmass(arena,scout,player)
	if kind==3:return await render_pollenveil(arena,player)
	if kind==5:return await render_mantlefern(arena,scout,player)
	if kind==1:
		if OS.get_environment("MYSTICAL_BOTANICAL_CHANNEL")=="1":return await render_nightbloom_channel(arena,scout,player)
		return await render_nightbloom(arena,scout,player)
	if kind==8:return await render_huskwhorl(arena,scout,player)
	if kind==9:return await render_sporemidden(arena,scout,player)
	if kind==11:return await render_coilpod(arena,scout,player)
	if kind==12:return await render_lanternmaw(arena,scout,player)
	if kind==13:return await render_seamroot(arena,scout,player)
	if kind==14:return await render_thornweft(arena,scout,player)
	if kind==15:return await render_gravegraft(arena)
	if kind==17:return await render_cinderbole(arena,scout,player)
	if kind==18:return await render_wiltshade(arena,scout,player)
	if kind==19:return await render_chorusreed(arena,scout,player)
	player.pos=near(arena,scout.pos,1.3)
	if not player.pos.is_finite():return false
	player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
	scout.engaged=true
	Clock.begin_stepped(20000)
	var name:="wickerthorn" if kind==4 else "rootwrought"
	arena.status="Actual detached Wickerthorn needle stab on flat practice ground." if kind==4 else "Rootwrought · heavy grounded log sweep and boulder slam."
	if not await capture(arena,name+"-rest"):return false
	for _i in 240:
		step(arena)
		if int(scout.windup)>0:break
	var sector:Dictionary=scout.get("attack",{}).get("framework_release",{}).get("sector",{})
	if sector.is_empty():return false
	var due:int=scout.windup
	advance_to(arena,Clock.now()+int((due-Clock.now())*.55))
	if not await capture(arena,name+"-warning"):return false
	player.pos=Vector3(sector.from.x,0,sector.from.y)+Vector3(sector.facing.x,0,sector.facing.y)
	var before:float=Vitals.current_hp(player)
	advance_to(arena,due)
	advance_to(arena,due+100)
	if Vitals.current_hp(player)>=before or not await capture(arena,name+"-recovery"):return false
	if kind==7:
		const Sweep=preload("res://tests/support/rootwrought_sweep_case.gd")
		arena.status="Rootwrought · heavy center slam and weaker expanding outer wave."
		advance_to(arena,int(scout.ready)-20)
		if not Sweep.lock_slam(arena,scout,player):return false
		due=int(scout.windup)
		var mark:Vector3=scout.attack.to
		advance_to(arena,Clock.now()+int((due-Clock.now())*.64))
		if not await capture(arena,"rootwrought-slam-warning"):return false
		player.pos=mark
		player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
		before=Vitals.current_hp(player)
		var since:int=arena.combat_event_serial
		advance_to(arena,due)
		if Vitals.current_hp(player)>=before or Sweep.center_receipts(arena,since,mark).size()!=1 or not await capture(arena,"rootwrought-slam-impact",3):return false
		advance_to(arena,due+350)
		if arena.enemy_hazards.size()!=1 or float(arena.enemy_hazards[0].wave.front)<=1.65 or float(arena.enemy_hazards[0].wave.front)>=4.10 or not await capture(arena,"rootwrought-wave-expanding"):return false
		advance_to(arena,due+650)
		if not await capture(arena,"rootwrought-slam-pry"):return false
	Clock.end_stepped()
	return true

func render_mantlefern(arena:Node,scout:Dictionary,player:Dictionary)->bool:
	const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	Clock.begin_stepped(25000)
	player.pos=scout.pos+Vector3(0,0,-3.0);scout.engaged=true
	arena.status="Mantlefern · folds in and plants a directional fern curtain."
	if not await capture(arena,"mantlefern-folded") or not Wicker.lock(arena,0,"willow_snare"):return false
	var due:int=scout.windup
	Roll.advance(arena,Clock.now()+int((due-Clock.now())*.5))
	if not await capture(arena,"mantlefern-plant-warning"):return false
	Roll.advance(arena,due)
	if scout.get("framework_screen",{}).is_empty() or not await capture(arena,"mantlefern-screen"):return false
	var direction:Vector2=scout.framework_screen.direction
	player.pos=scout.pos+Vector3(direction.x,0,direction.y)*1.05
	if not Wicker.lock(arena,0,"mantlefern_grasp"):return false
	due=int(scout.windup);Roll.advance(arena,Clock.now()+int((due-Clock.now())*.48))
	if not await capture(arena,"mantlefern-grasp-warning"):return false
	var hp:=Vitals.current_hp(player)
	Roll.advance(arena,due)
	if not player[Conditions.STATE].root_active(Clock.now()) or Vitals.current_hp(player)!=hp or not await capture(arena,"mantlefern-grasp-release"):return false
	player.pos=scout.pos+Vector3(direction.x,0,direction.y)*2.8
	preload("res://outgoing_hits.gd").hit_world(arena,1,0,player.pos,{"damage":float(scout.framework_screen.remaining)/10.0+1.0,"knockback":-.35},Clock.now())
	arena.status="Mantlefern · actual damage breaks cover, recoil before replanting."
	return scout.get("framework_screen",{}).is_empty() and await capture(arena,"mantlefern-broken")


func render_wickerthorn(game:Node,player:Dictionary)->bool:
	const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	const Perches=preload("res://enemy_perches.gd")
	const Scenery=preload("res://assets/terrain_m02/revised/scenery_art.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	Clock.begin_stepped(25000)
	var slot:=Wicker.generate(game,player,2)
	if slot<0:return false
	var scout:Dictionary=game.encounter.scout(slot)
	game.status="Wickerthorn · actual generated host tree, spring and narrow ground stab."
	if not await capture(game,"wickerthorn-perched"):return false
	var visual:Dictionary=game.stage.scout_models[slot]
	var trunk:=Perches.tree(game.battlefield,scout.framework_perch.tree)
	var scenery:=Scenery.new();scenery.env_key="wilds"
	var art:Node3D=visual.model.get_node("WickerthornPresentation")
	var first_asset:String=scenery.choose(trunk,"tree")
	if not scout.framework_perched or art.presentation_mode!="wrapped" or art.reveal!=0. or visual.model.get_meta("wicker_bark_asset","")!=first_asset:return false
	if not Wicker.lock(game,slot,Wicker.OPENING):return false
	var due:int=scout.windup
	var mark:Vector3=scout.attack.to
	player.pos=Wicker.evade(game,scout.pos,mark)
	if not Vector3(player.pos).is_finite():return false
	var start:=Clock.now()
	for frame in 12:
		Roll.advance(game,roundi(lerpf(float(start),float(due-18),float(frame)/11.)))
		if not await capture(game,"wickerthorn-peel-%02d"%frame,2):return false
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	var hp:=Vitals.current_hp(player)
	Roll.advance(game,due)
	if scout.framework_perched or scout.pos.distance_to(mark)>.01 or Vitals.current_hp(player)!=hp or not await capture(game,"wickerthorn-landing-00",3):return false
	if art.presentation_mode!="land" or art.reveal!=1.:return false
	for frame in range(1,11):
		Roll.advance(game,due+roundi(frame*1000./12.))
		if not await capture(game,"wickerthorn-landing-%02d"%frame,2):return false
	# Actual ordinary AI travel to a legal farther player, not a moving
	# preview rig. The camera stays on that player through the root gait.
	var far:=Wicker.near(game,scout.pos,4.3)
	if not far.is_finite():return false
	player.pos=far
	Roll.advance(game,int(scout.ready)-20)
	var before_move:Vector3=scout.pos
	for frame in 10:
		Roll.advance(game,Clock.now()+83)
		if not await capture(game,"wickerthorn-dart-%02d"%frame,2):return false
		if int(scout.windup)>0:break
	if scout.pos.distance_to(before_move)<.2:return false
	player.pos=Wicker.near(game,scout.pos,1.05)
	if not Vector3(player.pos).is_finite():return false
	Roll.advance(game,int(scout.ready)-20)
	if not Wicker.lock(game,slot,Wicker.STAB):return false
	var sector:Dictionary=scout.attack.framework_release.sector
	player.pos=Perches.v3(sector.from)+Perches.v3(sector.facing)*.8
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	due=int(scout.windup)
	start=Clock.now()
	for frame in 9:
		Roll.advance(game,roundi(lerpf(float(start),float(due-18),float(frame)/8.)))
		if not await capture(game,"wickerthorn-stab-%02d"%frame,2):return false
	hp=Vitals.current_hp(player)
	Roll.advance(game,due)
	if Vitals.current_hp(player)>=hp or not await capture(game,"wickerthorn-recover-00",3):return false
	for frame in range(1,11):
		Roll.advance(game,due+roundi(frame*1000./12.))
		if not await capture(game,"wickerthorn-recover-%02d"%frame,2):return false
	# A second physical tree/bark choice from another generated biome.
	for route in [0,1]:
		slot=Wicker.generate(game,player,route,first_asset)
		if slot<0:return false
		scout=game.encounter.scout(slot)
		trunk=Perches.tree(game.battlefield,scout.framework_perch.tree)
		var second_asset:String=scenery.choose(trunk,"tree")
		if not await capture(game,"wickerthorn-tree-%d-wrapped"%route,8):return false
		visual=game.stage.scout_models[slot];art=visual.model.get_node("WickerthornPresentation")
		if art.presentation_mode!="wrapped" or art.reveal!=0. or art.bark_asset!=second_asset:return false
		print("WICKER HOST TREE ",route," ",trunk.id," asset=",second_asset," first=",first_asset)
		if not Wicker.lock(game,slot,Wicker.OPENING):return false
		Roll.advance(game,Clock.now()+roundi((int(scout.windup)-Clock.now())*.40))
		if not await capture(game,"wickerthorn-tree-%d-peel"%route,4):return false
		if second_asset!=first_asset:break
	Clock.end_stepped()
	return true


func render_mouldmass(arena:Node,scout:Dictionary,player:Dictionary)->bool:
	const Mould=preload("res://tests/support/mouldmass_world_case.gd")
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	const Motion=preload("res://mob_sim/abilities/committed_motion.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	player.pos=Mould.position_at(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	arena.set_control("movement",true)
	Clock.begin_stepped(20000)
	arena.status="Mouldmass · dormant, waking, front rush, trailing body and regrouping."
	if scout.framework_dormancy!=1 or not await capture(arena,"mouldmass-dormant"):return false
	var visual:Dictionary=arena.stage.scout_models[0]
	if visual.mould_dormancy!=1 or visual.model.get_node("MatBody").visible:return false
	for _i in 120:
		Roll.step(arena)
		if scout.framework_dormancy==2:break
	if scout.framework_dormancy!=2:return false
	Roll.advance(arena,Clock.now()+int((scout.framework_wake_until-Clock.now())*.74))
	if not await capture(arena,"mouldmass-waking"):return false
	if visual.mould_dormancy!=2 or not visual.model.get_node("MatBody").visible or not visual.model.get_node("DormantRock").visible:return false
	if not Mould.lock(arena,0):return false
	var from:Vector3=scout.attack.from
	var to:Vector3=scout.attack.to
	var direction:Vector3=(to-from).normalized()
	var side:=Vector3(-direction.z,0,direction.x)
	var due:int=scout.windup
	Roll.advance(arena,Clock.now()+int((due-Clock.now())*.64))
	if not await capture(arena,"mouldmass-warning"):return false
	player.pos=from+direction*1.35
	var hp:=Vitals.current_hp(player)
	Roll.advance(arena,due)
	for _i in 18:Roll.step(arena)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"mouldmass-leading-contact",3):return false
	player.pos=from+direction*.75
	for _i in 21:Roll.step(arena)
	if Motion.trail_geometry(Roll.motion(scout)).is_empty() or not await capture(arena,"mouldmass-trailing-slow"):return false
	player.pos=to+side*1.8
	if not Roll.brake(arena,scout) or not await capture(arena,"mouldmass-brake"):return false
	for _i in 65:Roll.step(arena)
	if not await capture(arena,"mouldmass-regrouping"):return false
	Clock.end_stepped()
	return true


func render_pollenveil(arena:Node,player:Dictionary)->bool:
	const Fields=preload("res://enemy_support_fields.gd")
	if arena.encounter.scout_count()!=4:return false
	Clock.begin_stepped(20000)
	arena.status="Pollenveil · three sustained strains, one living Brambleknot escort."
	for slot in 3:
		var flower:Dictionary=arena.encounter.scout(slot)
		if Fields.strain(flower)!=slot:return false
		player.pos=flower.pos+Vector3(0,0,-1.6)
		step(arena)
		if not Fields.active_strains(arena).has(slot) or not await capture(arena,"pollenveil-"+str(slot)+"-planted"):return false
	arena.encounter.despawn(3)
	step(arena)
	arena.status="Last escort gone · all fields inactive."
	if not Fields.active_strains(arena).is_empty() or not await capture(arena,"pollenveil-released"):return false
	return true


func render_brambleknot(arena:Node,scout:Dictionary,player:Dictionary)->bool:
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	player.pos=Roll.position_at(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	arena.set_control("movement",true)
	Clock.begin_stepped(20000)
	scout.engaged=true
	arena.status="Brambleknot · committed roll-through and stationary braking."
	if not await capture(arena,"brambleknot-rest"):return false
	if not Roll.lock(arena,0):return false
	var from:Vector3=scout.attack.from
	var to:Vector3=scout.attack.to
	var direction:Vector3=(to-from).normalized()
	var side:=Vector3(-direction.z,0,direction.x)
	var due:int=scout.windup
	Roll.advance(arena,Clock.now()+int((due-Clock.now())*.6))
	if not await capture(arena,"brambleknot-warning"):return false
	player.pos=from+direction*1.8+side*1.25
	var hp:=Vitals.current_hp(player)
	Roll.advance(arena,due)
	for _i in 12:Roll.step(arena)
	if Vitals.current_hp(player)!=hp or scout.pos.distance_to(from)<1.0 or not await capture(arena,"brambleknot-roll",3):return false
	player.pos=scout.pos+direction*.45
	Roll.step(arena)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"brambleknot-contact",3):return false
	player.pos=to+side*1.6
	if not Roll.brake(arena,scout) or not await capture(arena,"brambleknot-brake"):return false
	Clock.end_stepped()
	return true

func render_nightbloom(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	player.pos=Lob.at_range(arena,scout.pos)
	if not player.pos.is_finite():return false
	player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
	Clock.begin_stepped(20000)
	scout.engaged=true
	arena.status="Nightbloom · two separately warned, sequence-gated lobs."
	if not await capture(arena,"nightbloom-rest"):return false
	if not Lob.lock_lob(arena,scout,"nightbloom_volley"):return false
	var due:int=scout.windup
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.55))
	if not await capture(arena,"nightbloom-warning"):return false
	Lob.advance_to(arena,due-100)
	if not await capture(arena,"nightbloom-full-charge",3):return false
	Lob.advance_to(arena,due)
	if arena.enemy_hazards.size()!=1:return false
	var entry:Dictionary=arena.enemy_hazards[0]
	var first_point:Vector3=entry.point
	if not await capture(arena,"nightbloom-release",3):return false
	Lob.advance_to(arena,int(entry.activate)-250)
	if not await capture(arena,"nightbloom-flight"):return false
	player.pos=entry.point
	var before:float=Vitals.current_hp(player)
	Lob.advance_to(arena,int(entry.activate))
	if Vitals.current_hp(player)>=before or not await capture(arena,"nightbloom-impact",3):return false
	Lob.advance_to(arena,int(entry.until))
	if not await capture(arena,"nightbloom-recovery"):return false
	player.pos=Lob.at_range(arena,scout.pos,first_point)
	if not Vector3(player.pos).is_finite():return false
	Lob.advance_to(arena,int(scout.ready)-20)
	# Combat time advanced through recovery; let the previous damage and
	# impact presentation also decay before documenting the next attack.
	var effects:Node=arena.stage.get_node("CombatEffects")
	for _i in 16:
		arena._process(.10)
		effects.step(.10)
	if not Lob.lock_lob(arena,scout,"nightbloom_second_lob"):return false
	due=int(scout.windup)
	var second_point:Vector3=scout.attack.patches[0]
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.55))
	if not await capture(arena,"nightbloom-second-warning"):return false
	Lob.advance_to(arena,due)
	if arena.enemy_hazards.size()!=1:return false
	entry=arena.enemy_hazards[0]
	player.pos=first_point
	Lob.advance_to(arena,int(entry.activate)-250)
	if not await capture(arena,"nightbloom-second-flight"):return false
	before=Vitals.current_hp(player)
	var since:int=arena.combat_event_serial
	Lob.advance_to(arena,int(entry.activate))
	if Vitals.current_hp(player)!=before or Lob.impact_events(arena,since,second_point).size()!=1 or not await capture(arena,"nightbloom-second-evaded",3):return false
	# Let the ordinary scripted controller move the living body after the
	# pair; this is not a hand-animated translation or a preview-only pose.
	arena.set_control("attacks",false);arena.set_control("movement",true)
	var moved:=false
	for distance in [6.5,1.8]:
		var at:=Lob.at_range(arena,scout.pos,Vector3.INF,float(distance))
		if not at.is_finite():continue
		player.pos=at
		var initial:Vector3=scout.pos
		for tick in 240:
			Lob.step(arena)
			if tick%3==0:arena._process(.05)
			if scout.pos.distance_to(initial)>.30 and scout.pos.distance_to(player.pos)<6.8:
				print("NIGHTBLOOM_ACTUAL_TRAVEL_METRES ",scout.pos.distance_to(initial))
				moved=await capture(arena,"nightbloom-live-root-travel",1);break
		if moved:break
	if not moved:printerr("FAIL: actual Nightbloom movement capture unavailable");return false
	Clock.end_stepped()
	return true


func render_nightbloom_channel(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Status=preload("res://combat_status.gd")
	const Outgoing=preload("res://outgoing_hits.gd")
	Clock.begin_stepped(42000)
	scout.engaged=true
	arena.set_control("invincible",true)
	var near_point:=Lob.at_range(arena,scout.pos)
	var far:=Lob.at_range(arena,scout.pos,Vector3.INF,8.5)
	var inspect_at:=Lob.at_range(arena,scout.pos,Vector3.INF,3.3)
	if not near_point.is_finite() or not far.is_finite() or not inspect_at.is_finite():return false
	player.pos=near_point
	for cast in 3:
		if cast==2:Lob.advance_to(arena,maxi(int(scout.ready),int(scout.framework_cooldowns.nightbloom_volley))-20)
		if not Lob.lock_lob(arena,scout,"nightbloom_second_lob" if cast==1 else "nightbloom_volley"):return false
		if cast==2:player.pos=far
		Lob.advance_to(arena,int(scout.windup))
		if cast<2:Lob.advance_to(arena,int(scout.ready))
	for _i in 360:
		Lob.step(arena)
		if arena.encounter.framework_channeling(0):break
	if not arena.encounter.framework_channeling(0):return false
	player.pos=inspect_at
	arena.status="Actual channel; damage vulnerability and status cue."
	Status.sync(arena,Clock.now())
	if not await capture(arena,"nightbloom-channel-held"):return false
	var before:int=arena.encounter.hp(0)
	var hit:=Outgoing.affinity_world(arena,1,0,4,Clock.now(),Color.WHITE)
	if hit.get("applied_hp",-1)!=6 or arena.encounter.hp(0)!=before-6 or not await capture(arena,"nightbloom-channel-contact",3):return false
	for _i in 180:
		Lob.step(arena)
		if not arena.encounter.framework_channeling(0):break
	if arena.encounter.framework_channeling(0):return false
	Status.sync(arena,Clock.now())
	if not await capture(arena,"nightbloom-channel-ended"):return false
	arena.set_control("invincible",false)
	Clock.end_stepped()
	return true

func render_cinder_wilt(arena:Node,scout:Dictionary,player:Dictionary,kind:int) -> bool:
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Sweep=preload("res://tests/support/rootwrought_sweep_case.gd")
	player.pos=Sweep.near(arena,scout.pos) if kind==17 else Lob.at_range(arena,scout.pos)
	if not player.pos.is_finite():return false
	player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
	Clock.begin_stepped(36000 if kind==17 else 56000)
	scout.engaged=true
	var name:="cinderbole" if kind==17 else "wiltshade"
	arena.status="Practice-only %s submove; incomplete base kit."%name.capitalize()
	if not await capture(arena,name+"-rest"):return false
	var locked:=Sweep.lock_sweep(arena,scout,player) if kind==17 else Lob.lock_lob(arena,scout)
	if not locked:return false
	var due:int=scout.windup
	if kind==17:
		var sector:Dictionary=scout.attack.framework_release.sector
		player.pos=Vector3(sector.from.x,0,sector.from.y)+Vector3(sector.facing.x,0,sector.facing.y)*1.8
	else:player.pos=scout.attack.patches[0]
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.66))
	if not await capture(arena,name+"-warning"):return false
	var hp:float=Vitals.current_hp(player)
	Lob.advance_to(arena,due+120)
	if Vitals.current_hp(player)>=hp or not await capture(arena,name+"-release"):return false
	Lob.advance_to(arena,due+650)
	if not await capture(arena,name+"-recovery"):return false
	Clock.end_stepped()
	return true

func render_gravegraft(arena:Node)->bool:
	const GraveCase=preload("res://tests/support/gravegraft_case.gd")
	Clock.begin_stepped(26000)
	arena.set_control("movement",true)
	var setup:=GraveCase.practice_setup(arena)
	if setup.is_empty() or not await capture(arena,"gravegraft-and-living-ally"):return false
	if not GraveCase.die(arena,setup.fighter) or not arena.encounter.can_reanimate(setup.fighter):return false
	arena.status="Gravegraft · the actual defeated body is eligible exactly once."
	if not await capture(arena,"gravegraft-original-defeat",3):return false
	if not GraveCase.lock(arena,setup.caster):return false
	var caster:Dictionary=arena.encounter.scout(setup.caster)
	var due:int=caster.windup;var hp:int=arena.encounter.hp(setup.caster)
	var record:Dictionary=caster.attack.framework_release.revival
	arena.status="Reanimation · the fungal body wilts while the outward tether travels."
	advance_to(arena,due-1050)
	if not await capture(arena,"gravegraft-tether-start"):return false
	advance_to(arena,due-230)
	if not await capture(arena,"gravegraft-tether-wilting"):return false
	advance_to(arena,due)
	if not arena.encounter.reanimated(setup.fighter) or arena.encounter.hp(setup.caster)!=hp-int(record.cost):return false
	arena.status="Actual restore · the caster paid health; the ally has reduced HP and a fresh combat life."
	if not await capture(arena,"gravegraft-real-reanimation",3):return false
	advance_to(arena,due+650)
	return await capture(arena,"gravegraft-recovery",3)

func render_sporemidden(arena:Node,parent:Dictionary,player:Dictionary)->bool:
	const BroodCase=preload("res://tests/support/sporemidden_case.gd")
	const Conditions=preload("res://player_hit_conditions.gd")
	Clock.begin_stepped(26000)
	arena.set_control("movement",true)
	parent.rooted_until=Clock.now()+60000;parent.engaged=true
	player.pos=BroodCase.target(arena,parent.pos,5.3)
	if not Vector3(player.pos).is_finite() or not await capture(arena,"sporemidden-rest"):return false
	if not BroodCase.lock(arena,0,BroodCase.HATCH):return false
	var due:int=parent.windup;var at:Vector3=parent.attack.hatch[0]
	arena.status="Sporemidden · swelling cap and actual marked hatch site."
	advance_to(arena,due-500)
	if not await capture(arena,"sporemidden-hatch-tell"):return false
	advance_to(arena,due)
	var children:=BroodCase.children(arena)
	if children.size()!=1 or not await capture(arena,"sporemidden-real-stalkling",3):return false
	var child:int=children[0];var actor:Dictionary=arena.encounter.scout(child)
	player.pos=BroodCase.target(arena,at,2.0)
	if not Vector3(player.pos).is_finite() or not BroodCase.lock(arena,child,BroodCase.LUNGE):return false
	due=actor.windup;player.pos=actor.attack.to;player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	arena.status="Stalkling · separate certified lunge; the parent does not strike."
	advance_to(arena,due-220)
	if not await capture(arena,"stalkling-lunge-warning"):return false
	var hp:=Vitals.current_hp(player)
	advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"stalkling-actual-contact",3):return false
	advance_to(arena,due+540)
	return await capture(arena,"stalkling-recovery",3)

func render_wiltshade(arena:Node,scout:Dictionary,player:Dictionary)->bool:
	const Wilt=preload("res://enemy_wiltshade.gd")
	const Practice=preload("res://tests/support/wiltshade_case.gd")
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Outgoing=preload("res://outgoing_hits.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	var origin:Vector3=scout.pos
	player.pos=Practice.point_for(arena,origin)
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	Clock.begin_stepped(56000)
	scout.engaged=true
	arena.status="Wiltshade · real damageable copies, joining links and actual swap."
	if not Vector3(player.pos).is_finite() or not await capture(arena,"wiltshade-original"):return false
	if not Practice.lock(arena,0,Practice.BASIC):return false
	var due:int=scout.windup
	var point:Vector3=scout.attack.patches[0]
	player.pos=point
	if not await capture(arena,"wiltshade-bloom-warning-start"):return false
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
	if not await capture(arena,"wiltshade-bloom-warning"):return false
	Lob.advance_to(arena,due)
	var nodes:=Wilt.nodes(arena,0)
	if nodes.size()!=3 or not await capture(arena,"wiltshade-real-copies",3):return false
	player.pos=Practice.point_for(arena,origin,nodes)
	if not Practice.lock(arena,0,Practice.LINK):return false
	var links:Array=scout.attack.framework_release.manifest.links.duplicate(true)
	due=scout.windup
	if links.size()!=2 or not await capture(arena,"wiltshade-two-links-start"):return false
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.56))
	if not await capture(arena,"wiltshade-inward-links"):return false
	var broken:=Practice.leaf(nodes,links)
	if broken<0:return false
	var keep:=Practice.survives(links,broken)
	Outgoing.hit_world(arena,1,broken,arena.encounter.position(broken),{"damage":1000.0,"knockback":0.0},Clock.now())
	if Practice.warns(arena).size()!=1 or not await capture(arena,"wiltshade-broken-link"):return false
	var edge:Dictionary=keep[0]
	player.pos=Wilt.v3(edge.a.point.lerp(edge.b.point,.5));player[Cond.STATE]=player[Cond.STATE].clear_grace()
	var hp:=Vitals.current_hp(player)
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"wiltshade-petal-band",3):return false
	nodes=Wilt.nodes(arena,0);var copy:Dictionary=nodes[1]
	arena.set_control("movement",true);scout.rooted_until=Clock.now()+20000
	player.pos=Practice.point_for(arena,origin,nodes,point)
	if not Vector3(player.pos).is_finite() or not Practice.lock(arena,0,Practice.BASIC):return false
	if not await capture(arena,"wiltshade-swap-spell"):return false
	player.pos=scout.attack.patches[0]
	Lob.advance_to(arena,int(scout.windup))
	if not scout.pos.is_equal_approx(Wilt.v3(copy.point)) or not await capture(arena,"wiltshade-swapped-original",3):return false
	Clock.end_stepped()
	return true

func render_cinderbole(arena:Node,scout:Dictionary,player:Dictionary,slot:=0)->bool:
	const Cinder=preload("res://tests/support/cinderbole_world_case.gd")
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Sweep=preload("res://tests/support/rootwrought_sweep_case.gd")
	const Cast=preload("res://tests/support/lanternmaw_case.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	var practice:bool=arena.is_practice_world()
	var approach:=Cinder.approach(arena,scout.pos,7.0) if practice else Vector3(player.pos)
	if not approach.is_finite():return false
	if practice:arena.set_control("movement",true)
	if practice:Clock.begin_stepped(36000)
	else:
		if not arena.prepare_resumed_enemy_framework():return false
	scout.engaged=true
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	arena.status="Cinderbole · moving ember footsteps, heavy swing, queued bark ruptures."
	player.pos=near(arena,scout.pos,3.4)
	if not Vector3(player.pos).is_finite():return false
	if not await capture(arena,"cinderbole-intact-idle"):return false
	player.pos=approach
	var ember:Dictionary={}
	for i in 360:
		Lob.step(arena)
		ember=Cinder.ember(arena,slot)
		if i%12==0 and i<96:
			if not await capture(arena,"cinderbole-walk-%03d"%i,2):return false
		if not ember.is_empty():break
	if ember.is_empty() or not await capture(arena,"cinderbole-step-warning"):return false
	if practice:
		# Only real admitted movement generates these two patches. Move the
		# observer ahead along the clear floor rather than injecting hazards.
		var ahead:Vector3=scout.pos+(approach-scout.pos).normalized()*5.6
		if arena.battlefield.can_spawn(ahead):player.pos=ahead
		for i in 120:
			Lob.step(arena)
			var patches:Array=arena.enemy_hazards.filter(func(e):return e.kind=="ember")
			if patches.size()>=2:
				Lob.advance_to(arena,Clock.now()+300)
				player.pos=Vector3(patches[0].point).lerp(patches[1].point,.5)
				if not await capture(arena,"cinderbole-trail-gap"):return false
				ember=patches[1];break
	player.pos=ember.point
	var hp:=Vitals.current_hp(player)
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	Lob.advance_to(arena,maxi(int(ember.activate),int(ember.next)))
	if Vitals.current_hp(player)>=hp or not await capture(arena,"cinderbole-ember-contact",3):return false
	player.pos=Sweep.near(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	if not (Sweep.lock_sweep(arena,scout,player) if practice else preload("res://tests/support/wickerthorn_world_case.gd").lock(arena,slot,Cinder.BASIC)):return false
	var due:int=scout.windup;var origin:Vector3=scout.pos
	var start:=Clock.now()
	for fraction in [.15,.35,.5]:
		Lob.advance_to(arena,start+int((due-start)*fraction))
		if not await capture(arena,"cinderbole-windup-%02d"%roundi(fraction*100),3):return false
	if not await capture(arena,"cinderbole-bough-warning"):return false
	if practice:
		var target_hp:=maxi(1,floori(float(scout.max_hp)*.50))
		for i in 4:
			if int(scout.framework_pressure.reached)>=1:break
			preload("res://outgoing_hits.gd").affinity_world(arena,1,slot,arena.encounter.hp(slot)-target_hp,Clock.now(),Color.ORANGE)
		if int(scout.framework_pressure.reached)!=1 or not await capture(arena,"cinderbole-crack-stage-1"):return false
	if not Cinder.cross_both(arena,1,slot) or not await capture(arena,"cinderbole-cracked-during-sweep"):return false
	player.pos=near(arena,origin,3.5)
	if not Vector3(player.pos).is_finite():return false
	for fraction in [.65,.80,.95]:
		Lob.advance_to(arena,start+int((due-start)*fraction))
		if not await capture(arena,"cinderbole-windup-%02d"%roundi(fraction*100),3):return false
	Lob.advance_to(arena,due)
	if not await capture(arena,"cinderbole-sweep-release",3):return false
	for age in [100,250,500,900]:
		Lob.advance_to(arena,due+age)
		if not await capture(arena,"cinderbole-sweep-recovery-%03d"%age,3):return false
	Lob.advance_to(arena,int(scout.ready)-20)
	if not await capture(arena,"cinderbole-held-recovery"):return false
	if not (Cast.lock_attack(arena,scout,Cinder.BLAST) if practice else preload("res://tests/support/wickerthorn_world_case.gd").lock(arena,slot,Cinder.BLAST)):return false
	due=scout.windup
	player.pos=near(arena,origin,1.8)
	if not Vector3(player.pos).is_finite():return false
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
	if not await capture(arena,"cinderbole-threshold-warning"):return false
	player[Cond.STATE]=player[Cond.STATE].clear_grace();hp=Vitals.current_hp(player)
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"cinderbole-threshold-hit",3):return false
	for age in [60,120,180,260,340]:
		Lob.advance_to(arena,due+age)
		if not await capture(arena,"cinderbole-rupture-%03d"%age,3):return false
	player.pos=near(arena,origin,3.5)
	if not (Cast.lock_attack(arena,scout,Cinder.BLAST) if practice else preload("res://tests/support/wickerthorn_world_case.gd").lock(arena,slot,Cinder.BLAST)):return false
	Lob.advance_to(arena,int(scout.windup))
	if not await capture(arena,"cinderbole-second-rupture",3):return false
	if not await capture(arena,"cinderbole-persistent-cracks"):return false
	Clock.end_stepped()
	return true

func render_lanternmaw(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Lantern=preload("res://tests/support/lanternmaw_case.gd")
	const Lure=preload("res://enemy_lanternmaw.gd")
	var origin:Vector3=scout.pos
	var lure_point:=Lure.point(arena,scout)
	var outward:Vector3=(lure_point-origin).normalized()
	if not Lure.concealed(scout) or not lure_point.is_finite():return false
	player.pos=lure_point+outward*.95
	player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
	Clock.begin_stepped(80000)
	scout.engaged=true
	arena.status="Lanternmaw: imitation, distinct actual body and living appendage."
	if not await capture(arena,"lanternmaw-concealed"):return false
	var first:Vector3=player.pos
	if not arena.harvest_wild_flora(1,Lure.identity(arena,0)) or Lure.concealed(scout) or player.pos.distance_to(first)<.5:return false
	if not await capture(arena,"lanternmaw-ambush",3):return false
	player.pos=lure_point+outward
	Lob.step(arena);player.pos=lure_point
	Lob.step(arena)
	if player.pos.distance_to(lure_point)<1.2:return false
	if not await capture(arena,"lanternmaw-contact",3):return false
	player.pos=Lob.at_range(arena,origin)
	if not player.pos.is_finite():return false
	if not Lantern.lock_attack(arena,scout,"lantern_lure_pull"):return false
	var due:int=scout.windup
	var point:Vector3=scout.attack.to
	player.pos=point
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
	if not await capture(arena,"lanternmaw-pull-warning"):return false
	var hp:float=Vitals.current_hp(player)
	Lob.advance_to(arena,due+90)
	if player.pos.distance_to(point)<.5 or Vitals.current_hp(player)!=hp or not await capture(arena,"lanternmaw-pull-release"):return false
	# The fixture advances combat time in steps without rendering each frame.
	# Let the presentation-only pull caption decay over the real recovery
	# opening as well, so the next capture is not a stale overlay.
	Lob.advance_to(arena,due+1000)
	var effects:Node=arena.stage.get_node("CombatEffects")
	for _i in 10:
		arena._process(.10)
		effects.step(.10)
	if not await capture(arena,"lanternmaw-pull-recovery"):return false
	player.pos=origin+(point-origin).normalized()*1.10
	Lob.advance_to(arena,int(scout.ready))
	for _i in 10:
		arena._process(.10)
		effects.step(.10)
	if not Lantern.lock_attack(arena,scout,"lantern_lure_bite"):return false
	var sector:Dictionary=scout.attack.framework_release.sector
	player.pos=Vector3(sector.from.x,0,sector.from.y)+Vector3(sector.facing.x,0,sector.facing.y)*1.10
	due=int(scout.windup)
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
	if not await capture(arena,"lanternmaw-bite-warning"):return false
	Lob.advance_to(arena,due+120)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"lanternmaw-bite-release"):return false
	Lob.advance_to(arena,due+660)
	if not await capture(arena,"lanternmaw-recovery"):return false
	Clock.end_stepped()
	return true

func render_seamroot(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Cast=preload("res://tests/support/lanternmaw_case.gd")
	const Seam=preload("res://tests/support/seamroot_case.gd")
	arena.set_control("movement",true)
	player.pos=Seam.exit_at(arena,scout.pos)
	if not player.pos.is_finite():return false
	player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
	Clock.begin_stepped(100000)
	scout.engaged=true
	arena.status="Seamroot · certified emergence, then one separately warned braided root lash."
	if not await capture(arena,"seamroot-rest"):return false
	if not Cast.lock_attack(arena,scout,"seamroot_burrow"):return false
	var due:int=scout.windup
	var at:Vector3=scout.attack.to
	var dir:Vector3=(at-Vector3(scout.attack.from)).normalized()
	player.pos=at+dir.cross(Vector3.UP)*.6
	# Prime the normal warning clock at the actual lock, then sample the
	# same warning later rather than first opening it mid-windup.
	if not await capture(arena,"seamroot-emergence-start"):return false
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
	if not await capture(arena,"seamroot-emergence-warning"):return false
	var hp:float=Vitals.current_hp(player)
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or Vector3(scout.pos).distance_to(at)>.05:
		printerr("FAIL: actual emergence at due=",due," hp=",Vitals.current_hp(player)," before=",hp," body=",scout.pos," exit=",at)
		return false
	if not await capture(arena,"seamroot-emergence-impact"):return false
	# Use the real recovery deadline for the second action, and decay the
	# prior captions through the ordinary presentation time owner.
	Lob.advance_to(arena,due+650)
	if not await capture(arena,"seamroot-emergence-recovery"):return false
	arena.set_control("movement",false)
	var effects:Node=arena.stage.get_node("CombatEffects")
	player.pos=Vector3(scout.pos)+dir*1.8
	Lob.advance_to(arena,int(scout.ready))
	for _i in 16:
		arena._process(.10)
		effects.step(.10)
	if not Cast.lock_attack(arena,scout,"seamroot_root_arc"):return false
	var sector:Dictionary=scout.attack.framework_release.sector
	player.pos=Vector3(sector.from.x,0,sector.from.y)+Vector3(sector.facing.x,0,sector.facing.y)*1.8
	due=int(scout.windup)
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.68))
	if not await capture(arena,"seamroot-root-arc-warning"):return false
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,due+90)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"seamroot-root-arc-release"):return false
	Lob.advance_to(arena,due+500)
	if not await capture(arena,"seamroot-unwind"):return false
	Clock.end_stepped()
	return true

func render_coilpod(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Cast=preload("res://tests/support/lanternmaw_case.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	var origin:Vector3=scout.pos
	player.pos=near(arena,origin,1.55)
	if not player.pos.is_finite():return false
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	Clock.begin_stepped(120000)
	scout.engaged=true
	arena.status="Coilpod · closed plates protect between two actual independently warned lashes."
	if not await capture(arena,"coilpod-closed"):return false
	if not Cast.lock_attack(arena,scout,"hollowback_stomp"):return false
	var due:int=scout.windup
	var sector:Dictionary=scout.attack.framework_release.sector
	var direction:=Vector3(sector.facing.x,0,sector.facing.y)
	player.pos=origin+direction*1.65
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.60))
	if not await capture(arena,"coilpod-left-warning"):return false
	var hp:float=Vitals.current_hp(player)
	Lob.advance_to(arena,due+60)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"coilpod-left-release"):return false
	Lob.advance_to(arena,due+520)
	if not await capture(arena,"coilpod-left-open-recovery"):return false
	player.pos=origin-direction*1.65
	Lob.advance_to(arena,int(scout.ready))
	var effects:Node=arena.stage.get_node("CombatEffects")
	for _i in 12:
		arena._process(.10)
		effects.step(.10)
	if not Cast.lock_attack(arena,scout,"hollowback_right_lash"):return false
	sector=scout.attack.framework_release.sector
	var other_dir:=Vector3(sector.facing.x,0,sector.facing.y)
	if direction.dot(other_dir)>-.9:return false
	player.pos=origin+other_dir*1.65
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	due=int(scout.windup)
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.64))
	if not await capture(arena,"coilpod-right-warning"):return false
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,due+60)
	if Vitals.current_hp(player)>=hp or not await capture(arena,"coilpod-right-release"):return false
	Lob.advance_to(arena,due+520)
	if not await capture(arena,"coilpod-right-open-recovery"):return false
	arena.set_control("attacks",false)
	Lob.advance_to(arena,int(scout.ready)+40)
	for _i in 12:
		arena._process(.10)
		effects.step(.10)
	if not await capture(arena,"coilpod-closed-after-recovery"):return false
	Clock.end_stepped()
	arena.set_control("attacks",true)
	return true

func render_thornweft(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Case=preload("res://tests/support/thornweft_case.gd")
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Cast=preload("res://tests/support/lanternmaw_case.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	const Paths=preload("res://enemy_runner_paths.gd")
	const Path=preload("res://mob_sim/abilities/runner_path.gd")
	player.pos=Case.at_range(arena,scout.pos)
	if not player.pos.is_finite():return false
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	Clock.begin_stepped(140000)
	scout.engaged=true
	arena.status="Thornweft · continuous spreading front, settled brambles and retraction."
	if not await capture(arena,"thornweft-rest"):return false
	if not Cast.lock_attack(arena,scout,Case.MOVE):return false
	var previous:=Vector3.INF
	for pattern in 3:
		if pattern>0 and not Case.cast_again(arena,scout,previous):return false
		var capture_data:Dictionary=scout.attack.framework_release
		if capture_data.runner_pattern!=pattern:return false
		var path:PackedVector2Array=capture_data.points
		var name:String="thornweft-"+Path.PATTERNS[pattern]
		var due:int=scout.windup
		player.pos=Paths.v3(path[3])
		Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
		if not await capture(arena,name+"-warning"):return false
		player[Cond.STATE]=player[Cond.STATE].clear_grace()
		var hp:=Vitals.current_hp(player)
		Lob.advance_to(arena,due)
		var hazard:=Case.entry(arena)
		if hazard.is_empty() or Vitals.current_hp(player)!=hp:return false
		Lob.advance_to(arena,int(hazard.activate)+230)
		if Vitals.current_hp(player)>=hp or not await capture(arena,name+"-front",3):return false
		Lob.advance_to(arena,int(hazard.activate)+600)
		if not await capture(arena,name+"-advance"):return false
		player.pos=Paths.v3(path[6])
		Lob.advance_to(arena,int(hazard.activate)+1100)
		if not await capture(arena,name+"-settled"):return false
		Lob.advance_to(arena,int(hazard.activate)+3100)
		if not await capture(arena,name+"-retract"):return false
		previous=Paths.v3(path[-1])
		Lob.advance_to(arena,int(hazard.until))
		if not arena.enemy_hazards.is_empty():return false
	if not await capture(arena,"thornweft-clear"):return false
	Clock.end_stepped()
	return true

func render_thornweft_ordinary(game:Node,player:Dictionary)->bool:
	const Thorn=preload("res://tests/support/thornweft_world_case.gd")
	const Practice=preload("res://tests/support/thornweft_case.gd")
	const Path=preload("res://mob_sim/abilities/runner_path.gd")
	const Paths=preload("res://enemy_runner_paths.gd")
	const Roll=preload("res://tests/support/brambleknot_world_case.gd")
	const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	Clock.begin_stepped(26000)
	player[Vitals.STATE]=player[Vitals.STATE].with_hp(100)
	var slot:=Thorn.generate(game,player,OS.get_environment("MYSTICAL_THORNWEFT_FOLIAGE")!="1")
	if slot<0 or not game.prepare_resumed_enemy_framework():return false
	var scout:Dictionary=game.encounter.scout(slot)
	game.status="Thornweft · generated Wilds · actual runner"
	if not await capture(game,"thornweft-wilds-rest"):return false
	for pattern in 3:
		if pattern>0:player.pos=Practice.at_range(game,scout.pos,Vector3.INF,pattern,slot%2==1)
		if not Vector3(player.pos).is_finite() or not Wicker.lock(game,slot,Thorn.MOVE):return false
		var plan:Dictionary=scout.attack.framework_release
		if plan.runner_pattern!=pattern:return false
		var points:PackedVector2Array=plan.points
		var due:int=scout.windup
		var name:String="thornweft-wilds-"+Path.PATTERNS[pattern]
		player.pos=Paths.v3(points[3])
		Roll.advance(game,due-150)
		if not await capture(game,name+"-warning"):return false
		player[Cond.STATE]=player[Cond.STATE].clear_grace()
		var hp:=Vitals.current_hp(player)
		Roll.advance(game,due)
		var hazard:=Practice.entry(game)
		if hazard.is_empty():return false
		Roll.advance(game,int(hazard.activate)+230)
		if Vitals.current_hp(player)>=hp or not await capture(game,name+"-front"):return false
		Roll.advance(game,int(hazard.activate)+600)
		if not await capture(game,name+"-advance"):return false
		player.pos=Paths.v3(points[6])
		Roll.advance(game,int(hazard.activate)+1100)
		if not await capture(game,name+"-settled"):return false
		Roll.advance(game,int(hazard.activate)+3100)
		if not await capture(game,name+"-retract"):return false
		player.pos=game.battlefield.entry
		Roll.advance(game,int(hazard.until))
		if not Practice.entry(game).is_empty():return false
	return true


func render_chorusreed(arena:Node,scout:Dictionary,player:Dictionary) -> bool:
	const Chorus=preload("res://tests/support/chorusreed_case.gd")
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Cast=preload("res://tests/support/lanternmaw_case.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	if arena.encounter.scout_count()!=2:return false
	var escort:Dictionary=arena.encounter.scout(1)
	Clock.begin_stepped(160000)
	var origin:Vector3=scout.pos
	var direction:=Chorus.setup_lane(arena,origin)
	if not direction.is_finite():return false
	player.pos=origin+direction*3.8;player[Cond.STATE]=player[Cond.STATE].clear_grace()
	escort.pos=origin+direction*3.1;escort.ready=Clock.now()+60000
	scout.engaged=true
	arena.status="Chorusreed: optional real ally relay, charged chorus and independent shots."
	if not await capture(arena,"chorusreed-rest"):return false
	if not Cast.lock_attack(arena,scout,"root_choir_pulse"):return false
	var due:int=scout.windup
	if not await capture(arena,"chorusreed-warning-start"):return false
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.66))
	if not await capture(arena,"chorusreed-warning"):return false
	var hp:float=Vitals.current_hp(player)
	var event_start:int=arena.combat_event_serial
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or Chorus.pulses(arena,event_start).size()!=2:return false
	# Sample the real short release without advancing combat time or waiting
	# for the entire visual lifetime to elapse before the screenshot.
	if not await capture(arena,"chorusreed-pulse",3):return false
	Lob.advance_to(arena,due+600)
	if not await capture(arena,"chorusreed-recovery"):return false
	if not Chorus.seek_next(arena,scout,origin+direction*4.65,Chorus.CHARGED):return false
	due=int(scout.windup)
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.54))
	if not await capture(arena,"chorusreed-charged-warning"):return false
	var side:=direction.cross(Vector3.UP)
	escort.pos=origin+direction+side
	hp=Vitals.current_hp(player);event_start=arena.combat_event_serial
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or Chorus.pulses(arena,event_start).size()!=1:return false
	if not await capture(arena,"chorusreed-charged-direct",3):return false
	if not Chorus.seek_next(arena,scout,origin-direction*2.5,Chorus.CHAIN):return false
	for remaining in [2,1,0]:
		if remaining==1 and scout.attack.framework_release.relay.get("mode","")!="bend":return false
		if not await capture(arena,"chorusreed-chain-%d-warning"%(3-remaining)):return false
		Lob.advance_to(arena,int(scout.windup))
		if scout.framework_chorus_remaining!=remaining:return false
		if not await capture(arena,"chorusreed-chain-%d-release"%(3-remaining),3):return false
		if remaining>0 and not Chorus.seek_next(arena,scout,origin+direction*(2.0 if remaining==2 else -2.5),Chorus.CHAIN):return false
	Clock.end_stepped()
	return true

func render_huskwhorl(arena:Node,scout:Dictionary,player:Dictionary,slot:=-1) -> bool:
	const Husk=preload("res://tests/support/huskwhorl_case.gd")
	const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
	const Cast=preload("res://tests/support/lanternmaw_case.gd")
	const Cond=preload("res://player_hit_conditions.gd")
	var practice:bool=arena.is_practice_world()
	if practice:arena.set_control("movement",true)
	else:
		if not await capture_husk_air_surface(arena,scout,player,slot):print("HUSKWHORL_RENDER: no visible, air-certified wet/rubble sample on this floor")
	var lock:=func(ability:String)->bool:
		return preload("res://tests/support/lanternmaw_case.gd").lock_attack(arena,scout,ability) if practice else preload("res://tests/support/wickerthorn_world_case.gd").lock(arena,slot,ability)
	player.pos=Husk.drop_point(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	if practice:Clock.begin_stepped(180000)
	scout.engaged=true
	arena.status="Huskwhorl: ground-certified seed drop and grounded shell ring."
	if not await capture(arena,"huskwhorl-hover"):return false
	if not lock.call("wasp_skirmish"):return false
	var origin:Vector3=scout.attack.from
	var mark:Vector3=scout.attack.to
	var dir:Vector3=(mark-origin).normalized()
	var due:int=scout.windup
	if not await capture(arena,"huskwhorl-drop-tell-start"):return false
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.72))
	if not await capture(arena,"huskwhorl-drop-tell"):return false
	player.pos=mark
	var hp:float=Vitals.current_hp(player)
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or scout.pos.distance_to(mark)>.05 or not await capture(arena,"huskwhorl-drop-hit",3):return false
	# Hold the real landed body at its accepted position for this measured
	# comparison, as the headless independent-move fixture does.
	if practice:arena.set_control("movement",false)
	for offset in [80,160,240]:
		Lob.advance_to(arena,due+offset)
		if not await capture(arena,"huskwhorl-drop-%03d"%offset,2):return false
	Lob.advance_to(arena,due+360)
	if not await capture(arena,"huskwhorl-drop-recovery"):return false
	var drop_deadline:int=scout.framework_cooldowns.wasp_skirmish
	player.pos=mark+dir*1.60
	Lob.advance_to(arena,int(scout.ready)-20)
	if not lock.call("huskwhorl_shell_ring"):return false
	var spots:Array=scout.attack.patches.duplicate()
	due=int(scout.windup)
	if not await capture(arena,"huskwhorl-ring-tell-start"):return false
	player.pos=Vector3(spots[0]).lerp(spots[1],.5)
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.67))
	if not await capture(arena,"huskwhorl-ring-band"):return false
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	hp=Vitals.current_hp(player)
	var since:int=arena.combat_event_serial
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)>=hp or Husk.accepted_ring(arena,since).size()!=1 or not await capture(arena,"huskwhorl-ring-hit",3):return false
	for offset in [50,100,150,200,250,300,350,400,600,900]:
		Lob.advance_to(arena,due+offset)
		if not await capture(arena,"huskwhorl-spin-%03d"%offset,2):return false
	if not practice:
		player.pos=mark+dir*.55
		return await capture(arena,"huskwhorl-inner-melee-route")
	var ring_deadline:int=scout.framework_cooldowns.huskwhorl_shell_ring
	player.pos=Husk.drop_point(arena,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	Lob.advance_to(arena,maxi(drop_deadline,int(scout.ready))-20)
	arena.set_control("movement",true)
	if not Cast.lock_attack(arena,scout,"wasp_skirmish"):return false
	origin=scout.attack.from;mark=scout.attack.to;dir=(mark-origin).normalized()
	player.pos=origin.lerp(mark,.4)
	hp=Vitals.current_hp(player)
	Lob.advance_to(arena,int(scout.windup))
	if Vitals.current_hp(player)!=hp or scout.pos.distance_to(mark)>.05:return false
	arena.set_control("movement",false)
	player.pos=mark+dir*1.60
	Lob.advance_to(arena,maxi(ring_deadline,int(scout.ready))-20)
	# Stepped combat time advanced several seconds without corresponding
	# display frames. Decay prior presentation-only text/effects before
	# the second warning so an old damage label cannot imply a center hit.
	var effects:Node=arena.stage.get_node("CombatEffects")
	for _i in 16:
		arena._process(.10)
		effects.step(.10)
	if not Cast.lock_attack(arena,scout,"huskwhorl_shell_ring"):return false
	player.pos=mark+dir*.55
	player[Cond.STATE]=player[Cond.STATE].clear_grace()
	due=int(scout.windup)
	Lob.advance_to(arena,Clock.now()+int((due-Clock.now())*.65))
	if not await capture(arena,"huskwhorl-safe-center"):return false
	hp=Vitals.current_hp(player);since=arena.combat_event_serial
	Lob.advance_to(arena,due)
	if Vitals.current_hp(player)!=hp or Husk.accepted_ring(arena,since).size()!=1 or not await capture(arena,"huskwhorl-center-evade",3):return false
	Clock.end_stepped()
	return true

## A presentation sample on the actual generated floor. The independent
## live fixture separately verifies native motion through the whole wet/low
## corridor. Never change the floor, water, collision or permission rules.
func capture_husk_air_surface(game:Node,scout:Dictionary,player:Dictionary,slot:int)->bool:
	var field:RefCounted=game.battlefield
	var shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
	var surfaces:Array=field.ground.water.duplicate()
	for block in field.ground.blockers:
		if block.get("cover_role","")==shape.LOW_RUBBLE:surfaces.append(block)
	if not game.prepare_resumed_enemy_framework():return false
	for surface in surfaces:
		var bounds:Rect2=surface.bounds
		# Search shallow edge samples rather than deep water unseen by a player.
		for x in range(ceili(bounds.size.x/.8)+1):
			for z in range(ceili(bounds.size.y/.8)+1):
				var p:=bounds.position+Vector2(x,z)*.8
				if not shape.contains(surface,p):continue
				var wet:=Vector3(p.x,0,p.y)
				if not field.occupied(wet,.34) or not game.enemy_framework.huskwhorl_air_clear(slot,wet,wet):continue
				for i in 12:
					var shore:=wet+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.)*3.2
					if not field.can_spawn(shore) or not game.enemy_framework.huskwhorl_air_clear(slot,shore,wet) or not field.clear_line(shore,wet):continue
					var original:Vector3=scout.pos;var observer:Vector3=player.pos
					scout.pos=wet;player.pos=shore
					var ok:=await capture(game,"huskwhorl-air-over-surface",10)
					scout.pos=original;player.pos=observer;game.enemy_framework.invalidate()
					print("HUSKWHORL_RENDER: air-certified visual sample ",surface.id," at ",wet," / dry observer ",shore)
					return ok
	return false

func step(game: Node) -> void:
	Clock.step()
	game.tick_enemies(1.0/60.0,Clock.now())
	game.Bosses.tick_hazards(game,Clock.now())

func advance_to(game: Node, deadline: int) -> void:
	while Clock.now()<deadline:
		step(game)

func near(game: Node, origin: Vector3, distance: float) -> Vector3:
	for i in 16:
		var position:=origin+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*distance
		if not game.battlefield.occupied(position,.45) and game.battlefield.clear_line(origin,position,.1):
			return position
	return Vector3.INF

## Relocate the selected prototype and player to an actual reachable opening,
## without modifying terrain or camera. This complements (not replaces) the
## first normal-spawn screenshots where existing canopy obscured the fight.
func open_pair(game: Node, kind: int) -> Dictionary:
	var distance:=3.2 if kind==6 else .75
	var best:Dictionary={}
	var best_score:float=-INF
	for x in range(-20,21,3):
		for z in range(-20,21,3):
			var origin:=Vector3(x,0,z)
			if origin.distance_to(game.battlefield.advance)<7.0 or game.battlefield.occupied(origin,1.25) or not game.battlefield.can_spawn(origin):
				continue
			for i in 8:
				var at:=origin+Vector3(cos(i*TAU/8.0),0,sin(i*TAU/8.0))*distance
				if game.battlefield.occupied(at,1.25) or not game.battlefield.clear_line(origin,at,.25):
					continue
				var front:=Vector3(1.0,0,4.0)
				var score:=0.0
				for sample in [origin,at,origin+front,at+front,at+Vector3.LEFT*2.0,at+Vector3.RIGHT*2.0]:
					for clearance in [.5,1.0,1.5,2.0,2.5]:
						if not game.battlefield.occupied(sample,clearance):score+=1.0
				if score>best_score and (kind!=16 or not Escape.plan(game.battlefield,origin).is_empty()):
					best_score=score
					best={"actor":origin,"player":at}
	return best

func generate(game: Node, player: Dictionary, kind: int) -> int:
	var route:=1 if kind==6 else 0
	Case.set_world(game,{"destination":route,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(route,7,seed,int(game.get_meta("gate_elite",{}).get("kind",-1)))
		if not kind in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for slot in game.encounter.scout_count():
			if not game.encounter.alive(slot):continue
			var scout:Dictionary=game.encounter.scout(slot)
			if int(scout.kind)!=kind or not Framework.marked(scout):continue
			if OS.get_environment("MYSTICAL_BOTANICAL_OPEN_CLEARING")=="1":
				var opening:=open_pair(game,kind)
				if not opening.is_empty():
					scout.pos=opening.actor
					player.pos=opening.player
					return slot
			else:
				var at:=near(game,scout.pos,3.2 if kind==6 else .75)
				if at.is_finite() and (kind!=16 or not Escape.plan(game.battlefield,scout.pos).is_empty()):
					player.pos=at
					return slot
	return -1

func capture(game: Node, name: String, frames:=10) -> bool:
	# Settle only visual interpolation, not combat or simulation time.
	var timing:Array[float]=[];var tick:=Time.get_ticks_usec()
	for _i in frames:
		game._process(.05)
		await process_frame
		await RenderingServer.frame_post_draw
		var next:=Time.get_ticks_usec();timing.append(float(next-tick)*.001);tick=next
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty():
		printerr("FAIL: rendered frame unavailable ",name)
		return false
	if name.begins_with("wickerthorn") or name.begins_with("thornweft"):
		timing.sort()
		print("CAPTURE ",name," time=",Clock.now()," frames=",frames," p95_ms=",snappedf(timing[ceili((timing.size()-1)*.95)],.01)," primitives=",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	return frame.save_png(output.path_join(name+".png"))==OK

func render_kit(game: Node, player: Dictionary, kind: int) -> bool:
	player[Vitals.STATE]=player[Vitals.STATE].with_hp(100)
	Clock.begin_stepped(10000)
	var slot:=generate(game,player,kind)
	if slot<0:
		printerr("FAIL: ordinary procedural actor unavailable ",kind)
		return false
	game.encounter.despawn(-1)
	for other in game.encounter.scout_count():
		if other!=slot: game.encounter.despawn(other)
	var scout:Dictionary=game.encounter.scout(slot)
	scout.engaged=true
	# The visual fixture deliberately does not own a persistent Garden slot.
	# Make that context explicit instead of presenting it as ordinary play.
	game.status="Isolated visual fixture · no persistent save."
	var name: String="blightbell" if kind==6 else "hookthief"
	if not await capture(game,name+"-rest"):
		return false
	for _i in 240:
		if kind==16:
			var at:=near(game,scout.pos,.75)
			if at.is_finite():player.pos=at
		step(game)
		if int(scout.windup)>0:break
	if not scout.get("attack",{}).has("framework_release"):
		printerr("FAIL: scripted cast unavailable ",kind)
		return false
	var due:int=scout.windup
	advance_to(game,Clock.now()+int((due-Clock.now())*.55))
	if not await capture(game,name+"-warning"):
		return false
	advance_to(game,due)
	advance_to(game,due+350)
	game.Bosses.tick_hazards(game,Clock.now())
	if not await capture(game,name+"-release"):
		return false
	if kind==16:
		advance_to(game,int(scout.ready))
		var at:Vector3=scout.pos
		game.wild_item_drops.assign([{"id":"render-cargo","owner":1,"stack":{"item":game.Items.part_id(game.Parts.monster_part(0)),"quantity":2},"position":[at.x,0,at.z]}])
		for _i in 240:
			step(game)
			if scout.get("attack",{}).get("mode","")=="trophy_grab":break
		if scout.get("attack",{}).get("mode","")!="trophy_grab":
			printerr("FAIL: rendered trophy grab unavailable")
			return false
		advance_to(game,int(scout.windup)-200)
		if not await capture(game,name+"-grab"):
			return false
		advance_to(game,int(scout.windup))
		if scout.get("stolen",[]).is_empty() or not await capture(game,name+"-carry"):
			printerr("FAIL: rendered cargo unavailable")
			return false
		# The default legacy visual fixture has no writable ordinary save;
		# accepted HP contact is tested in the fresh title-based capture.
		if OS.get_environment("MYSTICAL_BOTANICAL_HOOKTHIEF")!="1":return true
		var blockade:=Cutoff.lane(game,scout)
		if blockade.is_empty():return false
		player.pos=blockade.point
		player[preload("res://player_hit_conditions.gd").STATE]=player[preload("res://player_hit_conditions.gd").STATE].clear_grace()
		if not Escape.cut_off(game,scout) or not Cutoff.lock_rake(scout,step.bind(game)):
			printerr("FAIL: real carrying rake unavailable")
			return false
		var sector:Dictionary=scout.attack.framework_release.sector
		var from:=Vector3(sector.from.x,0,sector.from.y)
		var forward:=Vector3(sector.facing.x,0,sector.facing.y)
		player.pos=from+forward*.55
		due=int(scout.windup)
		advance_to(game,Clock.now()+int((due-Clock.now())*.6))
		if not await capture(game,name+"-carrier-warning"):return false
		var hp:float=Vitals.current_hp(player)
		advance_to(game,due+90)
		if Vitals.current_hp(player)>=hp or scout.get("stolen",[]).is_empty():
			printerr("FAIL: rendered carrier contact did not commit: hp ",hp," -> ",Vitals.current_hp(player),"; ",game.status)
			return false
		if not await capture(game,name+"-carrier-release"):return false
		advance_to(game,due+600)
		if not await capture(game,name+"-carrier-recovery"):return false
	return true
