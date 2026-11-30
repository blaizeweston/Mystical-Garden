extends "res://tests/garden_layout_persistence.gd"
## Capture into an isolated profile under this checkout's .godot/heart-verification.
var output_dir: String
func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output_dir.path_join(label+".png"))==OK,"write "+label)

func run() -> void:
	var disposable:=ProjectSettings.globalize_path("res://.godot/heart-verification").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().simplify_path().begins_with(disposable):
		quit(2);return
	output_dir=OS.get_user_data_dir().path_join("heart-review")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var game:=await world(true,false)
	if game==null:quit(3);return
	var stage=game.stage
	var garden=stage.experimental_garden
	var view=game.get_node("GardenInteractions/GrowthScenes")
	game._process(.016)
	view.set_process(false)
	stage.focus(Vector3.ZERO,false,5)
	await shot("01-dormant")
	game.act(1,false)
	game._process(.016)
	var pending: Array=preload("res://garden_growth_service.gd").projection(game,1).get("pending",[])
	if pending.is_empty():printerr("Opening did not commit");quit(4);return
	view.begin(pending[0])
	for t in [.42,1.88,3.22,4.72,6.45,8.45]:
		view.animate(t)
		stage.focus(Vector3.ZERO,false,5)
		await shot("opening-%03d"%roundi(t*10))
	view.finish(true)
	for layer in game.get_children():
		if layer is CanvasLayer: layer.hide()
	stage.focus(Vector3.ZERO,false,6)
	for age in range(1,8):
		# Ordinary milestones are separated by play. Let the next-stage preload settle
		# before measuring the milestone, and report the actual readiness separately.
		var deadline:=Time.get_ticks_msec()+1500
		while age>1 and garden.heart._prepared_stage!=age and Time.get_ticks_msec()<deadline:
			await process_frame
		var ready: bool=garden.heart._prepared_stage==age
		var start:=Time.get_ticks_usec()
		garden.show_heart_stage(age,false)
		var loaded:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		print("STAGE_SWITCH ",garden.heart.ASSETS[age]," prepared=",ready," setup_ms=",(loaded-start)/1000.," through_draw_ms=",(Time.get_ticks_usec()-start)/1000.)
		stage.focus(Vector3.ZERO,false,5)
		await shot("%02d-"%(age+1)+garden.heart.ASSETS[age])
	var original: Transform3D=stage.camera.transform
	var original_size: float=stage.camera.size
	for age in [5,6,7]:
		garden.show_heart_stage(age,false)
		stage.camera.position=Vector3(0,48,.01);stage.camera.look_at(Vector3.ZERO,Vector3.FORWARD);stage.camera.size=36.
		await shot("top-"+garden.heart.ASSETS[age])
	stage.camera.transform=original
	stage.camera.size=original_size
	var times: Array[float]=[]
	for opacity in [1.,.45,0.]:
		game.app_settings.values.heart_opacity=1.
		game.app_settings.values.canopy_opacity=opacity
		garden._apply_ambient()
		await shot("canopy-%03d"%roundi(opacity*100))
		times.clear()
		for i in 50:
			var start:=Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec()-start)/1000.)
		times.sort()
		print("FRAME_MS canopy=",opacity," median=",times[25]," p95=",times[47]," max=",times[-1])
	game.app_settings.values.heart_opacity=0.
	game.app_settings.values.canopy_opacity=1.
	garden._apply_ambient()
	await shot("trunk-hidden")
	game.app_settings.values.heart_opacity=1.
	garden._apply_ambient()
	var expanded:=0
	game.players[1].pos=Vector3(0,0,1.5)
	for id in game.HeartCatalog.DEFINITIONS:
		if id.id!="heart":game.progress.heart.complete(game.progress,id.id)
	garden.sync_inventory()
	garden.funds.energy=1500
	for i in 5:
		garden.open_development()
		if garden.plans.is_empty():break
		if not garden.expand(garden.plans.keys()[0]):break
		expanded+=1
		if expanded==1 and garden.reveal!=null:
			garden.reveal.pause()
			garden.development_dialog.hide()
			garden.heart.set_opacity(1.,0.)
			var path: PackedVector3Array=garden.expansion_route(expanded)
			var center: Vector3=(path[0]+path[-1])*.5
			stage.camera.position=center+Vector3(3.3,14,14)
			stage.camera.look_at(center,Vector3.UP)
			stage.camera.size=maxf(14.,path[0].distance_to(path[-1])*1.35)
			for mark in ["emerging","extending","settled"]:
				var fraction: float=.12 if mark=="emerging" else .33 if mark=="extending" else .55
				garden.reveal.custom_step(garden.RECLAIM_SECONDS*fraction)
				await shot("frontier-"+mark)
			stage.focus(Vector3.ZERO,false,6)
		if garden.reveal!=null:garden.reveal.custom_step(10.)
	garden.development_dialog.hide()
	var added:=0
	for id in game.progress.structures.instances.keys():
		var e: Dictionary=game.progress.structures.instances[id]
		if e.placed:continue
		var at:=Placement.find(garden.construction,e.kind,Vector2.from_angle(float(id))*7.,0.,Vector2(0,1.5))
		if at.is_finite() and garden.place(e.kind,at,0.,id):added+=1
		else:print("review placement ",e.kind," ",at," ",game.status)
	print("REVIEW placed extra structures=",added)
	stage.update_plots(game.progress.plots)
	garden.show_heart_stage(game.progress.heart.phase(game.progress),false)
	for opacity in [1.,.45,0.]:
		game.app_settings.values.canopy_opacity=opacity
		garden._apply_ambient()
		await shot("developed-%03d"%roundi(opacity*100))
	game.app_settings.values.canopy_opacity=1.;garden._apply_ambient()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	for i in 15:await RenderingServer.frame_post_draw
	times.clear()
	for i in 120:
		var start:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		times.append((Time.get_ticks_usec()-start)/1000.)
	times.sort()
	print("UNCAPPED developed ms median=",times[60]," p95=",times[113]," max=",times[-1])
	stage.camera.position=Vector3(0,48,.01);stage.camera.look_at(Vector3.ZERO,Vector3.FORWARD);stage.camera.size=47.
	await shot("worldheart-top")
	check(expanded==5 and added>0,"developed Garden has five frontiers and placed structures")
	print("CAPTURE complete, frontier purchases represented=",expanded," directory=",output_dir)
	game.free()
	quit(1 if failed else 0)
