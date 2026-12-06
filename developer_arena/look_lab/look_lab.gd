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
var post:=ColorRect.new()
var panel:=PanelContainer.new()
var settings_panel:=PanelContainer.new()
var settings:=Settings.new()
var settings_scroll:=ScrollContainer.new()
var lighting_choice:=OptionButton.new()
var shader_choice:=OptionButton.new()
var camera_choice:=OptionButton.new()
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
var _environments:Dictionary={}
var _message:=""

func _ready()->void:
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.near=.05;camera.far=200.;camera.current=true;add_child(camera)
	add_child(atmosphere);add_child(sun);fill.name="UnitFill";add_child(fill)
	var plane:=PlaneMesh.new();plane.size=Vector2(40,40)
	var soil:=StandardMaterial3D.new();soil.albedo_texture=GROUND_TEXTURE;soil.albedo_color=Color("#71857c");soil.uv1_scale=Vector3(11.7,11.7,1);soil.roughness=.98
	plane.material=soil;ground.mesh=plane;ground.name="Ground";ground.position.y=-.011;add_child(ground)
	cast=Cast.new();cast.name="Cast";add_child(cast)
	_build_ui()
	refresh_styles()
	_frame_camera()
	Journal.event("look_lab","opened",{"lighting":catalog.lighting.size(),"shaders":catalog.shaders.size(),"issues":catalog.issues.size()})

func _build_ui()->void:
	var effects:=CanvasLayer.new();effects.layer=1;add_child(effects)
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);post.mouse_filter=Control.MOUSE_FILTER_IGNORE;post.hide();effects.add_child(post)
	var overlay:=CanvasLayer.new();overlay.layer=10;add_child(overlay)
	for box in [panel,settings_panel]:
		var background:=StyleBoxFlat.new();background.bg_color=Color(.07,.09,.08,.86);background.border_color=Color("#69784c");background.set_border_width_all(1);background.set_content_margin_all(10.)
		box.add_theme_stylebox_override("panel",background);overlay.add_child(box)
	panel.position=Vector2(12,12)
	var body:=VBoxContainer.new();panel.add_child(body)
	var title:=Label.new();title.text="Look Lab";body.add_child(title)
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
	for label in [notes,status]:label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.custom_minimum_size.x=370.;body.add_child(label)
	var help:=Label.new();help.text=HELP;help.add_theme_font_size_override("font_size",11);help.modulate=Color(1,1,1,.7);body.add_child(help)
	# Settings sit top right, sized to their content and scrolling when a
	# shader has more uniforms than fit on screen.
	settings_panel.anchor_left=1.;settings_panel.anchor_right=1.
	settings_panel.offset_left=-352.;settings_panel.offset_right=-12.;settings_panel.offset_top=12.
	settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;settings_panel.add_child(settings_scroll)
	settings.size_flags_horizontal=Control.SIZE_EXPAND_FILL;settings_scroll.add_child(settings)
	get_viewport().size_changed.connect(_fit_settings)

func _fit_settings()->void:
	var limit:=get_viewport().get_visible_rect().size.y-48.
	settings_scroll.custom_minimum_size.y=clampf(settings.get_combined_minimum_size().y,24.,maxf(24.,limit))
	settings_panel.offset_bottom=settings_panel.offset_top;settings_panel.reset_size()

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
	if shader.post_shader!=null:
		var material:=ShaderMaterial.new();material.shader=shader.post_shader
		for name in shader.post_parameters:material.set_shader_parameter(name,shader.post_parameters[name])
		active.post=material
	var entries:Array=[]
	for pair in [["Unit overlay","overlay"],["Ground","ground"],["Post-process","post"]]:
		if active.get(pair[1]) is ShaderMaterial:entries.append({"title":pair[0],"material":active[pair[1]],"post":pair[1]=="post"})
	settings.show_materials(entries)
	settings_panel.visible=panels_visible and not entries.is_empty()
	_fit_settings()
	_show_shader()

func _show_shader()->void:
	var on:=not comparing
	cast.set_overlay(active.get("overlay") if on else null)
	ground.material_override=active.get("ground") if on else null
	post.material=active.get("post") if on else null;post.visible=post.material!=null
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
	get_viewport().msaa_3d=(look.msaa if look.msaa>=0 else int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d",0))) as Viewport.MSAA
	_show_status()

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
	status.text="\n".join(info)

func _frame_camera()->void:
	var shot:Dictionary=CAMERAS[clampi(camera_choice.selected,0,CAMERAS.size()-1)]
	var target:Vector3=cast.bloom.model.position+Vector3(0,.7,0) if shot.follow else Vector3.ZERO
	camera.size=shot.size;camera.position=target+shot.offset;camera.look_at(target)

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
