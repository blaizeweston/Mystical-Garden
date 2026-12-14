extends VBoxContainer
## Two private worlds, one deterministic clock, independent style layers.
const Catalog=preload("res://developer_arena/enemy_style_catalog.gd")
const Fixtures={"nightbloom":preload("res://developer_arena/nightbloom_exhibit.gd"),"brambleknot":preload("res://developer_arena/brambleknot_exhibit.gd"),"huskwhorl":preload("res://developer_arena/huskwhorl_exhibit.gd"),"cinderbole":preload("res://developer_arena/cinderbole_exhibit.gd"),"thornweft":preload("res://developer_arena/thornweft_exhibit.gd"),"mouldmass":preload("res://developer_arena/mouldmass_exhibit.gd"),"blightbell":preload("res://developer_arena/blightbell_exhibit.gd"),"pollenveil":preload("res://developer_arena/pollenveil_exhibit.gd"),"mantlefern":preload("res://developer_arena/mantlefern_exhibit.gd"),"coilpod":preload("res://developer_arena/coilpod_exhibit.gd"),"sporemidden":preload("res://developer_arena/husk_exhibit.gd"),"chorusreed":preload("res://developer_arena/cantor_exhibit.gd"),"rootwrought_colossus":preload("res://developer_arena/windfall_exhibit.gd"),"wiltshade":preload("res://developer_arena/wiltshade_exhibit.gd"),"hookthief":preload("res://developer_arena/hookthief_exhibit.gd"),"gravegraft":preload("res://developer_arena/gravegraft_exhibit.gd"),"lanternmaw":preload("res://developer_arena/lanternmaw_exhibit.gd"),"seamroot":preload("res://developer_arena/seamroot_exhibit.gd")}
const FRAME:=1./60.
var world:Node
var workbench:Control
var styles=Catalog.new()
var enemy:=OptionButton.new()
var action:=OptionButton.new()
var shader_choice:=OptionButton.new()
var particle_choice:=OptionButton.new()
var camera_choice:=OptionButton.new()
var repeat:=CheckButton.new()
var clock_label:=Label.new()
var status:=Label.new()
var panels:Array[Dictionary]=[]
var clock:=0.
var running:=false
var loaded:=false
var _selection:Dictionary={"shader":"production","particle":"production"}
var _fixture_id:="nightbloom"
var _action_id:="idle"

func setup(panel:Control)->void:
	world=panel.world;workbench=panel
	var about:=Label.new();about.text="Private presentation comparison · no combat outcomes or saves";about.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(about)
	var grid:=GridContainer.new();grid.columns=4;add_child(grid)
	grid.add_theme_constant_override("h_separation",10)
	for row in [["Enemy",enemy],["Animation / Action",action],["Shader Style",shader_choice],["Particle Style",particle_choice],["Camera",camera_choice]]:
		var label:=Label.new();label.text=row[0];grid.add_child(label);row[1].size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_child(row[1])
	for key in Fixtures:
		enemy.add_item(key.capitalize());enemy.set_item_metadata(enemy.item_count-1,key)
	for text in ["Gameplay camera","Close inspection","Body detail"]:camera_choice.add_item(text)
	var transport:=HFlowContainer.new();add_child(transport)
	panel.command(transport,"Play / restart",func():seek(0.);running=true)
	panel.command(transport,"Pause / resume",func():running=not running)
	panel.command(transport,"Step 1/60 s",func():running=false;seek(clock+FRAME))
	panel.command(transport,"Step back",func():running=false;seek(clock-FRAME))
	panel.command(transport,"Reset styles",func():_selection={"shader":"production","particle":"production"};_populate_styles();_apply_styles())
	panel.command(transport,"Refresh styles",refresh_styles)
	repeat.text="Repeat";repeat.button_pressed=true;transport.add_child(repeat)
	add_child(clock_label)
	var comparison:=HBoxContainer.new();comparison.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(comparison)
	for caption in ["Production baseline","Selected styles"]:
		var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;comparison.add_child(column)
		var label:=Label.new();label.text=caption;column.add_child(label)
		var host:=SubViewportContainer.new();host.stretch=true;host.custom_minimum_size=Vector2(252,245);host.mouse_filter=Control.MOUSE_FILTER_IGNORE;column.add_child(host)
		var viewport:=SubViewport.new();viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED;host.add_child(viewport)
		panels.append({"viewport":viewport})
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(status)
	enemy.item_selected.connect(func(index):_fixture_id=enemy.get_item_metadata(index);_populate_actions();_populate_styles();_rebuild())
	action.item_selected.connect(func(index):_action_id=action.get_item_metadata(index);_populate_styles();_apply_styles();running=false;seek(0.))
	shader_choice.item_selected.connect(func(index):_selection.shader=shader_choice.get_item_metadata(index);_apply_styles())
	particle_choice.item_selected.connect(func(index):_selection.particle=particle_choice.get_item_metadata(index);_apply_styles())
	camera_choice.item_selected.connect(func(_index):_frame_cameras();seek(clock))
	_populate_actions();refresh_styles();visibility_changed.connect(_visibility)
	get_viewport().size_changed.connect(_fit_workbench)
	_visibility()

func authorized()->bool:
	return is_instance_valid(world) and world.is_practice_world() and world.developer_tuning.authorized(world)

func _populate_actions()->void:
	action.clear()
	for key in Fixtures[_fixture_id].ACTIONS:
		action.add_item(Fixtures[_fixture_id].ACTIONS[key]);action.set_item_metadata(action.item_count-1,key)
	_action_id=str(action.get_item_metadata(0));action.select(0)

func _populate_styles()->void:
	for layer in ["shader","particle"]:
		var choice:OptionButton=shader_choice if layer=="shader" else particle_choice;choice.clear()
		var selection_index:=0
		for item in styles.choices(layer,_fixture_id,_action_id):
			choice.add_item(item.label);var index:=choice.item_count-1;choice.set_item_metadata(index,item.id)
			if item.id==_selection[layer]:selection_index=index
		choice.select(selection_index);_selection[layer]=choice.get_item_metadata(selection_index)
	status.text="Styles discovered: %d. Defaults and Off are independent."%styles.entries.size()
	if _fixture_id=="brambleknot":status.text="Brambleknot uses the baked bark material. No separate shader or particle layer; the mat and longer brake are visual-only studies."
	if _fixture_id=="huskwhorl":status.text="Huskwhorl uses its imported seed and crescents. Shader styles control teal strands and seed fissures; there is no independent particle layer."
	if _fixture_id=="cinderbole":status.text="Cinderbole: the shader controls masked coal-bed/fissure glow; the independent particle style controls live crown, footsteps and rupture motes."
	if _fixture_id=="thornweft":status.text="Thornweft uses baked bark and a live path mesh. Straight, arc and wave show the opening, advancing strand, hold and harmless recovery."
	if _fixture_id=="mouldmass":status.text="Mouldmass · Off removes wet highlights. The rush stays centered for inspection. No particle layer."
	if _fixture_id=="sporemidden":status.text="The Husk · Study flight here. Combat resolves the Stalkling’s landing on release. Off removes the glow."
	if _fixture_id=="chorusreed":status.text="The Cantor · High, low and lead in sequence. Off removes the glow. Combat supplies the sound waves."
	if _fixture_id=="rootwrought_colossus":status.text="The Windfall · Compare the stride, sweep and planted slam. Off removes the amber glow. The wave belongs to live combat."
	if _fixture_id=="wiltshade":status.text="Wiltshade · Follow the ivory lily through the exchange. Off removes the vein glow. No particle layer."
	if _fixture_id=="hookthief":status.text="Hookthief · Compare the grab, withdrawn drop, loaded stride and rake. Off removes the glow. No particle layer."
	if _fixture_id=="gravegraft":status.text="Gravegraft · Follow the amber drop, the transfer and the folding shelves. Off removes the glow. No particle layer."
	if _fixture_id=="lanternmaw":status.text="Lanternmaw · Compare the false moss, swelling lure and separate bite. Off removes the glow. No particle layer."
	if _fixture_id=="seamroot":status.text="Seamroot · In-place crawl, emergence and separate lash. Shader controls copper highlights. No particle layer."
	if _fixture_id=="coilpod":status.text="Coilpod · Watch the plates part, one vine strike, then the exposed kernel. Shader controls the seam and active tendril."
	if _fixture_id=="mantlefern":status.text="Mantlefern · The arch spreads, holds, buckles and gathers. Shader controls gold flecks and violet light. No separate particles."
	if _fixture_id=="pollenveil":status.text="Pollenveil · Select a strain to watch the roots settle and petals open. Shader controls glow. Particles control pollen."
	if _fixture_id=="blightbell":status.text="Blightbell · Shader controls the glow. Particles show a single reference arc. Live pools use the encounter timing."
	if not styles.issues.is_empty():status.text+="\n"+"\n".join(styles.issues)

func refresh_styles()->void:
	if not authorized():return
	styles.refresh();_populate_styles();_apply_styles()

func _visibility()->void:
	if is_visible_in_tree() and authorized():
		_fit_workbench()
		if not loaded:_rebuild()
	else:
		_clear()
		if is_instance_valid(workbench):
			workbench.custom_minimum_size.x=560.;workbench.size.x=560.

func _fit_workbench()->void:
	if not is_visible_in_tree() or not authorized():return
	workbench.custom_minimum_size.x=clampf(workbench.get_viewport_rect().size.x-28.,560.,1040.)
	workbench.size.x=workbench.custom_minimum_size.x

func _clear()->void:
	running=false;loaded=false
	for item in panels:
		item.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		if is_instance_valid(item.get("root")):item.root.free()
		item.erase("root");item.erase("camera");item.erase("fixture")

func _rebuild()->void:
	_clear()
	if not authorized() or not is_visible_in_tree():return
	for item in panels:
		var scene:=Node3D.new();item.viewport.add_child(scene);item.root=scene
		var environment:=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("#101618");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color("#b9cce7");environment.ambient_light_energy=.37
		var atmosphere:=WorldEnvironment.new();atmosphere.environment=environment;scene.add_child(atmosphere)
		var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52,-26,0);sun.light_color=Color("#fff0d7");sun.light_energy=.69;sun.shadow_enabled=true;scene.add_child(sun)
		var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(26,26);var material:=StandardMaterial3D.new();material.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png");material.albedo_color=Color("#71857c");material.uv1_scale=Vector3(7.6,7.6,1);material.roughness=.98;plane.material=material;ground.mesh=plane;ground.position.y=-.011;scene.add_child(ground)
		var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.current=true;scene.add_child(camera);item.camera=camera
		var fixture:Node3D=Fixtures[_fixture_id].new();scene.add_child(fixture);item.fixture=fixture
		item.viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	loaded=true;_frame_cameras();_apply_styles();seek(0.)

func _frame_cameras()->void:
	if not loaded:return
	for item in panels:
		var at:=Vector3(0,1.,0.) if camera_choice.selected==2 else Vector3(0,.55,1.0)
		if _fixture_id=="mouldmass":at=Vector3(0,.15,0)
		if _fixture_id=="sporemidden":at=Vector3(0,1.,.18)
		if _fixture_id=="chorusreed":at=Vector3(0,1.,.05)
		if _fixture_id=="rootwrought_colossus":at=Vector3(0,1.22,.25)
		if _fixture_id=="wiltshade":at=Vector3(0,.99,0)
		if _fixture_id=="hookthief":at=Vector3(.22,.5,.04)
		if _fixture_id=="gravegraft":at=Vector3(.83,.91,.08)
		if _fixture_id=="lanternmaw":at=Vector3(.47,.96,0.)
		if _fixture_id=="seamroot":at=Vector3(.54,.84,0.)
		if _fixture_id=="coilpod":at=Vector3(0,.91,.56)
		if _fixture_id=="mantlefern":at=Vector3(0,1.23,.55)
		if _fixture_id=="pollenveil":at=Vector3(0,1.,0.)
		if _fixture_id=="blightbell":at=Vector3(.44,1.45,.2)
		item.camera.position=at+Vector3(3.3,14,14) if camera_choice.selected==0 else at+Vector3(3.05,3.45,6.8)
		item.camera.look_at(at);item.camera.size=[16.5,5.1,3.9][camera_choice.selected] if _fixture_id in ["mantlefern","rootwrought_colossus","sporemidden"] else [16.5,4.8,3.1][camera_choice.selected]

func _apply_styles()->void:
	if not loaded or not authorized():return
	panels[0].fixture.configure_styles({},{});panels[1].fixture.configure_styles(styles.values(_selection.shader),styles.values(_selection.particle));seek(clock)

func seek(time:float)->void:
	if not loaded or not authorized():return
	clock=clampf(time,0.,panels[0].fixture.duration(_action_id))
	for item in panels:item.fixture.seek(_action_id,clock)
	clock_label.text="%0.3f s · frame %d · %s"%[clock,roundi(clock/FRAME),"playing" if running else "paused"]

func _process(delta:float)->void:
	if not running or not loaded:return
	if not authorized():_clear();return
	var end:float=panels[0].fixture.duration(_action_id)
	if clock+delta>=end:
		if repeat.button_pressed:seek(fposmod(clock+delta,end))
		else:running=false;seek(end)
	else:seek(clock+delta)
