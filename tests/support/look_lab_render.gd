extends SceneTree
## Manual visual evidence for the Look Lab. Run outside headless mode with
## APPDATA inside this worktree's .godot/vd/ and an existing capture folder in
## MYSTICAL_LOOK_LAB_CAPTURE_ROOT. Captures each lighting with no shader,
## each shader under its default and another lighting, live tweaks, pixel art
## under production lighting and the finest ASCII characters.
const LAB_SCENE:="res://developer_arena/look_lab/look_lab.tscn"
var output:=""

func _initialize()->void:call_deferred("run")

func run()->void:
	output=OS.get_environment("MYSTICAL_LOOK_LAB_CAPTURE_ROOT")
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/") or not DirAccess.dir_exists_absolute(output) or DisplayServer.get_name()=="headless":
		printerr("FAIL: windowed renderer, disposable profile and capture folder required");quit(1);return
	root.size=Vector2i(1100,720)
	var lab:Node3D=load(LAB_SCENE).instantiate();root.add_child(lab);current_scene=lab
	lab.paused=true
	var cast:Node3D=lab.cast
	# The seeded cast's second cast, mid-flight.
	while not (cast.casts_started==2 and cast.bloom.casting and cast.time-cast.bloom.cast_at>=cast.CAST+cast.FLIGHT*.55):cast.step(1./60.)
	var ok:=true
	var shots:Array=[]
	for item in lab.catalog.lighting_choices():shots.append(["production:none",item.id,0,""])
	for item in lab.catalog.shaders:
		shots.append([item,"",0,""]);shots.append([item,"",1,""]);shots.append([item,"collaborator:moonlight",0,""])
	shots.append(["collaborator:rim_glow","collaborator:moonlight",1,"Unit overlay/rim_strength",1.6])
	shots.append(["collaborator:pixel_art","production:garden",0,""])
	shots.append(["collaborator:ascii","",1,"Post-process/character_scale",1])
	for shot in shots:
		lab.select_shader(shot[0])
		if not str(shot[1]).is_empty():lab.select_lighting(shot[1])
		elif lab.shader.lighting==null:lab.select_lighting("production:garden")
		if not str(shot[3]).is_empty():
			var control:Control=lab.settings.controls[shot[3]]
			(control if control is Range else control.get_child(0)).value=shot[4]
		lab.camera_choice.select(shot[2]);lab._frame_camera();cast._step_bloom(0.)
		for i in 4:
			await process_frame
			await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var name:="%s__%s__%s%s.png"%[str(shot[0]).replace(":","-"),lab.lighting_id.replace(":","-"),["gameplay","close"][shot[2]],"__tweaked" if not str(shot[3]).is_empty() else ""]
		ok=ok and image!=null and not image.is_empty() and image.save_png(output.path_join(name))==OK
	print("LOOK_LAB_RENDER: shots=%d casts=%d issues=%d"%[shots.size(),cast.casts_started,lab.catalog.issues.size()])
	lab.queue_free()
	for i in 4:await process_frame
	if ok:print("PASS: rendered lighting and shader combinations")
	quit(0 if ok else 1)
