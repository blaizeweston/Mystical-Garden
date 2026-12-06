extends "res://tests/support/botanical_render.gd"
## Matched ordinary camera renders and bounded practice benchmark. The same
## script runs against the unchanged stand-in and candidate.
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Conditions=preload("res://player_hit_conditions.gd")

func run()->void:
	output=OS.get_environment("MYSTICAL_BOTANICAL_CAPTURE_ROOT")
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/") or not DirAccess.dir_exists_absolute(output) or DisplayServer.get_name()=="headless":
		printerr("FAIL: isolated actual render root required");quit(1);return
	root.size=Vector2i(1100,720)
	var ok:=await render_hookthief_ordinary(0) if OS.get_environment("MYSTICAL_BRAMBLE_ORDINARY")=="1" else await render_practice_previews()
	Clock.end_stepped()
	if ok:print("PASS: rendered Brambleknot ordinary or authorized practice motion")
	else:printerr("FAIL: Brambleknot render did not complete")
	quit(0 if ok else 1)

func render_kit(game:Node,player:Dictionary,_kind:int)->bool:
	Clock.begin_stepped(20000)
	var slot:=Roll.generate(game,player)
	if slot<0:return false
	return await roll_sequence(game,slot,player,"ordinary")

func render_practice_kit(arena:Node,_kind:int)->bool:
	if OS.get_environment("MYSTICAL_BRAMBLE_MAT_ONLY")=="1":return await render_mat_lab(arena)
	var player:Dictionary=arena.players[1]
	player.pos=Vector3.ZERO;player.facing=Vector3.BACK
	if not arena.spawn_selection("Enemy",0,1,"Single",false).is_empty():return false
	arena.set_control("movement",true);arena.set_control("attacks",true)
	Clock.begin_stepped(20000)
	if not await roll_sequence(arena,0,player,"practice"):return false
	Clock.end_stepped()
	for cap in [120,0]:
		Clock.begin_stepped(40000)
		arena.clear_enemies();arena.reset_statistics();arena.restore_health()
		player.pos=Vector3.ZERO;player.facing=Vector3.BACK
		if not arena.spawn_selection("Enemy",0,6,"Ring",false).is_empty():return false
		arena.set_control("invincible",true)
		arena.set_control("movement",true);arena.set_control("attacks",true)
		Engine.max_fps=cap;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		arena.status="Six real Brambleknots · active practice, no permanent outcomes."
		if not await measure(arena,cap):return false
		Clock.end_stepped()
	if OS.get_environment("MYSTICAL_BRAMBLE_LAB")=="1":
		# A real later-depth elite, using the same mesh and existing
		# encounter scaling, is separate from the proposed mat study.
		var session:Node=arena.session
		session.encounter_depth=3;session.rebuild()
		for _i in 4:await process_frame
		arena=session.combat
		arena.set_process(false);arena.set_physics_process(false)
		if arena.workbench.opened:arena.workbench.toggle()
		player=arena.players[1]
		if not arena.spawn_selection("Elite",0,1,"Single",false).is_empty():return false
		arena.set_control("invincible",false);arena.set_control("movement",true);arena.set_control("attacks",true)
		Clock.begin_stepped(60000)
		if not await roll_sequence(arena,-1,player,"elite"):return false
		Clock.end_stepped()
		return await render_mat_lab(arena,true)
	return true

func render_mat_lab(arena:Node,include_brake:=false)->bool:
	var wb:Control=arena.workbench
	if not wb.opened:wb.toggle()
	wb.tabs.current_tab=wb.tabs.get_tab_idx_from_control(wb.pages["Enemy Presentation"].get_parent())
	var lab:Control=wb.enemy_presentation
	for _i in 4:await process_frame
	var helper=preload("res://tests/support/enemy_presentation_case.gd")
	if not helper.select(lab.enemy,"brambleknot") or not helper.select(lab.action,"mat"):return false
	for camera in [0,1]:
		lab.camera_choice.select(camera);lab.camera_choice.item_selected.emit(camera)
		for i in 73:
			lab.seek(float(i)*lab.panels[0].fixture.duration("mat")/72.)
			if not await capture(arena,"mat-%d-%02d"%[camera,i],1):return false
	if include_brake:
		if not helper.select(lab.action,"large_roll"):return false
		lab.seek(2.0)
		if not await capture(arena,"large-brake",3):return false
	return true

func roll_sequence(game:Node,slot:int,player:Dictionary,prefix:String)->bool:
	var scout:Dictionary=game.encounter.scout(slot) if slot>=0 else game.encounter.leader_tactics()
	player.pos=Roll.position_at(game,scout.pos)
	if not Vector3(player.pos).is_finite():return false
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	scout.engaged=true
	game.status="Brambleknot · tighten, overshoot, hook brake, reverse."
	if not await capture(game,prefix+"-rest",8):return false
	if slot>=0:
		if not Roll.lock(game,slot):return false
	else:
		for _i in 420:
			Roll.step(game)
			if int(scout.windup)>0:break
		if int(scout.windup)<=0 or scout.get("attack",{}).get("framework_release",{}).get("ability","")!=Roll.MOVE:return false
	var from:Vector3=scout.attack.from
	var to:Vector3=scout.attack.to
	var dir:Vector3=(to-from).normalized()
	var side:=Vector3(-dir.z,0,dir.x)
	var due:int=scout.windup
	var start:=Clock.now()
	var dodge:=Vector3.INF
	for sign_dir in [1.,-1.]:
		var check_point:=from+dir*1.8+side*float(sign_dir)*1.45
		if game.battlefield.can_spawn(check_point):dodge=check_point;break
	if not dodge.is_finite():return false
	for frame in 10:
		Roll.advance(game,roundi(lerpf(float(start),float(due-18),float(frame)/9.)))
		if not await capture(game,prefix+"-load-%02d"%frame,2):return false
	player.pos=dodge
	var hp:=Vitals.current_hp(player)
	Roll.advance(game,due)
	for frame in 9:
		Roll.advance(game,due+frame*75)
		if not await capture(game,prefix+"-travel-%02d"%frame,2):return false
	if not Roll.brake(game,scout) or not scout.pos.is_equal_approx(to) or Vitals.current_hp(player)!=hp:
		printerr("FAIL: sidestepped locked pass did not end at the unchanged endpoint");return false
	var stop:=Clock.now()
	var brake_ticks:int=Roll.motion(scout).brake_left
	for frame in 17:
		Roll.advance(game,stop+roundi((brake_ticks-2)*1000./60.*float(frame)/16.))
		if not scout.pos.is_equal_approx(to) or not await capture(game,prefix+"-brake-%02d"%frame,2):return false
	print("REAL_ROLL ",prefix," from=",from," to=",to," hp=",hp," brake_ticks=",brake_ticks)
	return true

func measure(arena:Node,cap:int)->bool:
	var times:Array[float]=[]
	var max_draws:=0
	var max_primitives:=0
	var hits:=0
	var last:=Time.get_ticks_usec()
	for i in 300:
		Roll.step(arena);arena._process(1./60.)
		await process_frame
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>=60:
			times.append(float(now-last)*.001)
			max_draws=maxi(max_draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			max_primitives=maxi(max_primitives,int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			for slot in arena.encounter.scout_count():
				if not Roll.motion(arena.encounter.scout(slot)).is_empty():hits+=1
		last=now
	times.sort()
	print("BENCH six cap=",cap," frames=",times.size()," p50_ms=",times[119]," p95_ms=",times[227]," p99_ms=",times[237]," max_ms=",times.back()," max_draws=",max_draws," max_primitives=",max_primitives," active_roll_actor_frames=",hits)
	if hits<=0:return false
	return await capture(arena,"six-%d"%cap,2)
