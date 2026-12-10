extends Window
signal applied
const Settings=preload("res://app_settings.gd")
const Style = preload("res://root_ui.gd")
const GardenHud = preload("res://ui/gameplay/garden_hud.gd")
const GARDEN_PREVIEW = preload("res://assets/ui/title_garden_awakened.webp")
const WINDOW_SIZE := Vector2i(880, 660)
const PANEL_EDGE := Color("#594431")
const PANEL_INK := Color("#f2e6d5")
const MUTED_INK := Color("#c4af9b")
const BRASS := Color("#deb580")
var pages: TabContainer
var settings_body: BoxContainer
var categories: VBoxContainer
var category_picker: OptionButton
var dialog_heading: Label
var category_buttons: Array[Button] = []
var display_columns: BoxContainer
var preview_hud: GardenHud
var preview_description: Label
var window_mode: OptionButton
var model: RefCounted
var draft: Dictionary={}
var binding_buttons: Dictionary={}
var pending_action: String=""
var pending_slot: int=-1
var notice: Label
var vsync: CheckBox
var indicator: CheckBox
var fps: OptionButton
var garden_hud: OptionButton
var display_hint: Label
var master: HSlider
var effects: HSlider
var music: HSlider
var heart_opacity: HSlider
var canopy_opacity: HSlider
var ambience: HSlider
var developer_context: Node
var developer_title := false
var cancel_caption := "Cancel"
var developer_controls: VBoxContainer
func _ready() -> void:
 title = "Settings"
 size = WINDOW_SIZE
 min_size = Vector2i(400, 250)
 transient = true
 exclusive = true
 close_requested.connect(cancel)
 get_tree().root.size_changed.connect(fit_to_viewport)
 theme = make_settings_theme()

 var frame := PanelContainer.new()
 add_child(frame)
 frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 frame.add_theme_stylebox_override("panel", Style.flat_style(Color("#181411"), PANEL_EDGE, 1, 10, 13))
 var box := VBoxContainer.new()
 box.add_theme_constant_override("separation", 10)
 frame.add_child(box)
 dialog_heading = heading(box, "Settings", 29)
 box.add_child(HSeparator.new())

 settings_body = BoxContainer.new()
 settings_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
 settings_body.add_theme_constant_override("separation", 12)
 box.add_child(settings_body)
 categories = VBoxContainer.new()
 categories.custom_minimum_size.x = 128
 categories.add_theme_constant_override("separation", 5)
 settings_body.add_child(categories)
 category_picker = OptionButton.new()
 category_picker.tooltip_text = "Settings section"
 category_picker.item_selected.connect(func(index): pages.current_tab = index)
 settings_body.add_child(category_picker)
 pages = TabContainer.new()
 pages.name = "SettingsCategories"
 pages.tabs_visible = false
 pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
 pages.add_theme_stylebox_override("panel", Style.flat_style(Color("#1c1713"), PANEL_EDGE, 1, 6, 6))
 settings_body.add_child(pages)

 var gameplay:=add_page(pages,"Gameplay")
 indicator=check(gameplay,"Show aim direction indicator")
 set_meta("garden_motion_toggle",check(gameplay,"Animate Garden wind, water and fauna"))
 set_meta("garden_cinematic_toggle",check(gameplay,"Play Garden growth scenes"))
 heart_opacity=slider(gameplay,"Heart, trunk and roots opacity")
 canopy_opacity=slider(gameplay,"Worldheart canopy opacity")
 developer_controls = preload("res://developer_settings.gd").new()
 developer_controls.context = developer_context
 developer_controls.settings = self
 developer_controls.title_menu = developer_title
 gameplay.add_child(developer_controls)

 build_display(add_page(pages, "Display"))

 var audio:=add_page(pages,"Audio")
 audio.add_theme_constant_override("separation",12)
 master=slider(audio,"Master volume")
 effects=slider(audio,"Sound effects volume")
 music=slider(audio,"Music volume")
 ambience=slider(audio,"Ambience volume")

 var controls:=add_page(pages,"Controls")
 var grid:=GridContainer.new()
 grid.columns=3
 grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation",10)
 grid.add_theme_constant_override("v_separation",13)
 var binding_margin:=MarginContainer.new()
 binding_margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 for side in ["left","top","right","bottom"]:
  binding_margin.add_theme_constant_override("margin_"+side,8)
 controls.add_child(binding_margin)
 binding_margin.add_child(grid)
 for text in ["Action","Primary","Alternate"]:label(grid,text)
 for action in Settings.ACTIONS:
  label(grid,Settings.ACTIONS[action]);binding_buttons[action]=[]
  for slot in 2:
   var bind:=Button.new()
   grid.add_child(bind)
   bind.custom_minimum_size = Vector2(82, 34)
   bind.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   bind.pressed.connect(func():capture_binding(action,slot))
   preload("res://menu_button_roots.gd").attach(bind,func():return draft.get("ambient_motion",true))
   binding_buttons[action].append(bind)
 label(controls,"Select a binding, then press a key or mouse button. Esc cancels. Backspace clears.")
 button(controls,"Reset Controls",func():draft.bindings=Settings.defaults().bindings;refresh_bindings())
 add_page(pages,"Diagnostics").add_child(preload("res://diagnostics_panel.gd").new())
 var category_group := ButtonGroup.new()
 for index in pages.get_tab_count():
  var category := Button.new()
  category.text = pages.get_tab_title(index)
  category_picker.add_item(category.text)
  category.toggle_mode = true
  category.button_group = category_group
  category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  category.alignment = HORIZONTAL_ALIGNMENT_LEFT
  category.custom_minimum_size.y = 35
  category.pressed.connect(func(): pages.current_tab = index)
  categories.add_child(category)
  category_buttons.append(category)
 pages.tab_changed.connect(sync_category)
 pages.current_tab = 1
 sync_category(1)
 size_changed.connect(adapt_layout)
 adapt_layout()

 box.add_child(HSeparator.new())
 notice=label(box,"")
 notice.add_theme_color_override("font_color", MUTED_INK)
 notice.custom_minimum_size.y=22
 var actions:=HBoxContainer.new()
 actions.name="SettingsActions"
 actions.add_theme_constant_override("separation",8)
 box.add_child(actions)
 var restore := button(actions, "Restore Defaults", func(): draft = Settings.defaults();refresh())
 restore.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 actions.add_spacer(false)
 var cancel_button := button(actions, cancel_caption, cancel)
 cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_END
 cancel_button.custom_minimum_size.x = 78
 var apply_button := button(actions, "Apply", save)
 apply_button.size_flags_horizontal = Control.SIZE_SHRINK_END
 apply_button.custom_minimum_size.x = 83
 apply_button.theme_type_variation = &"PrimaryButton"
 hide()
var quality := OptionButton.new()
var shadow_quality := OptionButton.new()
var graphics_controls := {}

func make_settings_theme() -> Theme:
 var palette := Style.make_theme()
 palette.set_color("font_color", "Label", PANEL_INK)
 palette.set_constant("outline_size", "Label", 0)
 for control in ["Button", "OptionButton", "CheckBox"]:
  palette.set_color("font_color", control, PANEL_INK)
  palette.set_color("font_hover_color", control, PANEL_INK)
  palette.set_color("font_pressed_color", control, PANEL_INK)
 for control in ["Button", "OptionButton"]:
  palette.set_stylebox("normal", control, Style.flat_style(Color("#281f18"), PANEL_EDGE, 1, 5, 5))
  palette.set_stylebox("hover", control, Style.flat_style(Color("#382820"), BRASS, 1, 5, 5))
  palette.set_stylebox("pressed", control, Style.flat_style(Color("#382820"), BRASS, 1, 5, 5))
 palette.set_stylebox("normal", "PrimaryButton", Style.flat_style(BRASS, BRASS, 1, 5, 5))
 palette.set_stylebox("hover", "PrimaryButton", Style.flat_style(Color("#f0c99a"), BRASS, 1, 5, 5))
 for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
  palette.set_color(state, "PrimaryButton", Color("#27190f"))
 return palette

func heading(parent: Node, caption: String, font_size: int) -> Label:
 var title_label := label(parent, caption)
 var serif := SystemFont.new()
 serif.font_names = ["Georgia", "Noto Serif", "serif"]
 title_label.add_theme_font_override("font", serif)
 title_label.add_theme_font_size_override("font_size", font_size)
 return title_label

func sync_category(index: int) -> void:
 for i in category_buttons.size():
  category_buttons[i].set_pressed_no_signal(i == index)
 category_picker.select(index)

func adapt_layout() -> void:
 var compact := size.x < 670
 settings_body.vertical = compact
 categories.visible = not compact
 category_picker.visible = compact
 dialog_heading.visible = size.y >= 390
 display_columns.vertical = compact

func build_display(page: VBoxContainer) -> void:
 page.add_theme_constant_override("separation", 10)
 display_columns = BoxContainer.new()
 display_columns.add_theme_constant_override("separation", 18)
 page.add_child(display_columns)
 var screen := VBoxContainer.new()
 screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 screen.add_theme_constant_override("separation", 7)
 display_columns.add_child(screen)
 heading(screen, "Screen", 20)
 label(screen, "Window mode")
 window_mode = OptionButton.new()
 screen.add_child(window_mode)
 window_mode.add_item("Fullscreen")
 window_mode.add_item("Windowed")
 label(screen, "Frame-rate limit")
 fps = OptionButton.new()
 screen.add_child(fps)
 for value in Settings.FPS:
  fps.add_item("Unlimited" if value == 0 else str(value) + " FPS", int(value))
 vsync = check(screen, "VSync")
 label(screen, "Graphics quality")
 screen.add_child(quality)
 for name_value in Settings.Visuals.LEVELS.keys() + ["Custom"]:
  quality.add_item(name_value)
 quality.item_selected.connect(func(index):
  draft.graphics.level = quality.get_item_text(index)
  draft.graphics = Settings.Visuals.normalize(draft.graphics)
  refresh_graphics())
 display_hint = label(screen, "")
 display_hint.add_theme_color_override("font_color", MUTED_INK)
 display_hint.add_theme_font_size_override("font_size", 13)
 build_hud_preview()

 page.add_child(HSeparator.new())
 var graphics := collapsible(page, "Advanced graphics")
 var readability := collapsible(page, "Combat readability")
 graphics_rows(graphics, readability)

func build_hud_preview() -> void:
 var preview := VBoxContainer.new()
 preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 preview.size_flags_stretch_ratio = 1.25
 preview.add_theme_constant_override("separation", 7)
 display_columns.add_child(preview)
 heading(preview, "Garden HUD", 20)
 label(preview, "Layout")
 garden_hud = OptionButton.new()
 garden_hud.name = "GardenHudLayout"
 preview.add_child(garden_hud)
 for layout: String in Settings.GARDEN_HUD_LAYOUTS:
  garden_hud.add_item(Settings.GARDEN_HUD_LAYOUTS[layout])
  garden_hud.set_item_metadata(garden_hud.item_count - 1, layout)
 garden_hud.item_selected.connect(func(_index): refresh_hud_preview())

 var garden_scene := TextureRect.new()
 garden_scene.name = "GardenHudPreview"
 garden_scene.texture = GARDEN_PREVIEW
 garden_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 garden_scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 garden_scene.custom_minimum_size = Vector2(190, 183)
 garden_scene.clip_contents = true
 garden_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
 preview.add_child(garden_scene)
 preview_hud = GardenHud.new()
 preview_hud.theme = Style.make_theme()
 Style.configure_garden_hud(preview_hud)
 preview_hud.storage.mouse_filter = Control.MOUSE_FILTER_IGNORE
 garden_scene.add_child(preview_hud)
 preview_description = label(preview, "")
 preview_description.add_theme_color_override("font_color", MUTED_INK)
 preview_description.add_theme_font_size_override("font_size", 13)

func refresh_hud_preview() -> void:
 var layout: String = garden_hud.get_selected_metadata()
 var inventory: Array = draft.bindings.pack_menu
 var hint := Settings.binding_text(inventory.front() if not inventory.is_empty() else {})
 preview_hud.present(layout, 6, 3, hint)
 preview_description.text = "Actual size · Seeds, Knowledge and Storage" if layout == "ledger" else "Actual size · Storage shortcut"

func collapsible(page: VBoxContainer, caption: String) -> VBoxContainer:
 var disclosure := Button.new()
 disclosure.toggle_mode = true
 disclosure.alignment = HORIZONTAL_ALIGNMENT_LEFT
 disclosure.text = "▸  " + caption
 page.add_child(disclosure)
 var details := VBoxContainer.new()
 details.hide()
 details.add_theme_constant_override("separation", 7)
 page.add_child(details)
 disclosure.toggled.connect(func(open):
  disclosure.text = ("▾  " if open else "▸  ") + caption
  details.visible = open)
 return details

func graphics_rows(page: Control, readability: Control) -> void:
 label(page,"Directional shadows")
 page.add_child(shadow_quality)
 for caption in ["Off","Single shadow map","Detailed shadows"]:shadow_quality.add_item(caption)
 shadow_quality.item_selected.connect(func(index):edit_graphics("shadows",index,true))
 for spec in [["air","Airborne motes",0,150],["mist","Environmental mist",0,150],["flash","Hit and rupture flash intensity",0,100],["fragments","Contact fragment density",40,100],["spectral","Spectral character opacity",40,100]]:
  var key: String=spec[0]
  var atmosphere := key in ["air", "mist"]
  var group := page if atmosphere else readability
  var setting_label := label(group, spec[1])
  var bar := HSlider.new()
  bar.min_value = spec[2];bar.max_value = spec[3];bar.step = 5
  group.add_child(bar)
  graphics_controls[key] = [bar, setting_label, spec[1]]
  bar.value_changed.connect(func(value): edit_graphics(key, value / 100.0, atmosphere))
 for spec in [["damage_numbers","Show damage numbers"],["captions","Show routine combat captions"],["reduced_motion","Reduce motion in the Wilds and on the title screen"]]:
  var key: String=spec[0]
  var toggle:=check(readability,spec[1])
  graphics_controls[key]=[toggle]
  toggle.toggled.connect(func(value):edit_graphics(key,value,false))

func edit_graphics(key: String,value: Variant,custom: bool) -> void:
 draft.graphics[key]=value
 if custom:draft.graphics.level="Custom"
 refresh_graphics()

func refresh_graphics() -> void:
 var values: Dictionary=draft.graphics
 quality.select((Settings.Visuals.LEVELS.keys()+["Custom"]).find(values.level))
 shadow_quality.select(values.shadows)
 for key in graphics_controls:
  var row: Array=graphics_controls[key]
  if row.size()==1:row[0].set_pressed_no_signal(values[key])
  else:
   row[0].set_value_no_signal(roundf(values[key]*100))
   row[1].text="%s   %d%%"%[row[2],roundi(values[key]*100)]

func add_page(pages: TabContainer, page_name: String) -> VBoxContainer:
 var scroll:=ScrollContainer.new()
 scroll.name=page_name
 scroll.follow_focus=true
 pages.add_child(scroll)
 var content:=VBoxContainer.new()
 content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(content)
 return content

func label(parent: Node,text: String) -> Label:
 var value=Label.new();value.text=text;value.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(value);value.custom_minimum_size.x=160;return value
func button(parent: Node,text: String,action: Callable) -> Button:
 var value=Button.new();parent.add_child(value);value.text=text;value.size_flags_horizontal=Control.SIZE_EXPAND_FILL;value.pressed.connect(action)
 preload("res://menu_button_roots.gd").attach(value,func():return draft.get("ambient_motion",true))
 return value
func check(parent: Node,text: String) -> CheckBox:
 var value=CheckBox.new();parent.add_child(value);value.text=text;return value
func slider(parent: Node,text: String) -> HSlider:
 label(parent,text);var value=HSlider.new();parent.add_child(value);value.min_value=0;value.max_value=100;value.step=1;return value
func begin(settings: RefCounted) -> void:
 model=settings;draft=model.values.duplicate(true);pending_action="";pending_slot=-1;refresh()
 notice.text=""
 var target:=viewport_limit()
 min_size=Vector2i(400,250).min(target)
 popup_centered(target)

func viewport_limit() -> Vector2i:
 return Style.dialog_bounds(self, WINDOW_SIZE)

func fit_to_viewport() -> void:
 if not visible:
  return
 var limit:=viewport_limit()
 min_size=Vector2i(400,250).min(limit)
 popup_centered(size.min(limit))
func refresh() -> void:
 refresh_graphics()
 garden_hud.select(Settings.GARDEN_HUD_LAYOUTS.keys().find(draft.garden_hud))
 developer_controls.setup(draft.get("developer_mode",false))
 heart_opacity.value=draft.heart_opacity*100.
 canopy_opacity.value=draft.canopy_opacity*100.
 get_meta("garden_motion_toggle").button_pressed=draft.get("ambient_motion",true)
 get_meta("garden_cinematic_toggle").button_pressed=draft.get("garden_cinematics",true)
 window_mode.select(0 if draft.fullscreen else 1)
 vsync.button_pressed=draft.vsync;indicator.button_pressed=draft.aim_indicator;fps.select(fps.get_item_index(int(draft.fps)));master.value=float(draft.master)*100;effects.value=float(draft.effects)*100
 var refresh_hz := -1.0
 if DisplayServer.get_name() != "headless":
  refresh_hz = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
 display_hint.text = "VSync can limit FPS to your display’s refresh rate."
 if refresh_hz > 0.0:
  display_hint.text = "Your display is running at %.0f Hz. With VSync on, higher FPS limits may have no effect." % refresh_hz
 music.value=float(draft.music)*100
 ambience.value=float(draft.ambience)*100
 refresh_bindings()
func refresh_bindings() -> void:
 for action in binding_buttons:
  for slot in 2:binding_buttons[action][slot].text=Settings.binding_text(draft.bindings[action][slot] if slot<draft.bindings[action].size() else {})
 refresh_hud_preview()
func capture_binding(action: String,slot: int) -> void:
 pending_action=action;pending_slot=slot;notice.text="Binding "+Settings.ACTIONS[action]+": press a key or mouse button. Escape cancels; Backspace clears."
func assign_binding(item: Dictionary) -> bool:
 if pending_action.is_empty():return false
 if not item.is_empty():
  if item.kind=="key" and int(item.code)==KEY_ESCAPE and pending_action!="session_menu":notice.text="Escape is reserved for closing menus.";return false
  for action in draft.bindings:
   if Settings.can_share_binding(pending_action,action):continue
   for slot in draft.bindings[action].size():
    if action==pending_action and slot==pending_slot:continue
    if draft.bindings[action][slot]==item:notice.text="Already used by "+Settings.ACTIONS[action]+". Clear that binding first.";return false
 var values: Array=draft.bindings[pending_action].duplicate()
 while values.size()<=pending_slot:values.append({})
 values[pending_slot]=item;draft.bindings[pending_action]=values
 pending_action="";pending_slot=-1;refresh_bindings();notice.text="Binding updated. Apply to save.";return true
func _input(event: InputEvent) -> void:
 if not visible:return
 if not pending_action.is_empty():
  if event is InputEventKey and event.pressed and not event.echo:
   if event.keycode==KEY_ESCAPE:pending_action="";refresh_bindings();notice.text="Binding cancelled.";get_viewport().set_input_as_handled();return
   assign_binding({} if event.keycode==KEY_BACKSPACE else {"kind":"key","code":int(event.physical_keycode if event.physical_keycode else event.keycode)});get_viewport().set_input_as_handled()
  elif event is InputEventMouseButton and event.pressed and int(event.button_index) in [1,2,3,8,9]:assign_binding({"kind":"mouse","code":int(event.button_index)});get_viewport().set_input_as_handled()
 elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:cancel();get_viewport().set_input_as_handled()
func save() -> void:
 draft.developer_mode = developer_controls.toggle.button_pressed
 draft.heart_opacity=heart_opacity.value/100.
 draft.canopy_opacity=canopy_opacity.value/100.
 draft.ambient_motion=get_meta("garden_motion_toggle").button_pressed
 draft.garden_cinematics=get_meta("garden_cinematic_toggle").button_pressed
 if not pending_action.is_empty():notice.text="Finish or cancel the current binding first.";return
 draft.fullscreen = window_mode.selected == 0
 draft.vsync=vsync.button_pressed;draft.aim_indicator=indicator.button_pressed;draft.fps=fps.get_selected_id();draft.master=master.value/100.;draft.effects=effects.value/100.
 draft.music=music.value/100.0
 draft.ambience=ambience.value/100.0
 draft.garden_hud=garden_hud.get_selected_metadata()
 if model.save_settings(draft)!=OK:notice.text="Could not save settings. Your previous settings are preserved.";return
 applied.emit();hide()
func cancel() -> void:
 pending_action="";pending_slot=-1;hide()
