extends SceneTree
## Look Lab: discovery of author-owned lighting and shader styles, the
## wandering cast, independent lighting/shader selection, bundled lighting,
## live shader settings, and that nothing touches shared materials or saves.
const Catalog=preload("res://developer_arena/look_lab/look_style_catalog.gd")
const Lighting=preload("res://developer_arena/look_lab/lighting_style.gd")
const ShaderStyle=preload("res://developer_arena/look_lab/shader_style.gd")
const Cast=preload("res://developer_arena/look_lab/look_lab_cast.gd")
const LAB_SCENE:="res://developer_arena/look_lab/look_lab.tscn"
const LIGHTING_EXAMPLES:=["res://developer_arena/look_styles/collaborator/moonlight.tres","res://developer_arena/look_styles/collaborator/dusk.tres"]
const SHADER_EXAMPLES:=["res://developer_arena/look_styles/collaborator/rim_glow.tres","res://developer_arena/look_styles/collaborator/painted_dusk.tres"]
const MOON:="collaborator:moonlight"
const RIM:="collaborator:rim_glow"
const PAINTED:="collaborator:painted_dusk"
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,text:String)->bool:
	if ok:print("PASS ",text)
	else:failures+=1;printerr("FAIL Look Lab: ",text)
	return ok

func run()->void:
	var profile:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(profile) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="look_lab":
		printerr("FAIL disposable fixture profile required");quit(1);return
	check_catalog()
	check_discovery()
	check_determinism()
	await check_scene()
	check(not DirAccess.dir_exists_absolute("user://saves") and not FileAccess.file_exists("user://garden.cfg"),"the lab never creates saves")
	if failures==0:print("PASS: Look Lab discovery, wandering cast, separate lighting and shaders, live shader settings")
	quit(1 if failures else 0)

func check_catalog()->void:
	for path in LIGHTING_EXAMPLES:check(load(path) is Lighting and load(path).issue("collaborator").is_empty(),"example lighting is valid: "+path.get_file())
	for path in SHADER_EXAMPLES:check(load(path) is ShaderStyle and load(path).issue("collaborator").is_empty(),"example shader is valid: "+path.get_file())
	var catalog:=Catalog.new();catalog.refresh()
	check(catalog.lighting.has(MOON) and catalog.lighting.has("collaborator:dusk") and catalog.shaders.has(RIM) and catalog.shaders.has(PAINTED) and catalog.issues.is_empty(),"lighting and shader styles are discovered into separate lists")
	var lights:=catalog.lighting_choices().map(func(item):return item.id)
	check(lights[0]==Catalog.GARDEN and lights[1]==Catalog.WILDS and not lights.has(Catalog.FROM_SHADER),"Production lighting comes first")
	check(catalog.lighting_choices(catalog.shaders[PAINTED].lighting).map(func(item):return item.id).has(Catalog.FROM_SHADER),"a shader's own lighting is offered only with that shader")
	check(catalog.shader_choices()[0].id==Catalog.NO_SHADER,"no shader is the first shader choice")
	var garden:=Catalog.production(false);var wilds:=Catalog.production(true)
	check(garden.issue("production").is_empty() and wilds.issue("production").is_empty() and garden.environment!=Catalog.production(false).environment,"production lighting is valid and owns a fresh environment")
	check(is_equal_approx(garden.sun_energy,1.05) and is_equal_approx(wilds.sun_energy,1.35) and wilds.fill_enabled and not garden.fill_enabled,"Garden and Wilds sun and fill follow stage.gd")

func save_style(style:Resource,folder:String,author:String,file:String)->Error:
	return ResourceSaver.save(style,folder+author+"/"+file)

func make(script:Script,author:String,id:String,label:String)->Resource:
	var style:Resource=script.new();style.author_namespace=author;style.stable_id=id;style.display_name=label
	return style

func check_discovery()->void:
	var folder:="user://release-fixtures/look-discovery/"
	for author in ["owner","collaborator","production"]:DirAccess.make_dir_recursive_absolute(folder+author)
	var saved:=[save_style(make(Lighting,"owner","dusk","Dusk"),folder,"owner","dusk_light.tres"),save_style(make(ShaderStyle,"owner","dusk","Dusk"),folder,"owner","dusk_shader.tres"),
		save_style(make(Lighting,"collaborator","dusk","Dusk"),folder,"collaborator","dusk.tres"),save_style(make(Lighting,"collaborator","stray","Stray"),folder,"owner","stray.tres"),
		save_style(make(Lighting,"production","garden","Clash"),folder,"production","garden.tres"),save_style(Resource.new(),folder,"owner","plain.tres")]
	check(saved.all(func(result):return result==OK),"styles written to disposable storage")
	var catalog:=Catalog.new();catalog.refresh(folder)
	check(catalog.lighting.size()==2 and catalog.lighting.has("owner:dusk") and catalog.lighting.has("collaborator:dusk") and catalog.shaders.size()==1 and catalog.shaders.has("owner:dusk"),"each author folder adds lighting and shaders independently, by resource type")
	check(catalog.issues.size()==3,"a style in another author's folder, a production clash and a non-style resource are skipped and reported")
	var labels:=catalog.lighting_choices().map(func(item):return item.label)
	check(labels.has("Dusk · owner") and labels.has("Dusk · collaborator"),"duplicate display names show their author")
	var bad:ShaderStyle=make(ShaderStyle,"owner","bad","Bad");bad.post_shader=load("res://developer_arena/look_styles/collaborator/rim_light.gdshader")
	check(not bad.issue("owner").is_empty(),"a spatial shader is refused as a post-process")
	var wrong:ShaderStyle=make(ShaderStyle,"owner","wrong","Wrong");wrong.lighting=make(ShaderStyle,"owner","x","X")
	check(not wrong.issue("owner").is_empty(),"a shader's own lighting must be a lighting style")

func check_determinism()->void:
	var a:=Cast.new();var b:=Cast.new();root.add_child(a);root.add_child(b)
	for i in 600:a.step(1./60.);b.step(1./60.)
	check(a.bloom.model.position==b.bloom.model.position and a.traveller.model.position==b.traveller.model.position and a.casts_started==b.casts_started,"the cast replays identically from its seed")
	a.free();b.free()

func selected(choice:OptionButton)->String:
	return str(choice.get_item_metadata(choice.selected))

func check_scene()->void:
	var lab:Node3D=load(LAB_SCENE).instantiate();root.add_child(lab)
	await process_frame
	var cast:Node3D=lab.cast
	check(cast.props.size()==4 and cast.walkers.size()==2 and cast.bloom.rig.skeleton.get_bone_count()==47,"Nightbloom, a traveller, two stand-ins and four props are present")
	var bloom_start:Vector3=cast.bloom.model.position;var traveller_start:Vector3=cast.traveller.model.position
	var flight_drawn:=false;var burst_drawn:=false;var inside:=true
	for i in 1500:
		cast.step(1./60.)
		if cast.bloom.casting:
			var age:float=cast.time-cast.bloom.cast_at
			if age>cast.CAST and age<cast.CAST+cast.FLIGHT and cast.bloom.receipt.ribbon.get_surface_count()>0:flight_drawn=true
			if age>cast.CAST+cast.FLIGHT and age<cast.CAST+cast.FLIGHT+cast.BURST and cast.bloom.receipt.motes.visible_instance_count>0:burst_drawn=true
		for unit in cast.units():inside=inside and absf(unit.position.x)<=cast.ARENA+.01 and absf(unit.position.z)<=cast.ARENA+.01
	check(cast.casts_started>=2 and flight_drawn and burst_drawn,"Nightbloom casts at random with charge, flight and landing burst")
	check(cast.bloom.model.position.distance_to(bloom_start)>.5 and cast.traveller.model.position.distance_to(traveller_start)>.5 and inside,"units wander inside the arena")
	var surfaces:Array=cast.surfaces()
	var materials:=surfaces.map(func(node):return node.material_override)
	check(surfaces.size()>6 and not surfaces.any(func(node):return cast.bloom.receipt.is_ancestor_of(node) or cast.bloom.rig.fx.is_ancestor_of(node) or node==cast.bloom.mark),"overlays reach units and props but not spell effects")
	check(not lab.settings_panel.visible and selected(lab.shader_choice)==Catalog.NO_SHADER and selected(lab.lighting_choice)==Catalog.GARDEN,"opens on the game look with no shader settings")

	# A shader without its own lighting keeps the current lighting.
	var rim_style:ShaderStyle=lab.catalog.shaders[RIM]
	lab.select_shader(RIM)
	var overlay:ShaderMaterial=lab.active.overlay
	check(overlay!=rim_style.unit_overlay and overlay.shader==rim_style.unit_overlay.shader and surfaces.all(func(node):return node.material_overlay==overlay) and surfaces.map(func(node):return node.material_override)==materials,"the shader draws a private overlay copy without replacing unit materials")
	check(selected(lab.lighting_choice)==Catalog.GARDEN and is_equal_approx(lab.sun.light_energy,1.05),"a shader without lighting keeps the chosen lighting")
	check(lab.settings_panel.visible and lab.settings.controls.has_all(["Unit overlay/rim_color","Unit overlay/rim_power","Unit overlay/rim_strength"]),"settings panel lists the overlay shader's uniforms")
	var slider:HSlider=lab.settings.controls["Unit overlay/rim_strength"].get_child(0)
	slider.value=1.5
	check(is_equal_approx(overlay.get_shader_parameter("rim_strength"),1.5) and is_equal_approx(rim_style.unit_overlay.get_shader_parameter("rim_strength"),.45),"a live setting changes the lab copy, not the style file")
	lab.select_lighting(MOON)
	check(is_equal_approx(lab.sun.light_energy,.55) and lab.atmosphere.environment.glow_enabled and lab.fill.visible and lab.atmosphere.environment!=lab.catalog.lighting[MOON].environment,"lighting changes independently: environment copy, sun and fill")
	check(lab.active.overlay==overlay and is_equal_approx(overlay.get_shader_parameter("rim_strength"),1.5),"shader settings survive a lighting change")
	check(lab.copy_shader_settings().contains("shader_parameter/rim_strength = 1.5"),"current settings copy as .tres lines")
	lab.set_comparing(true)
	check(surfaces.all(func(node):return node.material_overlay==null) and is_equal_approx(lab.sun.light_energy,1.05),"holding Tab shows the game look")
	lab.set_comparing(false)
	check(surfaces.all(func(node):return node.material_overlay==overlay) and is_equal_approx(lab.sun.light_energy,.55),"releasing Tab restores the tweaked shader and lighting")
	lab.reset_shader_settings()
	check(is_equal_approx(lab.active.overlay.get_shader_parameter("rim_strength"),.45),"reset restores the style file's values")

	# A shader with its own lighting selects it, and it can still be swapped.
	lab.select_shader(PAINTED)
	check(lab.lighting_id==Catalog.FROM_SHADER and selected(lab.lighting_choice)==Catalog.FROM_SHADER and is_equal_approx(lab.sun.light_energy,1.4),"a shader's own lighting is selected with it")
	check(lab.post.visible and lab.post.material.shader==lab.catalog.shaders[PAINTED].post_shader and is_equal_approx(lab.post.material.get_shader_parameter("levels"),8.) and surfaces.all(func(node):return node.material_overlay==null),"post-process and its parameters apply; the previous overlay clears")
	check(lab.settings.controls.has_all(["Post-process/levels","Post-process/enable_banding","Post-process/shadow_tint","Post-process/vignette"]) and not lab.settings.controls.has("Post-process/screen_texture"),"post-process settings include ranged, toggle and colour uniforms, not the screen texture")
	check(is_equal_approx(float(cast.bloom.rig.fx.particle_style.get("density",1.)),.55),"a shader can choose an enemy spell style")
	lab.select_lighting(MOON)
	check(lab.post.visible and is_equal_approx(lab.sun.light_energy,.55),"a shader with its own lighting can be viewed under other lighting")
	lab.select_shader(RIM);lab.select_shader(PAINTED);lab.select_shader(RIM)
	check(lab.lighting_id==MOON and selected(lab.lighting_choice)==MOON,"leaving a shader's own lighting returns to the last hand-picked lighting")
	lab.select_shader(Catalog.NO_SHADER);lab.select_lighting(Catalog.GARDEN)
	check(not lab.post.visible and not lab.settings_panel.visible and is_equal_approx(lab.sun.light_energy,1.05) and not lab.fill.visible and cast.bloom.rig.fx.particle_style.is_empty() and surfaces.all(func(node):return node.material_overlay==null),"no shader and Production · Garden restore the game look")
	lab.queue_free()
	for i in 3:await process_frame
