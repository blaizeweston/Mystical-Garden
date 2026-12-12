extends SceneTree
func _initialize(): call_deferred("run")
func run():
	const Seeds = preload("res://seed_catalog.gd")
	const Models = preload("res://plant_growth_models.gd")
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(256,256)
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world:=Node3D.new()
	viewport.add_child(world)
	var camera:=Camera3D.new()
	world.add_child(camera)
	camera.position=Vector3(1.2,1.7,2.6)
	camera.look_at(Vector3.ZERO)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var env:=WorldEnvironment.new()
	world.add_child(env)
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(0,0,0,0)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c7d7c3")
	env.environment.ambient_light_energy=0.8
	var sun:=DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees=Vector3(-38,-30,0)
	sun.light_color=Color("#fff0ce")
	sun.light_energy=1.2
	for species in Seeds.DEFINITIONS:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(str(species.id)): continue
		var crop := Models.build(species.id,3,false)
		world.add_child(crop)
		# Fit the projected silhouette, including long fronds and off-axis flowers.
		var body: MeshInstance3D = crop.get_node("Botanical")
		var vertices: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var view := camera.basis.inverse()
		var bounds := AABB(view * vertices[0], Vector3.ZERO)
		for vertex in vertices:
			bounds = bounds.expand(view * vertex)
		camera.position = camera.basis * (bounds.get_center() + Vector3.BACK * 3.0)
		camera.size = maxf(bounds.size.x, bounds.size.y) * 1.14
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		var path: String="res://assets/ui/seeds/"+species.id+".png"
		var result:=viewport.get_texture().get_image().save_png(path)
		if result!=OK: printerr("Portrait failed: ",path);quit(1);return
		crop.free()
	print("PASS: selected transparent species portraits rendered")
	quit()
