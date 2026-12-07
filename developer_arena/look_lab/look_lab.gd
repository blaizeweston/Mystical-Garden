extends Node3D
## Look Lab: pick a Lighting and a Shader independently, tweak the shader's
## settings live, and watch a wandering Nightbloom cast at random. Open
## res://developer_arena/look_lab/look_lab.tscn in the Godot editor and press
## F6 (Run Current Scene). It is a standalone developer scene: no menu opens
## it, and it never loads or writes saves or starts encounters.
const Catalog=preload("res://developer_arena/look_lab/look_style_catalog.gd")
const Lighting=preload("res://developer_arena/look_lab/lighting_style.gd")
const ShaderStyle=preload("res://developer_arena/look_lab/shader_style.gd")
const Settings=preload("res://developer_arena/look_lab/shader_settings.gd")
const Cast=preload("res://developer_arena/look_lab/look_lab_cast.gd")
const Eyes=preload("res://developer_arena/look_lab/look_lab_eyes.gd")
const Presets=preload("res://developer_arena/look_lab/look_lab_presets.gd")
const Journal=preload("res://diagnostic_journal.gd")
const GROUND_TEXTURE=preload("res://assets/terrain_m02/revised/ground/B.png")
const GAME_OFFSET:=Vector3(3.3,14,14) # stage.gd camera direction.
const CAMERAS:=[{"label":"Gameplay camera","size":16.5,"offset":GAME_OFFSET,"follow":false},
	{"label":"Close on Nightbloom","size":5.5,"offset":GAME_OFFSET,"follow":true},
	{"label":"Low angle","size":8.5,"offset":Vector3(9.,4.2,10.),"follow":false}]
const HELP:="Z / X  lighting    Q / E  shader    hold Tab  show the game look\nSpace  pause    .  step one frame    1-3  camera    R  refresh    H  hide panels"
var catalog=Catalog.new()
var cast:Node3D
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var fill:=DirectionalLight3D.new()
var atmosphere:=WorldEnvironment.new()
var ground:=MeshInstance3D.new()
## The 3D scene renders here; pixel art shrinks it and enlarges it unfiltered.
var view:=SubViewport.new()
var view_box:=SubViewportContainer.new()
## Full-screen quad on the camera for the shader style's scene pass.
var scene_pass:=MeshInstance3D.new()
var pixel_size:=1
var post:=ColorRect.new()
var panel:=PanelContainer.new()
var settings_panel:=PanelContainer.new()
var settings:=Settings.new()
var settings_scroll:=ScrollContainer.new()
## The panels live in `ui_root`, which is sized and scaled in screen pixels so
## they keep their size when the window grows; `ui_scale` enlarges them.
var ui_root:=Control.new()
var ui_scale:=1.
## Screen pixels per canvas unit (the project stretches its canvas with the window).
var screen_factor:=1.
var panel_body:=VBoxContainer.new()
var panel_scroll:=ScrollContainer.new()
var panel_toggle:=Button.new()
var settings_toggle:=Button.new()
var notes_toggle:=Button.new()
var _previous_aspect:=-1
var lighting_choice:=OptionButton.new()
var shader_choice:=OptionButton.new()
var camera_choice:=OptionButton.new()
## Saved presets (look_lab_presets.gd) and the name to save the next one under.
var preset_choice:=OptionButton.new()
var preset_name:=LineEdit.new()
var preset_folder:=Presets.FOLDER
var preset_issues:PackedStringArray=[]
var notes:=Label.new()
var status:=Label.new()
var paused:=false
var comparing:=false
var panels_visible:=true
var lighting_id:=Catalog.GARDEN
## The last lighting picked by hand, restored when a shader with its own
## lighting is replaced by one without.
var manual_lighting:=Catalog.GARDEN
var shader_id:=Catalog.NO_SHADER
var shader:ShaderStyle=ShaderStyle.new()
var lit:Lighting
## Private copies of the shader's materials; the settings panel edits these.
var active:Dictionary={}
## Glowing eyes for shader styles that have an eye material.
var eyes:=Eyes.new()
var _environments:Dictionary={}
## Surface replacements: toon copies (a lighting's cel shading) and shader
## surface copies, one per original material, and what to put back.
var _cel_copies:Dictionary={}
var _surface_copies:Dictionary={}
var _cel_restore:Array=[]
var _message:=""

func _ready()->void:
	# The SubViewport shares this scene's 3D world; only the camera lives in it.
	var stage:=CanvasLayer.new();stage.layer=0;add_child(stage)
	view_box.stretch=true;view_box.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;view_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.handle_input_locally=false;view.audio_listener_enable_3d=true;view_box.add_child(view);stage.add_child(view_box)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.near=.05;camera.far=200.;camera.current=true;view.add_child(camera)
	var quad:=QuadMesh.new();quad.size=Vector2(2,2);scene_pass.mesh=quad;scene_pass.name="ScenePass";scene_pass.position.z=-1.
	scene_pass.extra_cull_margin=16384.;scene_pass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;scene_pass.hide();camera.add_child(scene_pass)
	add_child(atmosphere);add_child(sun);fill.name="UnitFill";add_child(fill)
	var plane:=PlaneMesh.new();plane.size=Vector2(40,40)
	var soil:=StandardMaterial3D.new();soil.albedo_texture=GROUND_TEXTURE;soil.albedo_color=Color("#71857c");soil.uv1_scale=Vector3(11.7,11.7,1);soil.roughness=.98
	plane.material=soil;ground.mesh=plane;ground.name="Ground";ground.position.y=-.011;add_child(ground)
	cast=Cast.new();cast.name="Cast";add_child(cast)
	# Fill the window at any shape, without the project's letterbox bars.
	_previous_aspect=get_window().content_scale_aspect;get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	ui_scale=clampf(snappedf(DisplayServer.screen_get_dpi()/96.,.25),1.,2.)
	_build_ui()
	settings.changed.connect(_sync_surface_copies)
	refresh_styles()
	_frame_camera()
	Journal.event("look_lab","opened",{"lighting":catalog.lighting.size(),"shaders":catalog.shaders.size(),"issues":catalog.issues.size()})

func _exit_tree()->void:
	if _previous_aspect>=0:get_window().content_scale_aspect=_previous_aspect as Window.ContentScaleAspect

func _build_ui()->void:
	var effects:=CanvasLayer.new();effects.layer=1;add_child(effects)
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);post.mouse_filter=Control.MOUSE_FILTER_IGNORE;post.hide();effects.add_child(post)
	var overlay:=CanvasLayer.new();overlay.layer=10;add_child(overlay)
	ui_root.name="UI";ui_root.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(ui_root)
	for box in [panel,settings_panel]:
		var background:=StyleBoxFlat.new();background.bg_color=Color(.07,.09,.08,.86);background.border_color=Color("#69784c");background.set_border_width_all(1);background.set_content_margin_all(10.)
		box.add_theme_stylebox_override("panel",background);ui_root.add_child(box)
	panel.position=Vector2(12,12)
	# Header: collapse toggle and UI size; the rest scrolls when it does not fit.
	var frame:=VBoxContainer.new();panel.add_child(frame)
	var header:=HBoxContainer.new();frame.add_child(header)
	_toggle_button(panel_toggle,"Look Lab",func(open):panel_scroll.visible=open;_fit_panels());header.add_child(panel_toggle)
	var spacer:=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(spacer)
	var size_label:=Label.new();size_label.text="UI size";size_label.modulate=Color(1,1,1,.7);header.add_child(size_label)
	for pair in [["-",-.1],["+",.1]]:
		var button:=Button.new();button.text=pair[0];button.custom_minimum_size.x=28.;button.focus_mode=Control.FOCUS_NONE
		var step:float=pair[1];button.pressed.connect(func():set_ui_scale(ui_scale+step));header.add_child(button)
	panel_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;frame.add_child(panel_scroll)
	var body:=panel_body;body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;panel_scroll.add_child(body)
	var grid:=GridContainer.new();grid.columns=2;body.add_child(grid)
	for row in [["Lighting",lighting_choice],["Shader",shader_choice],["Camera",camera_choice]]:
		var label:=Label.new();label.text=row[0];grid.add_child(label)
		row[1].custom_minimum_size.x=300.;row[1].focus_mode=Control.FOCUS_NONE;grid.add_child(row[1])
	for item in CAMERAS:camera_choice.add_item(item.label)
	lighting_choice.item_selected.connect(func(index):select_lighting(str(lighting_choice.get_item_metadata(index))))
	shader_choice.item_selected.connect(func(index):select_shader(str(shader_choice.get_item_metadata(index))))
	camera_choice.item_selected.connect(func(_index):_frame_camera())
	for commands in [[["Pause / resume",func():paused=not paused;_show_status()],["Refresh styles",refresh_styles]],
			[["Reset shader settings",reset_shader_settings],["Copy shader settings",copy_shader_settings]]]:
		var buttons:=HBoxContainer.new();body.add_child(buttons)
		for pair in commands:
			var button:=Button.new();button.text=pair[0];button.pressed.connect(pair[1]);button.focus_mode=Control.FOCUS_NONE;buttons.add_child(button)
	_build_preset_ui(body)
	_toggle_button(notes_toggle,"About this look",func(open):notes.visible=open;_fit_panels());body.add_child(notes_toggle)
	for label in [notes,status]:label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.custom_minimum_size.x=370.;body.add_child(label)
	var help:=Label.new();help.text=HELP;help.add_theme_font_size_override("font_size",11);help.modulate=Color(1,1,1,.7);body.add_child(help)
	# Settings sit top right, sized to their content and scrolling when a
	# shader has more uniforms than fit on screen.
	settings_panel.anchor_left=1.;settings_panel.anchor_right=1.
	settings_panel.offset_left=-12.;settings_panel.offset_right=-12.;settings_panel.offset_top=12.
	settings_panel.grow_horizontal=Control.GROW_DIRECTION_BEGIN # Collapsing keeps it against the right edge.
	var settings_frame:=VBoxContainer.new();settings_panel.add_child(settings_frame)
	_toggle_button(settings_toggle,"Shader settings",func(open):settings_scroll.visible=open;_fit_panels());settings_frame.add_child(settings_toggle)
	settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;settings_frame.add_child(settings_scroll)
	settings.size_flags_horizontal=Control.SIZE_EXPAND_FILL;settings_scroll.add_child(settings)
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()

## A flat header button that shows or hides a part of a panel.
func _toggle_button(button:Button,title:String,apply:Callable)->void:
	button.toggle_mode=true;button.button_pressed=true;button.flat=true;button.focus_mode=Control.FOCUS_NONE
	button.alignment=HORIZONTAL_ALIGNMENT_LEFT;button.add_theme_color_override("font_color",Color("#c9d79a"))
	var arrows:=["[-] ","[+] "]
	button.text=arrows[0]+title
	button.toggled.connect(func(open):button.text=(arrows[0] if open else arrows[1])+title;apply.call(open);_fit_panels.call_deferred())

func set_ui_scale(value:float)->void:
	ui_scale=clampf(snappedf(value,.05),.6,2.5);_fit_screen()

## Keeps the 3D view at the window's full resolution and the panels at a fixed
## size in screen pixels (times `ui_scale`), whatever the window size.
func _fit_screen()->void:
	var canvas:=get_viewport().get_visible_rect().size
	var window:=Vector2(get_window().size)
	screen_factor=window.y/canvas.y if canvas.y>0. and window.y>0. else 1.
	view_box.position=Vector2.ZERO;view_box.scale=Vector2.ONE/screen_factor;view_box.size=canvas*screen_factor
	ui_root.position=Vector2.ZERO;ui_root.scale=Vector2.ONE*ui_scale/screen_factor;ui_root.size=canvas*screen_factor/ui_scale
	_fit_panels()

func _build_preset_ui(body:VBoxContainer)->void:
	var grid:=GridContainer.new();grid.columns=2;body.add_child(grid)
	var label:=Label.new();label.text="Preset";grid.add_child(label)
	preset_choice.custom_minimum_size.x=300.;preset_choice.focus_mode=Control.FOCUS_NONE;preset_choice.clip_text=true;grid.add_child(preset_choice)
	var row:=HBoxContainer.new();body.add_child(row)
	for pair in [["Load preset",load_selected_preset],["Copy preset",copy_preset],["Paste preset",paste_preset]]:
		var button:=Button.new();button.text=pair[0];button.pressed.connect(pair[1]);button.focus_mode=Control.FOCUS_NONE;row.add_child(button)
	var save_row:=HBoxContainer.new();body.add_child(save_row)
	preset_name.placeholder_text="Preset name";preset_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preset_name.text_submitted.connect(func(_text):save_preset(preset_name.text))
	var save:=Button.new();save.text="Save preset";save.focus_mode=Control.FOCUS_NONE;save.pressed.connect(func():save_preset(preset_name.text))
	save_row.add_child(preset_name);save_row.add_child(save)

func refresh_presets(selected_path:="")->void:
	preset_issues.clear()
	var found:=Presets.list(preset_folder,preset_issues)
	preset_choice.clear()
	if found.is_empty():preset_choice.add_item("No saved presets");preset_choice.set_item_disabled(0,true)
	for item in found:
		var shader_label:String=catalog.shaders[item.shader].display_name if catalog.shaders.has(item.shader) else ("no shader" if item.shader==Catalog.NO_SHADER else "missing "+str(item.shader))
		preset_choice.add_item("%s · %s"%[item.name,shader_label]);preset_choice.set_item_metadata(preset_choice.item_count-1,item.path)
		if item.path==selected_path:preset_choice.select(preset_choice.item_count-1)
	_show_status()

## Each panel takes the height of its content, scrolling past the screen's.
func _fit_panels()->void:
	var limit:=ui_root.size.y-24.-20.-panel_toggle.get_combined_minimum_size().y
	panel_scroll.custom_minimum_size.y=clampf(panel_body.get_combined_minimum_size().y,24.,maxf(24.,limit))
	panel_scroll.custom_minimum_size.x=panel_body.get_combined_minimum_size().x
	settings_scroll.custom_minimum_size.y=clampf(settings.get_combined_minimum_size().y,24.,maxf(24.,limit))
	panel.reset_size()
	# Right-aligned at its content's size, so a collapsed panel stays in the corner.
	var needed:=settings_panel.get_combined_minimum_size()
	settings_panel.offset_right=-12.;settings_panel.offset_left=-12.-needed.x;settings_panel.offset_bottom=settings_panel.offset_top+needed.y

func refresh_styles()->void:
	catalog.refresh()
	# Reloaded files get fresh environment copies; production ones never change.
	for key in _environments.keys():
		if not str(key).begins_with("production:"):_environments.erase(key)
	if not catalog.shaders.has(shader_id):shader_id=Catalog.NO_SHADER
	for id in [lighting_id,manual_lighting]:
		if id not in [Catalog.GARDEN,Catalog.WILDS,Catalog.FROM_SHADER] and not catalog.lighting.has(id):
			if lighting_id==id:lighting_id=Catalog.GARDEN
			if manual_lighting==id:manual_lighting=Catalog.GARDEN
	select_shader(shader_id,false)
	refresh_presets()

## A shader with its own lighting selects that lighting too (when `adopt`);
## any other lighting can still be chosen afterwards.
func select_shader(id:String,adopt:=true)->void:
	shader_id=id;shader=catalog.shader_style(id)
	if adopt and shader.lighting!=null:lighting_id=Catalog.FROM_SHADER
	elif lighting_id==Catalog.FROM_SHADER and shader.lighting==null:lighting_id=manual_lighting
	_fill(shader_choice,catalog.shader_choices(),shader_id)
	_fill(lighting_choice,catalog.lighting_choices(shader.lighting),lighting_id)
	_build_shader()
	_apply_lighting()
	Journal.event("look_lab","shader_selected",{"shader":id,"lighting":lighting_id})

func select_lighting(id:String)->void:
	lighting_id=id
	if id!=Catalog.FROM_SHADER:manual_lighting=id
	_fill(lighting_choice,catalog.lighting_choices(shader.lighting),lighting_id)
	_apply_lighting()
	Journal.event("look_lab","lighting_selected",{"lighting":id,"shader":shader_id})

func _fill(choice:OptionButton,items:Array,selected:String)->void:
	choice.clear()
	for item in items:
		choice.add_item(item.label);choice.set_item_metadata(choice.item_count-1,item.id)
		if item.id==selected:choice.select(choice.item_count-1)

func cycle(choice:OptionButton,step:int)->void:
	var id:=str(choice.get_item_metadata(posmod(choice.selected+step,choice.item_count)))
	if choice==shader_choice:select_shader(id)
	else:select_lighting(id)

## Fresh private copies of the shader's materials, so live edits never touch
## the style file or another shader's materials.
func _build_shader()->void:
	active.clear()
	if shader.unit_overlay!=null:active.overlay=shader.unit_overlay.duplicate()
	if shader.ground_material!=null:active.ground=shader.ground_material.duplicate()
	if shader.scene_material!=null:active.scene=shader.scene_material.duplicate()
	if shader.surface_material!=null:active.surface=shader.surface_material.duplicate()
	if shader.outline_material!=null:active.outline=shader.outline_material.duplicate()
	if shader.eye_material!=null:active.eyes=shader.eye_material.duplicate()
	_surface_copies.clear()
	pixel_size=shader.pixel_size
	if shader.post_shader!=null:
		var material:=ShaderMaterial.new();material.shader=shader.post_shader
		for name in shader.post_parameters:material.set_shader_parameter(name,shader.post_parameters[name])
		active.post=material
	_show_settings()
	_show_shader()

## Builds the settings panel from the current private copies (their current
## values), e.g. after a preset changed them.
func _show_settings()->void:
	var entries:Array=[]
	for pair in [["Surfaces","surface"],["Outline","outline"],["Unit overlay","overlay"],["Ground","ground"],["Scene pass","scene"],["Eyes","eyes"],["Post-process","post"]]:
		if active.get(pair[1]) is ShaderMaterial:entries.append({"title":pair[0],"key":pair[1],"material":active[pair[1]],"post":pair[1]=="post"})
	var extras:Array=[]
	if shader.pixel_size>1:extras.append({"title":"Pixel art","key":"pixel_art","name":"pixel_size","value":pixel_size,"min":1,"max":8,"apply":func(value):pixel_size=value;_show_shader()})
	settings.show_materials(entries,extras)
	settings_panel.visible=panels_visible and not settings.sections.is_empty()
	_fit_panels()

func _show_shader()->void:
	var on:=not comparing
	cast.set_overlay(active.get("overlay") if on else null)
	ground.material_override=active.get("ground") if on else null
	scene_pass.material_override=active.get("scene") if on else null;scene_pass.visible=scene_pass.material_override!=null
	view_box.stretch_shrink=pixel_size if on else 1
	_frame_camera()
	_apply_surfaces()
	eyes.show(cast,active.get("eyes") if on else null)
	post.material=active.get("post") if on else null;post.visible=post.material!=null
	# Post-process and scene-pass shaders may line up with the enlarged pixels.
	for key in ["post","scene"]:
		if active.get(key) is ShaderMaterial:active[key].set_shader_parameter("lab_pixel_size",view_box.stretch_shrink)
	var spells:Array=shader.spell_values() if on else [{},{}]
	cast.configure_spells(spells[0],spells[1])
	_show_status()

func _apply_lighting()->void:
	var look:Lighting=catalog.lighting_style(Catalog.GARDEN) if comparing else catalog.lighting_style(lighting_id,shader)
	lit=look
	atmosphere.environment=_environment_for(look)
	sun.light_color=look.sun_color;sun.light_energy=look.sun_energy;sun.rotation_degrees=look.sun_rotation_degrees
	sun.shadow_enabled=look.sun_shadows;sun.shadow_opacity=look.sun_shadow_opacity;sun.shadow_bias=look.shadow_bias;sun.shadow_blur=look.shadow_blur
	sun.light_angular_distance=look.sun_angular_distance;sun.directional_shadow_mode=look.shadow_mode;sun.directional_shadow_max_distance=look.shadow_max_distance
	fill.visible=look.fill_enabled;fill.light_color=look.fill_color;fill.light_energy=look.fill_energy;fill.rotation_degrees=look.fill_rotation_degrees;fill.shadow_enabled=false
	fill.light_cull_mask=1<<(Cast.UNIT_LAYER-1) if look.fill_units_only else 0xFFFFF
	var atlas:int=look.shadow_atlas_size if look.shadow_atlas_size>0 else int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size",4096))
	RenderingServer.directional_shadow_atlas_set_size(atlas,bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits",true)))
	var quality:int=look.soft_shadow_quality if look.soft_shadow_quality>=0 else int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality",2))
	RenderingServer.directional_soft_shadow_filter_set_quality(quality as RenderingServer.ShadowQuality)
	view.msaa_3d=(look.msaa if look.msaa>=0 else int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d",0))) as Viewport.MSAA
	_apply_surfaces()
	_show_status()

## Replaces the standard materials on units, props and the ground with private
## copies: the shader style's surface material (with its outline pass) if it
## has one, otherwise toon copies when the lighting asks for cel shading.
## Holding Tab, or neither, restores the originals; shared game materials are
## never edited.
func _apply_surfaces()->void:
	for entry in _cel_restore:
		if not is_instance_valid(entry[0]):continue
		if entry[1]<0:entry[0].material_override=entry[2]
		else:entry[0].set_surface_override_material(entry[1],entry[2])
	_cel_restore.clear()
	if comparing or lit==null:return
	var custom:ShaderMaterial=active.get("surface")
	if custom==null and not lit.cel_shading:return
	for node in cast.surfaces()+[ground]:
		var outlined:bool=node!=ground
		if node!=ground and node.material_override is BaseMaterial3D:
			var swap:=_replacement(node.material_override,custom,outlined)
			if swap!=null:_cel_restore.append([node,-1,node.material_override]);node.material_override=swap
			continue
		if not node is MeshInstance3D or node.mesh==null:continue
		for i in node.get_surface_override_material_count():
			var current:Material=node.get_surface_override_material(i)
			var base:Material=current if current!=null else node.mesh.surface_get_material(i)
			if not base is BaseMaterial3D:continue
			var swap:=_replacement(base,custom,outlined)
			if swap!=null:_cel_restore.append([node,i,current]);node.set_surface_override_material(i,swap)

func _replacement(base:BaseMaterial3D,custom:ShaderMaterial,outlined:bool)->Material:
	if base.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:return null
	if custom==null:return _toon(base,lit.cel_softness)
	if base.transparency not in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]:return null
	var key:="%d:%s"%[base.get_instance_id(),outlined]
	if not _surface_copies.has(key):
		var copy:ShaderMaterial=custom.duplicate();_fill_material(copy,base)
		if outlined and active.get("outline") is ShaderMaterial:
			var edge:ShaderMaterial=active.outline.duplicate();_fill_material(edge,base);copy.next_pass=edge
		_surface_copies[key]=copy
	return _surface_copies[key]

## The material_* uniforms carry each original material's own look.
func _fill_material(target:ShaderMaterial,base:BaseMaterial3D)->void:
	var glow:Color=base.emission*base.emission_energy_multiplier if base.emission_enabled else Color.BLACK
	target.set_shader_parameter("material_albedo",base.albedo_color)
	target.set_shader_parameter("material_texture",base.albedo_texture)
	target.set_shader_parameter("material_uv_scale",base.uv1_scale)
	target.set_shader_parameter("material_uv_offset",base.uv1_offset)
	target.set_shader_parameter("material_alpha_scissor",base.alpha_scissor_threshold if base.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.)
	target.set_shader_parameter("material_vertex_colour",base.vertex_color_use_as_albedo)
	target.set_shader_parameter("material_emission",Vector3(glow.r,glow.g,glow.b))

## Live settings edit the panel's template materials; pass them on to every copy.
func _sync_surface_copies()->void:
	for copy in _surface_copies.values():
		_copy_settings(active.get("surface"),copy)
		if copy.next_pass!=null:_copy_settings(active.get("outline"),copy.next_pass)

static func _copy_settings(from:ShaderMaterial,to:ShaderMaterial)->void:
	if from==null:return
	for uniform in from.shader.get_shader_uniform_list():
		var name:String=uniform.name
		if not name.begins_with(Settings.MATERIAL_PREFIX) and not name.begins_with(Settings.LAB_PREFIX):to.set_shader_parameter(name,from.get_shader_parameter(name))

func _toon(material:BaseMaterial3D,softness:float)->BaseMaterial3D:
	if not _cel_copies.has(material):_cel_copies[material]=material.duplicate()
	var copy:BaseMaterial3D=_cel_copies[material]
	# Godot's toon diffuse uses roughness as the width of the light edge.
	copy.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON;copy.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	copy.roughness=softness;copy.roughness_texture=null;copy.metallic_specular=0.;copy.metallic=0.
	return copy

## One private Environment copy per lighting, kept until Refresh. Rebuilding
## skies on every switch leaks their radiance textures in GL Compatibility.
func _environment_for(look:Lighting)->Environment:
	if look.environment==null and look!=catalog.lighting_style(Catalog.GARDEN):return _environment_for(catalog.lighting_style(Catalog.GARDEN))
	var key:=look.key()
	if not _environments.has(key):_environments[key]=look.environment.duplicate(true)
	return _environments[key]

func set_comparing(on:bool)->void:
	comparing=on;_apply_lighting();_show_shader()

func reset_shader_settings()->void:
	_build_shader();_message="Shader settings reset to the style file."; _show_status()

## Copies the current shader settings as .tres lines and returns them.
func copy_shader_settings()->String:
	var text:=settings.export_text()
	DisplayServer.clipboard_set(text)
	_message="Copied shader settings to the clipboard; paste them into the shader style's .tres." if not text.is_empty() else "No shader settings to copy."
	_show_status()
	return text

## The current shader, lighting and every shown shader setting as a preset.
func export_preset(name:="")->Dictionary:
	var label:=name.strip_edges() if not name.strip_edges().is_empty() else (shader.display_name if not shader.display_name.is_empty() else "Game look")
	return Presets.capture(label,shader_id,lighting_id,settings.sections)

func preset_text(name:="")->String:
	return Presets.to_text(export_preset(name))

## Saves the current settings as a preset file in `preset_folder` (replacing
## one of the same name) and returns its path, or "" if it was not written.
func save_preset(name:="")->String:
	var preset:=export_preset(name)
	var error:Array=[]
	var path:=Presets.save(preset_folder,preset,error)
	_message="Saved preset \"%s\" to %s."%[preset.name,path] if not path.is_empty() else "Preset not saved: "+str(error[0])
	Journal.event("look_lab","preset_saved",{"preset":preset.name,"shader":shader_id,"lighting":lighting_id,"saved":not path.is_empty()})
	refresh_presets(path)
	preset_name.release_focus()
	_show_status()
	return path

func copy_preset()->String:
	var text:=preset_text(preset_name.text)
	DisplayServer.clipboard_set(text)
	_message="Copied the current settings as a preset; paste the text to share it, and use Paste preset to load one."
	_show_status()
	return text

func paste_preset()->bool:
	return import_preset_text(DisplayServer.clipboard_get())

func load_selected_preset()->bool:
	var path:Variant=preset_choice.get_item_metadata(preset_choice.selected) if preset_choice.selected>=0 else null
	return load_preset_file(path) if path is String else _preset_failed("no saved preset is selected.")

func load_preset_file(path:String)->bool:
	var parsed:=Presets.read(path)
	if parsed.has("error"):return _preset_failed(parsed.error)
	return _load_preset(parsed.preset)

## Loads preset text: selects its shader and lighting, then sets its values
## over the style file's. Returns false, changing nothing, if it cannot be used.
func import_preset_text(text:String)->bool:
	var parsed:=Presets.parse(text)
	if parsed.has("error"):return _preset_failed(parsed.error)
	return _load_preset(parsed.preset)

func _load_preset(preset:Dictionary)->bool:
	var id:String=preset.shader
	if id!=Catalog.NO_SHADER and not catalog.shaders.has(id):
		return _preset_failed("it needs shader %s, which is not in developer_arena/look_styles/ (try Refresh styles)."%id)
	select_shader(id)
	var skipped:PackedStringArray=[]
	var wanted:String=preset.get("lighting","")
	if not wanted.is_empty():
		if catalog.lighting_choices(shader.lighting).any(func(item):return item.id==wanted):select_lighting(wanted)
		else:skipped.append("lighting %s (not found)"%wanted)
	skipped.append_array(Presets.apply(preset,settings.sections))
	_sync_surface_copies()
	_show_settings()
	_show_shader()
	var name:=str(preset.get("name",""))
	_message="Loaded preset \"%s\"."%name+(" Skipped: "+", ".join(skipped) if not skipped.is_empty() else "")
	Journal.event("look_lab","preset_loaded",{"preset":name,"shader":id,"lighting":lighting_id,"skipped":skipped.size()})
	_show_status()
	return true

func _preset_failed(reason:String)->bool:
	_message="Preset not loaded: "+reason
	Journal.event("look_lab","preset_rejected",{"reason":reason.left(160)})
	_show_status()
	return false

func _show_status()->void:
	if lit==null:return
	var lines:PackedStringArray=["Lighting: "+lit.display_name,"Shader: "+(shader.display_name if not shader.display_name.is_empty() else "None (game materials)")]
	for text in [lit.notes,shader.notes]:
		if not text.strip_edges().is_empty():lines.append(text)
	notes.text="\n".join(lines)
	var info:PackedStringArray=["Styles found: %d lighting, %d shader%s"%[catalog.lighting.size(),catalog.shaders.size()," · PAUSED" if paused else ""]]
	if comparing:info.append("Showing the game look (release Tab)")
	if not _message.is_empty():info.append(_message)
	info.append_array(catalog.issues)
	for issue in preset_issues:info.append("Preset skipped: "+issue)
	status.text="\n".join(info)
	# Wrapped text has its height only after layout; size the panels then.
	_fit_panels.call_deferred()

func _frame_camera()->void:
	var shot:Dictionary=CAMERAS[clampi(camera_choice.selected,0,CAMERAS.size()-1)]
	var target:Vector3=cast.bloom.model.position+Vector3(0,.7,0) if shot.follow else Vector3.ZERO
	camera.size=shot.size;camera.position=target+shot.offset;camera.look_at(target)
	# Snap to whole pixels so still scenery holds steady as the camera follows.
	var shrink:=view_box.stretch_shrink
	if shrink>1 and view.size.y>0:
		var texel:=camera.size/float(view.size.y)
		var local:=camera.basis.inverse()*camera.position
		local.x=roundf(local.x/texel)*texel;local.y=roundf(local.y/texel)*texel
		camera.position=camera.basis*local

func _process(delta:float)->void:
	if not paused:cast.step(delta)
	if CAMERAS[clampi(camera_choice.selected,0,CAMERAS.size()-1)].follow:_frame_camera()

func _unhandled_input(event:InputEvent)->void:
	var key:=event as InputEventKey
	if key==null or key.echo:return
	if key.keycode==KEY_TAB:
		set_comparing(key.pressed);get_viewport().set_input_as_handled();return
	if not key.pressed:return
	match key.keycode:
		KEY_Z:cycle(lighting_choice,-1)
		KEY_X:cycle(lighting_choice,1)
		KEY_Q:cycle(shader_choice,-1)
		KEY_E:cycle(shader_choice,1)
		KEY_SPACE:paused=not paused;_show_status()
		KEY_PERIOD:paused=true;cast.step(1./60.);_show_status()
		KEY_R:refresh_styles()
		KEY_H:panels_visible=not panels_visible;panel.visible=panels_visible;settings_panel.visible=panels_visible and not settings.sections.is_empty()
		KEY_1,KEY_2,KEY_3:camera_choice.select(key.keycode-KEY_1);_frame_camera()
		_:return
	get_viewport().set_input_as_handled()
