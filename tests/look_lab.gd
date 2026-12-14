extends SceneTree
## Look Lab: discovery of author-owned lighting and shader styles, the
## wandering cast, independent lighting/shader selection, bundled lighting,
## live shader settings, and that nothing touches shared materials or saves.
const Catalog=preload("res://developer_arena/look_lab/look_style_catalog.gd")
const Lighting=preload("res://developer_arena/look_lab/lighting_style.gd")
const ShaderStyle=preload("res://developer_arena/look_lab/shader_style.gd")
const Cast=preload("res://developer_arena/look_lab/look_lab_cast.gd")
const Eyes=preload("res://developer_arena/look_lab/look_lab_eyes.gd")
const Presets=preload("res://developer_arena/look_lab/look_lab_presets.gd")
const Scenery=preload("res://developer_arena/look_lab/look_lab_scenery.gd")
const LAB_SCENE:="res://developer_arena/look_lab/look_lab.tscn"
const EXAMPLE_PRESET:="res://developer_arena/look_presets/gloomy_thunderstorm.json"
const LIGHTING_EXAMPLES:=["res://developer_arena/look_styles/collaborator/moonlight.tres","res://developer_arena/look_styles/collaborator/dusk.tres","res://developer_arena/look_styles/collaborator/pixel_sun.tres","res://developer_arena/look_styles/collaborator/stage_contrast.tres","res://developer_arena/look_styles/collaborator/cel_key.tres","res://developer_arena/look_styles/collaborator/flat_8bit.tres","res://developer_arena/look_styles/collaborator/golden_16bit.tres","res://developer_arena/look_styles/collaborator/sketchbook.tres","res://developer_arena/look_styles/collaborator/minimal_daylight.tres","res://developer_arena/look_styles/collaborator/cinematic.tres","res://developer_arena/look_styles/collaborator/sunlit_haze.tres","res://developer_arena/look_styles/collaborator/gloom.tres","res://developer_arena/look_styles/collaborator/miniature_daylight.tres"]
const SHADER_EXAMPLES:=["res://developer_arena/look_styles/collaborator/rim_glow.tres","res://developer_arena/look_styles/collaborator/painted_dusk.tres","res://developer_arena/look_styles/collaborator/pixel_art.tres","res://developer_arena/look_styles/collaborator/ascii.tres","res://developer_arena/look_styles/collaborator/cel_shaded.tres","res://developer_arena/look_styles/collaborator/retro_8bit.tres","res://developer_arena/look_styles/collaborator/retro_16bit.tres","res://developer_arena/look_styles/collaborator/drawn_artwork.tres","res://developer_arena/look_styles/collaborator/minimalist.tres","res://developer_arena/look_styles/collaborator/heavy_post.tres","res://developer_arena/look_styles/collaborator/soft_burn.tres","res://developer_arena/look_styles/collaborator/gloomy.tres","res://developer_arena/look_styles/collaborator/tilt_shift.tres"]
const ASCII:="collaborator:ascii"
const CEL:="collaborator:cel_shaded"
const RETRO_8:="collaborator:retro_8bit"
const RETRO_16:="collaborator:retro_16bit"
const MOON:="collaborator:moonlight"
const DRAWN:="collaborator:drawn_artwork"
const MINIMAL:="collaborator:minimalist"
const HEAVY:="collaborator:heavy_post"
const SOFT_BURN:="collaborator:soft_burn"
const GLOOMY:="collaborator:gloomy"
const TILT_SHIFT:="collaborator:tilt_shift"
const RIM:="collaborator:rim_glow"
const PAINTED:="collaborator:painted_dusk"
const PIXEL:="collaborator:pixel_art"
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
	check(catalog.lighting.has(MOON) and catalog.lighting.has("collaborator:dusk") and catalog.lighting.has("collaborator:pixel_sun") and catalog.shaders.has(RIM) and catalog.shaders.has(PAINTED) and catalog.shaders.has(PIXEL) and catalog.issues.is_empty(),"lighting and shader styles are discovered into separate lists")
	var lights:=catalog.lighting_choices().map(func(item):return item.id)
	check(lights[0]==Catalog.GARDEN and lights[1]==Catalog.WILDS and not lights.has(Catalog.FROM_SHADER),"Production lighting comes first")
	check(catalog.lighting_choices(catalog.shaders[PAINTED].lighting).map(func(item):return item.id).has(Catalog.FROM_SHADER),"a shader's own lighting is offered only with that shader")
	check(catalog.shader_choices()[0].id==Catalog.NO_SHADER,"no shader is the first shader choice")
	var own_lighting:={ASCII:"stage_contrast",CEL:"cel_key",RETRO_8:"flat_8bit",RETRO_16:"golden_16bit",PIXEL:"pixel_sun",DRAWN:"sketchbook",MINIMAL:"minimal_daylight",HEAVY:"cinematic",SOFT_BURN:"sunlit_haze",GLOOMY:"gloom",TILT_SHIFT:"miniature_daylight"}
	check(own_lighting.keys().all(func(id):return catalog.shaders.has(id) and catalog.shaders[id].lighting!=null and catalog.shaders[id].lighting.stable_id==own_lighting[id] and catalog.lighting.has("collaborator:"+own_lighting[id])),"each new shader brings a lighting tuned for it, also listed on its own")
	check_ascii_glyphs(catalog.shaders.get(ASCII))
	var garden:=Catalog.production(false);var wilds:=Catalog.production(true)
	check(garden.issue("production").is_empty() and wilds.issue("production").is_empty() and garden.environment!=Catalog.production(false).environment,"production lighting is valid and owns a fresh environment")
	check(is_equal_approx(garden.sun_energy,1.05) and is_equal_approx(wilds.sun_energy,1.35) and wilds.fill_enabled and not garden.fill_enabled,"Garden and Wilds sun and fill follow stage.gd")

## The ASCII shader's glyph table covers all 128 codes: the 95 printable
## characters each have a distinct 3x5 shape, space and control codes are blank.
## Presets: save, list, load and paste shader settings in an isolated folder;
## partial, wrong and foreign presets are handled without guessing.
## The panels keep their size in screen pixels, scale on request and collapse.
func check_ui(lab:Node3D)->void:
	check(lab.ui_root.get_child_count()==2 and lab.panel.get_parent()==lab.ui_root and lab.settings_panel.get_parent()==lab.ui_root,"both panels live in the screen-sized UI root")
	check(is_equal_approx(lab.ui_root.scale.x,lab.ui_scale/lab.screen_factor) and lab.ui_root.size.is_equal_approx(lab.get_viewport().get_visible_rect().size*lab.screen_factor/lab.ui_scale) and lab.view_box.size.is_equal_approx(lab.get_viewport().get_visible_rect().size*lab.screen_factor),"the panels and the 3D view are sized in screen pixels")
	var before:float=lab.ui_scale
	lab.set_ui_scale(1.5)
	check(is_equal_approx(lab.ui_scale,1.5) and is_equal_approx(lab.ui_root.scale.x,1.5/lab.screen_factor),"UI size enlarges the panels")
	lab.set_ui_scale(9.)
	check(is_equal_approx(lab.ui_scale,2.5),"UI size has a limit")
	lab.set_ui_scale(before)
	lab.panel_toggle.button_pressed=false
	check(not lab.panel_scroll.visible and lab.panel_toggle.text.begins_with("[+]"),"the Look Lab panel collapses to its header")
	lab.panel_toggle.button_pressed=true
	lab.settings_toggle.button_pressed=false
	check(not lab.settings_scroll.visible and lab.settings_toggle.text.begins_with("[+]"),"the settings panel collapses to its header")
	lab.settings_toggle.button_pressed=true
	lab.notes_toggle.button_pressed=false
	check(not lab.notes.visible and lab.panel_scroll.visible,"the style notes collapse on their own")
	lab.notes_toggle.button_pressed=true
	check(lab.panel_scroll.visible and lab.settings_scroll.visible and lab.notes.visible,"everything opens again")

func check_presets(lab:Node3D)->void:
	var folder:="user://release-fixtures/look-presets/"
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):DirAccess.remove_absolute(folder+file)
	lab.preset_folder=folder;lab.refresh_presets()
	check(lab.preset_choice.item_count==1 and lab.preset_choice.is_item_disabled(0),"an empty preset folder lists no presets")
	var tilt_style:ShaderStyle=lab.catalog.shaders[TILT_SHIFT]
	lab.select_shader(TILT_SHIFT)
	lab.settings.controls["Scene pass/tilt"].get_child(0).value=55.
	var band:CheckBox=lab.settings.controls["Scene pass/show_focus_band"];band.button_pressed=true
	lab.settings.controls["Surfaces/roughness"].get_child(0).value=.3
	lab.select_lighting(MOON)
	var preset:Dictionary=lab.export_preset("Wide band test!")
	check(preset.format==Presets.FORMAT and preset.shader==TILT_SHIFT and preset.lighting==MOON and preset.name=="Wide band test!" and is_equal_approx(preset.settings.scene.tilt,55.) and preset.settings.scene.show_focus_band==true and preset.settings.has_all(["surface","scene","post"]),"a preset records the shader, lighting and every shown setting")
	check(not preset.settings.surface.has("material_albedo") and not preset.settings.scene.has("lab_pixel_size") and preset.settings.surface.texture_smoothing is float,"lab-filled uniforms stay out of presets")
	var path:String=lab.save_preset("Wide band test!")
	check(path==folder+"wide_band_test.json" and FileAccess.file_exists(path) and lab.preset_choice.get_item_metadata(lab.preset_choice.selected)==path,"Save preset writes a named JSON file and selects it in the list")
	var text:String=lab.preset_text("Wide band test!")
	check(Presets.parse(text).has("preset") and JSON.parse_string(FileAccess.get_file_as_string(path)).hash()==JSON.parse_string(text).hash(),"the file and Copy preset hold the same JSON text")
	lab.select_shader(GLOOMY);lab.select_lighting(Catalog.GARDEN)
	check(lab.load_selected_preset(),"Load preset reads the selected file")
	var scene_copy:ShaderMaterial=lab.scene_pass.material_override
	check(lab.shader_id==TILT_SHIFT and lab.lighting_id==MOON and is_equal_approx(scene_copy.get_shader_parameter("tilt"),55.) and scene_copy.get_shader_parameter("show_focus_band")==true,"loading restores the shader, lighting and settings")
	check(is_equal_approx(lab.settings.controls["Scene pass/tilt"].get_child(0).value,55.) and lab.settings.controls["Scene pass/show_focus_band"].button_pressed,"the settings panel shows the loaded values")
	check(shader_overrides(lab,tilt_style.surface_material.shader).all(func(material):return is_equal_approx(material.get_shader_parameter("roughness"),.3)) and tilt_style.scene_material.get_shader_parameter("tilt")==null and tilt_style.surface_material.get_shader_parameter("roughness")==.62,"loaded surface values reach every copy, never the style file")
	var partial:={"format":Presets.FORMAT,"version":1,"name":"Red eyes","shader":GLOOMY,"settings":{"eyes":{"eye_colour":[1.,.3,.2],"eye_glow":3},"post":{"lightning_interval":4,"bogus":1,"vignette":"dark"},"outline":{"width":2}}}
	check(lab.import_preset_text(JSON.stringify(partial)),"a partial preset pastes in")
	var eye_copy:ShaderMaterial=lab.active.eyes
	check(lab.shader_id==GLOOMY and lab.lighting_id==Catalog.FROM_SHADER and eye_copy.get_shader_parameter("eye_colour").is_equal_approx(Color(1.,.3,.2,1.)) and is_equal_approx(eye_copy.get_shader_parameter("eye_glow"),3.) and is_equal_approx(lab.post.material.get_shader_parameter("lightning_interval"),4.),"listed values apply as the uniforms' own types, without a lighting it keeps the shader's")
	check(lab.post.material.get_shader_parameter("vignette")==null and lab.status.text.contains("post/bogus (unknown setting)") and lab.status.text.contains("post/vignette (expected float)") and lab.status.text.contains("outline (not part of this shader)"),"unknown names, wrong types and absent sections are skipped and reported")
	lab.select_shader(PIXEL)
	check(lab.import_preset_text(JSON.stringify({"format":Presets.FORMAT,"version":1,"shader":PIXEL,"settings":{"pixel_art":{"pixel_size":2}}})) and lab.pixel_size==2 and lab.view_box.stretch_shrink==2 and lab.settings.controls["Pixel art/pixel_size"].value==2,"presets also set the pixel size")
	check(lab.export_preset().settings.pixel_art.pixel_size==2,"and record it")
	for bad in ["not json",JSON.stringify({"format":"other"}),JSON.stringify({"format":Presets.FORMAT,"version":9,"shader":GLOOMY}),JSON.stringify({"format":Presets.FORMAT,"version":1,"shader":"someone:missing"})]:
		check(not lab.import_preset_text(bad) and lab.shader_id==PIXEL and lab.pixel_size==2 and lab.status.text.contains("Preset not loaded"),"an unusable preset changes nothing: "+bad.left(40))
	var junk:=FileAccess.open(folder+"broken.json",FileAccess.WRITE);junk.store_string("{");junk.close()
	lab.refresh_presets()
	check(lab.preset_choice.item_count==1 and lab.preset_issues.size()==1 and lab.preset_issues[0].begins_with("broken.json") and lab.status.text.contains("Preset skipped: broken.json"),"a broken preset file is listed as an issue, not offered")
	var shared:PackedStringArray=[]
	var examples:=Presets.list(Presets.FOLDER,shared)
	check(shared.is_empty() and examples.any(func(item):return item.path==EXAMPLE_PRESET and item.shader==GLOOMY and item.name=="Gloomy thunderstorm"),"the example presets in look_presets are valid")
	check(lab.load_preset_file(EXAMPLE_PRESET) and lab.shader_id==GLOOMY and not lab.status.text.contains("Skipped"),"the example preset loads with nothing skipped")
	check(Presets.file_name("  Fog: Heavy / v2 ")=="fog_heavy_v2.json" and Presets.file_name("!!!")=="preset.json","preset names become safe file names")

func check_ascii_glyphs(style:ShaderStyle)->void:
	if not check(style!=null and style.post_shader!=null,"the ASCII shader style is discovered"):return
	var found:=RegEx.create_from_string("GLYPHS\\[128\\]\\s*=\\s*\\{([^}]*)\\}").search(style.post_shader.code)
	if not check(found!=null,"the ASCII shader has a 128-entry glyph table"):return
	var codes:=Array(found.get_string(1).split(",")).map(func(text):return int(str(text).strip_edges()))
	var printable:=codes.slice(33,127)
	var distinct:Dictionary={}
	for bits in printable:distinct[bits]=true
	check(codes.size()==128 and codes.slice(0,33).all(func(bits):return bits==0) and codes[127]==0,"control codes and space are blank")
	check(printable.all(func(bits):return bits>0 and bits<(1<<15)) and distinct.size()==94,"every printable character has its own 3x5 shape")
	check(codes[45]==448 and codes[124]==9362 and codes[47]==4772 and codes[92]==18569,"edge characters - | / \\ are the expected strokes")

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
	var flat:ShaderStyle=make(ShaderStyle,"owner","flat","Flat");var canvas:=ShaderMaterial.new();canvas.shader=load("res://developer_arena/look_styles/collaborator/painted_post.gdshader");flat.scene_material=canvas
	var huge:ShaderStyle=make(ShaderStyle,"owner","huge","Huge");huge.pixel_size=9
	check(not flat.issue("owner").is_empty() and not huge.issue("owner").is_empty(),"a scene pass must be spatial and pixel size stays 1-8")
	var lone:ShaderStyle=make(ShaderStyle,"owner","lone","Lone");var hull:=ShaderMaterial.new();hull.shader=load("res://developer_arena/look_styles/collaborator/cel_outline.gdshader");lone.outline_material=hull
	check(not lone.issue("owner").is_empty(),"an outline pass needs a surface material")
	var flat_eyes:ShaderStyle=make(ShaderStyle,"owner","flat-eyes","Flat eyes");var canvas_eyes:=ShaderMaterial.new();canvas_eyes.shader=load("res://developer_arena/look_styles/collaborator/glow_burn.gdshader");flat_eyes.eye_material=canvas_eyes
	check(not flat_eyes.issue("owner").is_empty(),"eye materials must be spatial")

func check_determinism()->void:
	var a:=Cast.new();var b:=Cast.new();root.add_child(a);root.add_child(b)
	for i in 600:a.step(1./60.);b.step(1./60.)
	check(a.bloom.model.position==b.bloom.model.position and a.traveller.model.position==b.traveller.model.position and a.casts_started==b.casts_started,"the cast replays identically from its seed")
	a.free();b.free()

func _shaded(lab:Node3D)->Array:
	return lab.cast.surfaces()+[lab.ground]

## Toon material copies currently applied to units, props and ground.
func toon_count(lab:Node3D)->int:
	var count:=0
	for node in _shaded(lab):
		var used:Array=[node.material_override]
		if node is MeshInstance3D:
			for i in node.get_surface_override_material_count():used.append(node.get_surface_override_material(i))
		for material in used:
			if material is BaseMaterial3D and material.diffuse_mode==BaseMaterial3D.DIFFUSE_TOON:count+=1
	return count

## Distinct surface materials using `shader` on units, props and ground.
func shader_overrides(lab:Node3D,shader:Shader)->Array:
	var found:Array=[]
	for node in _shaded(lab):
		var used:Array=[node.material_override]
		if node is MeshInstance3D:
			for i in node.get_surface_override_material_count():used.append(node.get_surface_override_material(i))
		for material in used:
			if material is ShaderMaterial and material.shader==shader and not material in found:found.append(material)
	return found

## The meshes' own (shared) materials are never switched to toon.
func originals_untouched(lab:Node3D)->bool:
	for node in _shaded(lab):
		if node is MeshInstance3D and node.mesh!=null:
			for i in node.mesh.get_surface_count():
				var material:Material=node.mesh.surface_get_material(i)
				if material is BaseMaterial3D and material.diffuse_mode==BaseMaterial3D.DIFFUSE_TOON:return false
	return true

func selected(choice:OptionButton)->String:
	return str(choice.get_item_metadata(choice.selected))

## Load the review packs through both user entry points. Explicit fixtures also
## let the validation planner fingerprint resources discovered by directory scan.
func check_botanical_packs(lab:Node3D)->void:
	var seen:Dictionary={}
	for files in [
		["res://developer_arena/look_styles/owner/fern_gouache.tres",
		 "res://developer_arena/look_styles/owner/fern_gouache.gdshader.uid",
		 "res://developer_arena/look_presets/fern_gouache.json"],
		["res://developer_arena/look_styles/owner/briar_etching.tres",
		 "res://developer_arena/look_styles/owner/briar_etching.gdshader.uid",
		 "res://developer_arena/look_presets/briar_etching.json"],
		["res://developer_arena/look_styles/owner/moonwater.tres",
		 "res://assets/shaders/moonwater.gdshader.uid",
		 "res://developer_arena/look_presets/moonwater.json"],
	]:
		var style:Resource=load(files[0])
		var uid:=ResourceUID.text_to_id(FileAccess.get_file_as_string(files[1]).strip_edges())
		check(uid!=ResourceUID.INVALID_ID and not seen.has(uid) and style.post_shader.resource_path+".uid"==files[1],"distinct shader source for "+style.display_name)
		seen[uid]=true
		var id:String="owner:"+style.stable_id
		if not check(lab.catalog.shaders.has(id) and lab.load_preset_file(files[2]) and lab.shader_id==id and lab.lighting_id==Catalog.GARDEN,"load "+id+" under production light"):continue
		var settings:Dictionary=lab.export_preset(style.display_name).settings.post
		check(settings.size()==4 and settings.size()==style.post_parameters.size() and lab.post.visible,"four live controls for "+id)
		for key in style.post_parameters:
			check(is_equal_approx(settings.get(key,-1.),style.post_parameters[key]) and lab.settings.controls.has("Post-process/"+key),"preset and shader agree on "+key)
		var key:String=style.post_parameters.keys()[0]
		if not lab.settings.controls.has("Post-process/"+key):continue
		var control:Range=lab.settings.controls["Post-process/"+key].get_child(0)
		control.value=control.min_value
		check(is_equal_approx(lab.post.material.get_shader_parameter(key),control.min_value),"live "+key+" edits the lab material")
		lab.reset_shader_settings()
		check(is_equal_approx(lab.post.material.get_shader_parameter(key),settings[key]),"reset "+id+" restores its authored value")

func check_scene()->void:
	var lab:Node3D=load(LAB_SCENE).instantiate();root.add_child(lab)
	await process_frame
	var cast:Node3D=lab.cast
	check(cast.props.size()==4+Scenery.BACKDROP.size()+Scenery.BANKS.size()+2 and cast.walkers.size()==2 and cast.bloom.rig.skeleton.get_bone_count()==47,"Nightbloom, a traveller, two stand-ins, four props and the backdrop scenery are present")
	var river:MeshInstance3D=cast.river
	var water:StandardMaterial3D=river.mesh.surface_get_material(0)
	check(river!=null and cast.props.has(river) and cast.props.any(func(node):return node.name=="RiverBank") and water.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and Scenery.BACKDROP.all(func(entry):return entry[1].z<-7. or entry[1].x<Scenery.river_x(entry[1].z)-2.),"a river and banks run down one side and the trees stand behind the arena or across the river")
	check(Scenery.BANKS.all(func(entry):return absf(entry[1].x-Scenery.river_x(entry[1].z))>Scenery.RIVER_WIDTH*.5) and absf(Scenery.river_x(0.))>cast.ARENA+2.,"bank scenery stays out of the water and the river stays clear of the arena")
	var ripple_start:float=water.uv1_offset.y;cast.step(.5)
	check(not is_equal_approx(water.uv1_offset.y,ripple_start),"the river's ripples flow")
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
	var unit_meshes:Array=[]
	for unit in cast.units():unit_meshes.append_array(unit.find_children("*","VisualInstance3D",true,false))
	check(unit_meshes.size()>6 and unit_meshes.all(func(node):return node.get_layer_mask_value(cast.UNIT_LAYER)) and not lab.ground.get_layer_mask_value(cast.UNIT_LAYER),"every unit mesh is on the unit layer, so a units-only fill lights it")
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
	# ASCII: a post-process with its toggles, under its own Stage contrast lighting.
	lab.select_shader(ASCII)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="stage_contrast" and lab.fill.visible and lab.fill.light_cull_mask==1<<(cast.UNIT_LAYER-1) and lab.post.visible and lab.post.material.shader==lab.catalog.shaders[ASCII].post_shader and lab.view_box.stretch_shrink==1,"ASCII is a full-screen post-process under its own units-only fill lighting")
	lab.select_lighting(MOON)
	check(lab.lighting_id==MOON and lab.post.visible and lab.post.material.shader==lab.catalog.shaders[ASCII].post_shader,"ASCII also works under other lighting")
	lab.select_shader(ASCII)
	check(lab.settings.controls.has_all(["Post-process/character_scale","Post-process/layer_count","Post-process/layer_opacity","Post-process/edge_detection","Post-process/edge_threshold","Post-process/cell_background","Post-process/background_opacity"]),"ASCII exposes character scale, layers, the edge toggle and the background toggle with opacity")
	var scale_box:SpinBox=lab.settings.controls["Post-process/character_scale"]
	check(is_equal_approx(scale_box.min_value,1.) and is_equal_approx(scale_box.max_value,6.),"character scale runs from the finest 4x6 cell upward")
	# Headless has no shader defaults, so move each control away and back.
	scale_box.value=3;scale_box.value=1
	for name in ["edge_detection","cell_background"]:
		var toggle:CheckBox=lab.settings.controls["Post-process/"+name];toggle.button_pressed=true;toggle.button_pressed=false
	check(lab.post.material.get_shader_parameter("character_scale")==1 and lab.post.material.get_shader_parameter("edge_detection")==false and lab.post.material.get_shader_parameter("cell_background")==false,"ASCII toggles and scale change the live copy")
	# Cel shaded: private surface copies carrying each original's look, outlines, live settings.
	var cel_style:ShaderStyle=lab.catalog.shaders[CEL]
	var cel_shader:Shader=cel_style.surface_material.shader
	lab.select_shader(CEL)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="cel_key" and not lab.lit.cel_shading and lab.view.msaa_3d==Viewport.MSAA_4X,"cel shading brings its Cel key lighting with smooth outlines")
	var copies:=shader_overrides(lab,cel_shader)
	check(river.get_surface_override_material(0) is ShaderMaterial and river.get_surface_override_material(0).shader==cel_shader and river.mesh.surface_get_material(0)==water,"the river and scenery take each look, through private copies")
	check(copies.size()>4 and originals_untouched(lab) and copies.all(func(material):return material!=cel_style.surface_material),"cel shading swaps private surface copies onto units, props and ground")
	var ground_copy:ShaderMaterial=lab.ground.get_surface_override_material(0)
	check(ground_copy!=null and ground_copy.shader==cel_shader and ground_copy.get_shader_parameter("material_texture")==lab.GROUND_TEXTURE and ground_copy.get_shader_parameter("material_uv_scale").is_equal_approx(Vector3(11.7,11.7,1)) and ground_copy.next_pass==null,"each copy carries its original's texture and colour; the ground has no outline")
	var outlined:=copies.filter(func(material):return material.next_pass is ShaderMaterial and material.next_pass.shader==cel_style.outline_material.shader)
	check(outlined.size()==copies.size()-1,"units and props get the ink outline pass")
	check(lab.settings.controls.has_all(["Surfaces/bands","Surfaces/band_softness","Surfaces/shade_colour","Surfaces/specular","Surfaces/rim_width","Outline/outline_width","Outline/show_outline"]) and not lab.settings.controls.keys().any(func(key):return str(key).contains("/material_")),"cel settings are adjustable; per-material uniforms stay hidden")
	var bands_box:SpinBox=lab.settings.controls["Surfaces/bands"];bands_box.value=4;bands_box.value=3
	lab.settings.controls["Outline/outline_width"].get_child(0).value=3.5
	check(copies.all(func(material):return material.get_shader_parameter("bands")==3 and is_equal_approx(material.next_pass.get_shader_parameter("outline_width") if material.next_pass!=null else 3.5,3.5)) and cel_style.surface_material.get_shader_parameter("bands")==null,"a live setting reaches every copy, not the style file")
	lab.set_comparing(true)
	check(shader_overrides(lab,cel_shader).is_empty(),"holding Tab shows the game materials")
	lab.set_comparing(false)
	check(shader_overrides(lab,cel_shader).size()==copies.size() and copies[0].get_shader_parameter("bands")==3,"releasing Tab restores the tweaked cel shading")
	lab.select_lighting("collaborator:pixel_sun")
	check(shader_overrides(lab,cel_shader).size()==copies.size() and toon_count(lab)==0,"the shader's surfaces win over a lighting's cel option")
	lab.select_lighting(MOON)
	# Drawn artwork: wash and hatching surfaces, brush outlines and a paper finish under Sketchbook light.
	var drawn_style:ShaderStyle=lab.catalog.shaders[DRAWN]
	var drawn_shader:Shader=drawn_style.surface_material.shader
	lab.select_shader(DRAWN)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="sketchbook" and not lab.fill.visible and lab.view.msaa_3d==Viewport.MSAA_4X and toon_count(lab)==0,"drawn artwork brings Sketchbook light: one sun, no fill, smooth lines")
	var washes:=shader_overrides(lab,drawn_shader)
	check(washes.size()==copies.size() and originals_untouched(lab) and shader_overrides(lab,cel_shader).is_empty(),"drawn surfaces replace every standard surface with private copies")
	check(washes.filter(func(material):return material.next_pass is ShaderMaterial and material.next_pass.shader==drawn_style.outline_material.shader).size()==washes.size()-1,"units and props get the brush outline; the ground does not")
	check(lab.post.visible and lab.post.material.shader==drawn_style.post_shader and lab.view_box.stretch_shrink==1,"the paper finish covers the whole frame at full resolution")
	check(lab.settings.controls.has_all(["Surfaces/texture_detail","Surfaces/wash_lightness","Surfaces/hatching","Surfaces/hatch_spacing","Surfaces/cross_threshold","Surfaces/stroke_gaps","Outline/line_width","Outline/width_variation","Outline/boil_fps","Post-process/paper_texture","Post-process/wobble_amount","Post-process/pencil_edges"]),"wash, hatching, brush line, boil and paper settings are adjustable")
	var hatch_toggle:CheckBox=lab.settings.controls["Surfaces/hatching"];hatch_toggle.button_pressed=true;hatch_toggle.button_pressed=false
	check(washes.all(func(material):return material.get_shader_parameter("hatching")==false) and drawn_style.surface_material.get_shader_parameter("hatching")==null,"turning hatching off reaches every copy, not the style file")
	lab.select_lighting(MOON)
	check(shader_overrides(lab,drawn_shader).size()==washes.size() and lab.post.visible,"drawn artwork also works under other lighting")
	# Minimalist: flat faceted surfaces in a shared palette, under Minimal daylight.
	var minimal_style:ShaderStyle=lab.catalog.shaders[MINIMAL]
	var minimal_shader:Shader=minimal_style.surface_material.shader
	lab.select_shader(MINIMAL)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="minimal_daylight" and not lab.fill.visible and lab.view.msaa_3d==Viewport.MSAA_4X,"minimalism brings Minimal daylight: lavender ambient, one warm sun, no fill")
	var flats:=shader_overrides(lab,minimal_shader)
	check(flats.size()==copies.size() and originals_untouched(lab) and flats.all(func(material):return material.next_pass==null) and not lab.post.visible and not lab.scene_pass.visible and shader_overrides(lab,drawn_shader).is_empty(),"flat surfaces replace the previous style's copies, with no outline, post-process or scene pass")
	check(lab.settings.controls.has_all(["Surfaces/texture_detail","Surfaces/key_colour","Surfaces/harmony","Surfaces/pastel","Surfaces/value_steps","Surfaces/faceted","Surfaces/tones","Surfaces/shadow_strength"]),"palette, facet and tone settings are adjustable")
	var facet_toggle:CheckBox=lab.settings.controls["Surfaces/faceted"];facet_toggle.button_pressed=true;facet_toggle.button_pressed=false
	check(flats.all(func(material):return material.get_shader_parameter("faceted")==false) and minimal_style.surface_material.get_shader_parameter("faceted")==null,"turning faceting off reaches every copy, not the style file")
	lab.select_lighting(MOON)
	# Heavy post-processing: smoothed surfaces, a depth pass and a cinematic post-process under Cinematic lighting.
	var heavy_style:ShaderStyle=lab.catalog.shaders[HEAVY]
	var heavy_shader:Shader=heavy_style.surface_material.shader
	lab.select_shader(HEAVY)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="cinematic" and lab.fill.visible and lab.view.msaa_3d==Viewport.MSAA_4X,"heavy post-processing brings Cinematic lighting with a units-only rim")
	var smoothed:=shader_overrides(lab,heavy_shader)
	check(smoothed.size()==copies.size() and originals_untouched(lab) and smoothed.all(func(material):return material.next_pass==null) and shader_overrides(lab,minimal_shader).is_empty(),"smoothed surfaces replace every standard surface, without outlines")
	check(lab.scene_pass.visible and lab.scene_pass.material_override!=heavy_style.scene_material and lab.scene_pass.material_override.shader==heavy_style.scene_material.shader and lab.post.visible and lab.post.material.shader==heavy_style.post_shader and lab.view_box.stretch_shrink==1,"a private depth pass and the cinematic post-process run at full resolution")
	check(lab.settings.controls.has_all(["Surfaces/texture_smoothing","Surfaces/speckle_fill","Surfaces/glow_boost","Scene pass/depth_of_field","Scene pass/autofocus","Scene pass/max_blur","Scene pass/haze","Post-process/bloom","Post-process/bloom_intensity","Post-process/split_toning","Post-process/chromatic_aberration","Post-process/lens_distortion","Post-process/grain","Post-process/letterbox"]),"smoothing, depth of field, haze, bloom, grade, lens and film settings are adjustable")
	lab.settings.controls["Surfaces/texture_smoothing"].get_child(0).value=2.5
	var dof_toggle:CheckBox=lab.settings.controls["Scene pass/depth_of_field"];dof_toggle.button_pressed=true;dof_toggle.button_pressed=false
	check(smoothed.all(func(material):return is_equal_approx(material.get_shader_parameter("texture_smoothing"),2.5)) and lab.scene_pass.material_override.get_shader_parameter("depth_of_field")==false and heavy_style.scene_material.get_shader_parameter("depth_of_field")==null,"live smoothing and depth-of-field changes reach the copies, not the style file")
	lab.select_lighting(MOON)
	check(shader_overrides(lab,heavy_shader).size()==smoothed.size() and lab.scene_pass.visible and lab.post.visible,"heavy post-processing also works under other lighting")
	# Soft glow and burn: the heavy surfaces with much stronger smoothing, and a smoothing, bloom and burn post-process under Sunlit haze.
	var burn_style:ShaderStyle=lab.catalog.shaders[SOFT_BURN]
	lab.select_shader(SOFT_BURN)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="sunlit_haze" and lab.fill.visible,"soft glow and burn brings Sunlit haze")
	var softened:=shader_overrides(lab,heavy_shader)
	check(softened.size()==copies.size() and softened.all(func(material):return is_equal_approx(material.get_shader_parameter("texture_smoothing"),3.5)) and not lab.scene_pass.visible,"it reuses the smoothed surfaces with its own, much stronger smoothing and no depth pass")
	check(lab.post.visible and lab.post.material.shader==burn_style.post_shader and lab.settings.controls.has_all(["Post-process/colour_smoothing","Post-process/smoothing_radius","Post-process/smoothing_spread","Post-process/bloom","Post-process/highlight_burn","Post-process/burn_threshold","Post-process/burn_colour","Post-process/blowout","Post-process/edge_burn"]),"colour smoothing, bloom and burn settings are adjustable")
	var burn_toggle:CheckBox=lab.settings.controls["Post-process/highlight_burn"];burn_toggle.button_pressed=true;burn_toggle.button_pressed=false
	check(lab.post.material.get_shader_parameter("highlight_burn")==false,"the burn toggle changes the live copy")
	lab.select_lighting(MOON)
	# Gloomy: deep-shadow surfaces, a ground fog pass, glowing eyes and a cold grade under Gloom.
	var gloom_style:ShaderStyle=lab.catalog.shaders[GLOOMY]
	var gloom_shader:Shader=gloom_style.surface_material.shader
	lab.select_shader(GLOOMY)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="gloom" and not lab.fill.visible,"gloomy brings Gloom lighting with no fill")
	check(shader_overrides(lab,gloom_shader).size()==copies.size() and originals_untouched(lab) and lab.scene_pass.visible and lab.scene_pass.material_override.shader==gloom_style.scene_material.shader and lab.post.visible and lab.post.material.shader==gloom_style.post_shader,"deep-shadow surfaces, the fog pass and the cold grade all apply")
	var eye_copy:ShaderMaterial=lab.active.get("eyes")
	var added_eyes:Array=lab.eyes.added()
	var own_eyes:Array=cast.traveller.model.find_children("Eyes","GeometryInstance3D",true,false)
	check(eye_copy!=null and eye_copy!=gloom_style.eye_material and added_eyes.size()==(cast.units().size()-1)*2 and added_eyes.all(func(eye):return eye.material_override==eye_copy and eye.get_layer_mask_value(cast.UNIT_LAYER)),"units without eyes get a glowing pair, on the unit layer, from a private copy")
	check(not own_eyes.is_empty() and own_eyes.all(func(mesh):return mesh.material_overlay==eye_copy),"the traveller's own eyes glow instead of getting extra ones")
	var bloom_eyes:Array=added_eyes.filter(func(eye):return cast.bloom.model.is_ancestor_of(eye))
	var bloom_axis:Vector3=cast.bloom.model.global_transform.affine_inverse()*bloom_eyes[0].global_position if bloom_eyes.size()==2 else Vector3.INF
	check(bloom_eyes.size()==2 and absf(bloom_axis.x)<.4 and absf(bloom_axis.z)<.4 and bloom_axis.y>1.2,"Nightbloom's eyes sit on its head, not a raised vine")
	check(lab.settings.controls.has_all(["Surfaces/light_falloff","Surfaces/shadow_depth","Surfaces/colour_drain","Scene pass/fog_height","Scene pass/fog_density","Scene pass/wisp_strength","Eyes/eye_colour","Eyes/eye_glow","Eyes/pulse","Post-process/crush_blacks","Post-process/vignette","Post-process/lightning"]),"shadow, fog, eye and grade settings are adjustable")
	lab.settings.controls["Eyes/eye_glow"].get_child(0).value=3.
	check(is_equal_approx(eye_copy.get_shader_parameter("eye_glow"),3.) and gloom_style.eye_material.get_shader_parameter("eye_glow")==null,"eye settings change the live copy, not the style file")
	lab.set_comparing(true)
	check(lab.eyes.added().is_empty() and own_eyes.all(func(mesh):return mesh.material_overlay==null) and cast.find_children(Eyes.EYE_NAME+"*","Node3D",true,false).is_empty(),"holding Tab removes every added eye and the traveller's glow")
	lab.set_comparing(false)
	check(lab.eyes.added().size()==added_eyes.size(),"releasing Tab brings the eyes back")
	lab.select_lighting(MOON)
	# Tilt-shift miniature: glossier smoothed surfaces, a tilted-focus depth pass and a toy-colour grade under Miniature daylight.
	var tilt_style:ShaderStyle=lab.catalog.shaders[TILT_SHIFT]
	lab.select_shader(TILT_SHIFT)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="miniature_daylight" and not lab.fill.visible,"tilt-shift brings Miniature daylight with no fill")
	var toy_surfaces:=shader_overrides(lab,heavy_shader)
	check(toy_surfaces.size()==copies.size() and originals_untouched(lab) and toy_surfaces.all(func(material):return is_equal_approx(material.get_shader_parameter("roughness"),.62) and is_equal_approx(material.get_shader_parameter("texture_smoothing"),1.5)),"it reuses the smoothed surfaces with a satin gloss")
	check(lab.scene_pass.visible and lab.scene_pass.material_override!=tilt_style.scene_material and lab.scene_pass.material_override.shader==tilt_style.scene_material.shader and lab.post.visible and lab.post.material.shader==tilt_style.post_shader and lab.view_box.stretch_shrink==1,"a private tilted-focus pass and the toy-colour grade run at full resolution")
	check(lab.settings.controls.has_all(["Scene pass/tilt_shift","Scene pass/autofocus","Scene pass/focus_height","Scene pass/tilt","Scene pass/focus_depth","Scene pass/max_blur","Scene pass/bokeh","Scene pass/show_focus_band","Post-process/saturation","Post-process/vibrance","Post-process/highlight_lift","Post-process/vignette"]),"focus band, tilt, blur, bokeh and grade settings are adjustable")
	lab.settings.controls["Scene pass/tilt"].get_child(0).value=60.
	var band_toggle:CheckBox=lab.settings.controls["Scene pass/show_focus_band"];band_toggle.button_pressed=false;band_toggle.button_pressed=true
	check(is_equal_approx(lab.scene_pass.material_override.get_shader_parameter("tilt"),60.) and lab.scene_pass.material_override.get_shader_parameter("show_focus_band")==true and tilt_style.scene_material.get_shader_parameter("tilt")==null,"tilt and the band preview change the live copy, not the style file")
	lab.select_lighting(MOON)
	check(shader_overrides(lab,heavy_shader).size()==toy_surfaces.size() and lab.scene_pass.visible and lab.post.visible,"tilt-shift also works under other lighting")
	# Retro 8-bit and 16-bit: one shader, two presets, aligned to the enlarged pixels.
	lab.select_shader(RETRO_8)
	var retro_shader:Shader=lab.catalog.shaders[RETRO_8].post_shader
	check(lab.view_box.stretch_shrink==4 and lab.post.visible and lab.post.material.get_shader_parameter("colours_per_channel")==4 and lab.post.material.get_shader_parameter("lab_pixel_size")==4 and lab.scene_pass.visible,"8-bit renders 4x pixels, 64 colours and outlines; the post-process knows the pixel size")
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="flat_8bit" and toon_count(lab)>4,"8-bit brings its flat light, whose hard cel shading reaches the surfaces")
	check(lab.settings.controls.has_all(["Post-process/colours_per_channel","Post-process/dithering","Post-process/dither_strength","Post-process/shade_ramp","Post-process/ramp_shades","Post-process/scanlines","Pixel art/pixel_size","Scene pass/outline_darkness"]) and not lab.settings.controls.has("Post-process/lab_pixel_size"),"retro settings are adjustable; the lab's pixel size stays hidden")
	lab.settings.controls["Pixel art/pixel_size"].value=2
	check(lab.view_box.stretch_shrink==2 and lab.post.material.get_shader_parameter("lab_pixel_size")==2,"changing pixel size keeps dithering aligned")
	lab.select_shader(RETRO_16)
	check(lab.view_box.stretch_shrink==3 and lab.post.material.shader==retro_shader and lab.post.material.get_shader_parameter("colours_per_channel")==8 and lab.post.material.get_shader_parameter("lab_pixel_size")==3,"16-bit shares the shader with 3x pixels and 512 colours")
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.stable_id=="golden_16bit" and lab.fill.visible and lab.atmosphere.environment.background_mode==Environment.BG_SKY,"16-bit brings its golden-hour sky and violet unit rim")
	# Pixel art: low resolution, a scene pass with depth edges, and Pixel sun's cel shading.
	check(toon_count(lab)==0,"no cel shading before a cel lighting is chosen")
	var pixel_style:ShaderStyle=lab.catalog.shaders[PIXEL]
	lab.select_shader(PIXEL)
	check(lab.lighting_id==Catalog.FROM_SHADER and lab.lit.cel_shading and lab.view_box.stretch_shrink==3 and lab.view.msaa_3d==Viewport.MSAA_DISABLED,"pixel art renders at a third of the size under its own Pixel sun lighting")
	check(lab.scene_pass.visible and lab.scene_pass.material_override!=pixel_style.scene_material and lab.scene_pass.material_override.shader==pixel_style.scene_material.shader,"the scene pass draws a private copy of the edge shader")
	check(lab.settings.controls.has_all(["Pixel art/pixel_size","Scene pass/outline_darkness","Scene pass/show_highlights","Scene pass/outline_tint","Scene pass/highlight_side"]),"pixel size and the edge shader's settings are adjustable")
	var toons:=toon_count(lab)
	check(toons>4 and originals_untouched(lab),"cel shading swaps private toon copies onto units, props and ground")
	var texel:float=lab.camera.size/float(lab.view.size.y);var local:Vector3=lab.camera.basis.inverse()*lab.camera.position
	check(lab.view.size.y>0 and absf(fposmod(local.x/texel+.5,1.)-.5)<.01 and absf(fposmod(local.y/texel+.5,1.)-.5)<.01,"the camera snaps to the pixel grid")
	lab.settings.controls["Pixel art/pixel_size"].value=2
	check(lab.view_box.stretch_shrink==2 and pixel_style.pixel_size==3 and lab.copy_shader_settings().contains("pixel_size = 2"),"pixel size changes live and copies as a .tres line")
	lab.set_comparing(true)
	check(lab.view_box.stretch_shrink==1 and not lab.scene_pass.visible and toon_count(lab)==0,"holding Tab shows full resolution without edges or cel shading")
	lab.set_comparing(false)
	check(lab.view_box.stretch_shrink==2 and lab.scene_pass.visible and toon_count(lab)==toons,"releasing Tab restores the tweaked pixel art")
	lab.select_lighting(MOON)
	check(toon_count(lab)==0 and lab.view_box.stretch_shrink==2,"pixel art also works under lighting without cel shading")
	check_presets(lab)
	check_ui(lab)
	var moonwater:ShaderStyle=load("res://developer_arena/look_styles/owner/moonwater.tres")
	if check(lab.load_preset_file("res://developer_arena/look_presets/moonwater.json") and lab.shader_id==moonwater.key() and lab.post.visible,"Moonwater loads through the preset picker"):
		var preview:ShaderMaterial=lab.post.material
		check(preview.shader==preload("res://assets/shaders/moonwater.gdshader"),"Moonwater preview uses the gameplay shader")
		for parameter in moonwater.post_parameters:
			check(is_equal_approx(preview.get_shader_parameter(parameter),moonwater.post_parameters[parameter]),"Moonwater preset applies "+parameter)
	check_botanical_packs(lab)
	lab.select_shader(Catalog.NO_SHADER);lab.select_lighting(Catalog.GARDEN)
	check(not lab.post.visible and not lab.settings_panel.visible and is_equal_approx(lab.sun.light_energy,1.05) and not lab.fill.visible and cast.bloom.rig.fx.particle_style.is_empty() and surfaces.all(func(node):return node.material_overlay==null),"no shader and Production · Garden restore the game look")
	check(lab.view_box.stretch_shrink==1 and not lab.scene_pass.visible and toon_count(lab)==0 and shader_overrides(lab,cel_shader).is_empty(),"full resolution, no scene pass and the game materials return")
	check(lab.eyes.added().is_empty() and cast.find_children(Eyes.EYE_NAME+"*","Node3D",true,false).is_empty(),"no added eyes remain on the game look")
	lab.queue_free()
	for i in 3:await process_frame
