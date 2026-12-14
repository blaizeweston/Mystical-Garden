extends SceneTree
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")

const SessionCase = preload("res://tests/support/session_case.gd")
const Slots=preload("res://save_slots.gd")
const Progress=preload("res://progress.gd")
const Character=preload("res://character_profile.gd")
const TitleMusic=preload("res://title_music.gd")
var failed:=false
func check(ok: bool,message: String):
	if not ok:
		failed=true
		printerr("FAIL: ",message)

func warm(color: Color) -> bool:
	return color.a > 0.0 and color.r > color.g and color.g > color.b

func check_play_actions(primary: Button, secondary: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var bright := primary.get_theme_stylebox(state) as StyleBoxFlat
		var dark := secondary.get_theme_stylebox(state) as StyleBoxFlat
		check(bright != null and dark != null and warm(bright.bg_color) and warm(dark.bg_color)
			and bright.bg_color.get_luminance() > dark.bg_color.get_luminance(),
			"the current primary Garden action stays brass against its bark secondary in " + state)
	check(primary.get_theme_color("font_color").get_luminance() < secondary.get_theme_color("font_color").get_luminance(),
		"the bright primary has dark ink and the secondary has light ink")

func check_coop_selection(tab: Button) -> void:
	var hovered := tab.get_theme_stylebox("hover") as StyleBoxFlat
	var selected_hover := tab.get_theme_stylebox("hover_pressed") as StyleBoxFlat
	check(tab.button_pressed and selected_hover != null and hovered != null and warm(selected_hover.bg_color)
		and (selected_hover.bg_color != hovered.bg_color or selected_hover.border_color != hovered.border_color),
		"the selected co-op tab remains visibly selected when hovered: " + tab.text)

func press_visible(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		check(false, "the active menu should offer " + button.text)
		return
	button.pressed.emit()

func press_named(page: Node, caption: String) -> Button:
	for button: Button in page.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree():
			press_visible(button)
			return button
	check(false, "the active menu should offer " + caption)
	return null

func check_submenu(menu: Node, page: int) -> void:
	check(menu.pages[page].is_visible_in_tree()
		and menu.pages.filter(func(other): return other.is_visible_in_tree()).size() == 1
		and not menu.title_sidebar.is_visible_in_tree() and not menu._title_vista.is_visible_in_tree()
		and menu.navigation.all(func(action): return not action.is_visible_in_tree()),
		"only the selected submenu is visible after opening " + menu.navigation[page].text)

func escape_to_landing(menu: Node) -> void:
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape, true)
	escape.pressed = false
	root.push_input(escape, true)
	check(menu._title_vista.is_visible_in_tree() and menu.title_sidebar.is_visible_in_tree()
		and not menu.content_panel.is_visible_in_tree(), "Escape returns to the title landing")

func _initialize():
	call_deferred("run")
func run():
	var base: String="res://.godot/menu_"+Crypto.new().generate_random_bytes(8).hex_encode()
	DirAccess.make_dir_recursive_absolute(base)
	var slots:=Slots.new()
	slots.root_path=base.path_join("slots")
	slots.legacy_garden=base.path_join("legacy_garden.cfg")
	slots.legacy_character=base.path_join("legacy_character.cfg")
	slots.legacy_guest=base.path_join("legacy_guest.cfg")
	check(slots.prepare(false)==OK and Slots.COUNT==3,"three empty slots can be prepared")
	for i in 3: check(not slots.summary(i).exists,"new slot starts empty")
	var original:=Progress.new()
	original.path=slots.legacy_garden
	original.knowledge=27
	original.stock[1]=4
	original.save_garden()
	var character:=Character.new()
	character.path=slots.legacy_character
	character.data.xp[0]=7
	character.save_profile()
	var guest:=Character.new()
	guest.path=slots.legacy_guest
	guest.data.xp[1]=3
	guest.save_profile()
	check(slots.prepare(true)==OK,"old progress imports without replacing source files")
	check(slots.summary(0).knowledge==27 and slots.summary(1).character and not slots.summary(1).exists,"old Garden and guest character remain accessible")
	check(FileAccess.file_exists(slots.legacy_garden) and FileAccess.file_exists(slots.legacy_guest),"legacy originals remain untouched")
	check(slots.new_game(2)==OK and slots.new_game(3)==ERR_INVALID_PARAMETER,"fresh Garden uses a valid slot only")
	var third:=Progress.new()
	third.path=slots.paths(2).garden
	third.load_garden()
	third.knowledge=12
	third.save_garden()
	check(slots.summary(0).knowledge==27 and slots.summary(2).knowledge==12,"slot progress remains separate")
	check(slots.new_game(2)==ERR_ALREADY_EXISTS and slots.summary(2).knowledge==12,"occupied slot cannot be replaced without confirmation")
	check(slots.new_game(2,true)==OK and slots.summary(2).knowledge==0,"confirmed new game resets only the selected Garden")
	var archives:=DirAccess.open(slots.paths(2).directory.path_join("backups")).get_directories()
	check(archives.size()==1,"replacement creates a recovery archive")
	var archived:=ConfigFile.new()
	archived.load(slots.paths(2).directory.path_join("backups").path_join(archives[0]).path_join("garden.cfg"))
	check(archived.get_value("garden","knowledge",-1)==12,"archive preserves the previous Garden")
	check(slots.claim(0)==OK and slots.is_active(0),"active slot is claimed by the running game")
	check(slots.new_game(0,true)==ERR_BUSY and slots.ensure_character(0)==ERR_BUSY,"active slot cannot be replaced or reused")
	slots.release(0)
	check(not slots.is_active(0),"returning from a game releases its slot")
	var menu=load("res://main_menu.tscn").instantiate()
	menu.storage.root_path=slots.root_path
	menu.import_legacy=false
	menu.restore_last_selection=false
	root.add_child(menu)
	current_scene=menu
	TitleMusic.enter(menu)
	var title: AudioStreamPlayer=root.get_node(NodePath(str(TitleMusic.PLAYER_NAME)))
	check(title.playing,"the title menu starts its own Music voice")
	check(menu.slot_buttons.size()==3 and not menu.continue_button.disabled,"startup menu shows three slots and Continue")
	check(not menu.content_panel.visible and not menu.pages.any(func(page):return page.visible),"the title lands before any activity page")
	check(menu._title_vista.visible and menu.title_sidebar.get_parent() == menu._title_vista.chrome,
		"the Garden Vista owns the landing navigation")
	var roots=menu.navigation[0].get_node("ReachingRoots")
	check(roots.mouse_filter==Control.MOUSE_FILTER_IGNORE and roots.highlighted,"the focused button starts growing noninteractive roots")
	roots.animation.custom_step(0.12)
	check(roots.growth>0.0 and roots.growth<1.0,"the reaching roots reveal progressively")
	await process_frame
	await process_frame
	check(roots.tendrils.size()>=7 and roots.perimeter.size()>30,"the frame grows multiple root branches")
	var button_rect:=Rect2(Vector2.ZERO,roots.size)
	check(not Array(roots.perimeter).any(func(point):return button_rect.has_point(point)),"the roots follow the outside of the button face")
	for tendril in roots.tendrils:
		check(not Array(tendril.points).any(func(point):return button_rect.has_point(point)),"branching tendrils stay outside the face")
	check(roots.perimeter[0].x<0 and roots.perimeter[-1].x>roots.size.x and Array(roots.perimeter).any(func(point):return point.y<0),"the root turns the corners and reaches the opposite side")
	press_visible(menu.navigation[0])
	check_submenu(menu, 0)
	check(menu.pages[0].is_visible_in_tree() and menu.play_traveler.is_visible_in_tree() and not menu.title_sidebar.visible,
		"Play opens a dedicated Garden and traveler page")
	check(not menu._title_vista.visible and not menu._title_vista.is_processing(),
		"the Garden Vista stops while viewing Play")
	check(menu.garden_banner_art.texture!=null and menu.play_back_button.is_visible_in_tree(),
		"the Play screen shows the Garden artwork and a visible way back")
	check_play_actions(menu.continue_button, menu.new_button)
	var traveler: OptionButton = menu.play_traveler.picker
	traveler.show_popup()
	var choices := traveler.get_popup()
	var panel := choices.get_theme_stylebox("panel") as StyleBoxFlat
	var highlighted := choices.get_theme_stylebox("hover") as StyleBoxFlat
	check(choices.visible and choices.item_count > 0 and panel != null and highlighted != null
		and warm(panel.bg_color) and warm(highlighted.bg_color) and panel.bg_color != highlighted.bg_color,
		"the open traveler list and its keyboard/mouse highlight use contrasting bark surfaces")
	choices.hide()
	press_named(menu.pages[0], "Back to Title")
	check(menu.title_sidebar.visible and not menu.content_panel.visible and menu.navigation[0].has_focus(),
		"Back returns to the title landing and restores Play focus")
	menu.app_settings.values.ambient_motion=false
	var settings_action := press_named(menu.title_sidebar, "Settings")
	check(menu.settings_dialog.visible and not menu.title_sidebar.is_visible_in_tree()
		and not menu.content_panel.is_visible_in_tree(), "title Settings has exclusive use of the menu controls")
	press_named(menu.settings_dialog, "Back to Title")
	await process_frame
	check(settings_action != null and settings_action.is_visible_in_tree() and settings_action.has_focus()
		and not menu.settings_dialog.visible, "closing Settings restores its landing button and keyboard focus")
	press_visible(menu.navigation[2])
	check_submenu(menu, 2)
	check(menu.pages[2].visible and menu.join_button.is_visible_in_tree() and not menu.continue_button.is_visible_in_tree(),"Co-op owns Join while hiding Garden save actions")
	check(not menu.title_sidebar.visible and menu.coop_setup.traveler.is_visible_in_tree(), "Co-op opens a dedicated page with the traveler card")
	check_coop_selection(menu.coop_setup._join_tab)
	press_visible(menu.coop_setup._host_tab)
	check_coop_selection(menu.coop_setup._host_tab)
	press_visible(menu.coop_setup._join_tab)
	press_named(menu.pages[2], "Back to Title")
	check(menu._title_vista.is_visible_in_tree() and not menu.content_panel.is_visible_in_tree(), "Co-op Back returns to the landing")
	press_visible(menu.navigation[2])
	menu.coop_setup.address_field.grab_focus()
	escape_to_landing(menu)
	press_visible(menu.navigation[1])
	check_submenu(menu, 1)
	check(menu.pages[1].visible and menu.create_character_button.is_visible_in_tree(),"Characters has its own roster and management actions")
	var traveler_row: Button = menu.character_buttons[menu.selected_character]
	check(traveler_row.is_visible_in_tree() and traveler_row.has_focus() and traveler_row.button_pressed
		and traveler_row.get_node("ReachingRoots").growth == 1.0,
		"the selected traveler receives keyboard focus and static roots in Reduced Motion")
	var focused := traveler_row.get_theme_stylebox("focus") as StyleBoxFlat
	var selected_face := traveler_row.get_theme_stylebox("pressed") as StyleBoxFlat
	check(selected_face != null
		and focused != null and warm(focused.border_color) and focused.border_width_left > 0
		and focused.border_color.get_luminance() > selected_face.bg_color.get_luminance(),
		"the selected traveler's focus outline remains distinct from the row")
	press_named(menu.pages[1], "Back to Title")
	check(menu._title_vista.is_visible_in_tree() and not menu.content_panel.is_visible_in_tree(), "Characters Back returns to the landing")
	press_visible(menu.navigation[1])
	escape_to_landing(menu)
	press_visible(menu.navigation[0])
	escape_to_landing(menu)
	press_visible(menu.navigation[0])
	press_visible(menu.slot_buttons[1])
	check(menu.continue_button.disabled and not menu.join_button.disabled,"character-only slot can join without claiming an existing Garden")
	check_play_actions(menu.new_button, menu.continue_button)
	var inactive := menu.continue_button.get_theme_stylebox("disabled") as StyleBoxFlat
	check(inactive != null and warm(inactive.bg_color)
		and menu.continue_button.get_theme_color("font_disabled_color") != menu.continue_button.get_theme_color("font_color"),
		"an unavailable Garden action retains its warm surface and muted ink")
	check(menu.slot_buttons[1].text=="Empty" and menu.garden_name_field.is_visible_in_tree(),"empty save row only says Empty and offers a name")
	menu.garden_name_field.grab_focus()
	escape_to_landing(menu)
	check(not menu.content_panel.visible,"Escape leaves Play even while editing the optional Garden name")
	press_visible(menu.navigation[0])
	check(not menu.slot_buttons[2].text.begins_with("SLOT"),"existing save rows show Garden status instead of numbered labels")
	press_visible(menu.slot_buttons[2])
	press_visible(menu.new_button)
	check(menu.confirmation.visible,"occupied slot replacement has a concrete in-game confirmation")
	check(menu.confirmation.get_ok_button().has_node("ReachingRoots"),"title confirmations use the shared button highlight")
	var replace_face := menu.confirmation.get_ok_button().get_theme_stylebox("pressed") as StyleBoxFlat
	var keep_face := menu.confirmation.get_cancel_button().get_theme_stylebox("pressed") as StyleBoxFlat
	check(replace_face != null and keep_face != null and warm(replace_face.bg_color) and warm(keep_face.bg_color)
		and replace_face.border_color != keep_face.border_color, "the open ledger keeps Replace visually distinct from Keep when pressed")
	menu.confirmation.hide()
	check(title.get_meta("title_active"),"title music continues through setup screens")
	press_visible(menu.continue_button)
	check(not title.get_meta("title_active"),"launching a Garden starts fading the title theme")
	var world=current_scene
	await process_frame
	check(world.active_slot==2 and world.progress.path==slots.paths(2).garden,"Continue opens the selected world")
	world.ui.toggle_panel("session")
	world._physics_process(0.016)
	var frozen: int = world.CombatClock.now()
	var growth: float = world.growth_clock
	await create_timer(0.12).timeout
	check(world.CombatClock.now() == frozen and world.growth_clock == growth and world.stage.process_mode == Node.PROCESS_MODE_DISABLED,
		"solo Escape freezes the combat clock, simulation and stage while the menu remains interactive")
	var resume: Button=UIFixture.control(world,"session_menu").find_child("Resume",true,false)
	check(resume!=null and resume.has_focus(),"game menu focuses Resume")
	check(resume.get_node("ReachingRoots").highlighted,"keyboard focus highlights the in-game menu")
	var inventory_key := InputEventAction.new()
	inventory_key.action = "pack_menu"
	inventory_key.pressed = true
	world._input(inventory_key)
	check(world.ui.panel_is_open("pack") and world.ui.session_navigation_open(), "inventory hotkey from pause stays in the session menu")
	world._input(inventory_key)
	check(world.ui.panel_is_open("session"), "the same hotkey returns to the paused session")
	resume.pressed.emit()
	check(not world.ui.is_overlay_open(),"Resume closes the menu")
	world._physics_process(0.016)
	await create_timer(0.05).timeout
	check(world.CombatClock.now() > frozen and world.stage.process_mode != Node.PROCESS_MODE_DISABLED, "Resume restarts the live simulation")
	world.ui.toggle_panel("session")
	var guide: Button = UIFixture.control(world,"session_menu").find_child("GuideButton",true,false)
	guide.pressed.emit()
	world._physics_process(0.016)
	frozen = world.CombatClock.now()
	await create_timer(0.06).timeout
	check(world.CombatClock.now() == frozen, "the Guide opened from the session keeps solo combat paused")
	var pause_key := InputEventKey.new()
	pause_key.physical_keycode = KEY_ESCAPE
	pause_key.pressed = true
	world._input(pause_key)
	check(world.ui.panel_is_open("session") and guide.has_focus(), "Escape from a pause-menu page returns to the action that opened it")
	world._input(pause_key)
	check(not world.ui.is_overlay_open(), "Escape from the game menu resumes the world")
	world.ui.toggle_panel("pack")
	world._physics_process(0.016)
	check(not world._solo_menu_paused, "opening the inventory directly keeps gameplay live")
	var inventory_close: Button=UIFixture.control(world,"pack_menu").find_child("CloseInventory",true,false)
	check(is_instance_valid(inventory_close) and inventory_close.is_visible_in_tree(),"current inventory exposes its close control")
	inventory_close.grab_focus()
	check(inventory_close.get_node("ReachingRoots").highlighted,"inventory buttons use the same keyboard highlight")
	world.settings_dialog.begin(world.app_settings)
	var binding: Button=world.settings_dialog.binding_buttons.attack[0]
	check(binding.has_node("ReachingRoots"),"nested settings buttons use the shared highlight")
	world.settings_dialog.cancel()
	world.ui.close_panels()
	world.progress.knowledge=9
	world.return_to_main_menu()
	await process_frame
	menu=current_scene
	TitleMusic.enter(menu)
	check(root.get_node(NodePath(str(TitleMusic.PLAYER_NAME)))==title and title.get_meta("title_active"),"return to title reuses the music voice")
	check(menu.selected==2 and menu.storage.summary(2).knowledge==9,"returning to title saves and retains the selected slot")
	press_visible(menu.navigation[0])
	press_visible(menu.slot_buttons[1])
	press_named(menu.pages[0], "Back to Title")
	press_visible(menu.navigation[2])
	menu.select_character(1)
	press_visible(menu.join_button)
	world=current_scene
	check(world.network_session.role()=="Connecting" and world.guest_character.path==menu.characters.paths(1).character,"main-menu Join uses the selected character")
	world.session_world.connection_failed()
	await process_frame
	menu=current_scene
	check(menu.notice.text.contains("Could not connect") and not slots.summary(1).exists,"failed Join returns to title without creating or replacing a Garden")
	check(menu.pages[2].visible and menu.coop_setup.feedback.visible and menu.coop_setup.feedback.text==menu.notice.text,"failure brings the user back to the filled join form")
	press_named(menu.pages[2], "Back to Title")
	press_visible(menu.navigation[0])
	menu.garden_name_field.text="  Fern Hollow  "
	press_visible(menu.new_button)
	world=current_scene
	check(world.progress.garden_name=="Fern Hollow" and slots.summary(1).garden_name=="Fern Hollow",
		"the chosen Garden name is trimmed, saved and visible to the legacy title summary")
	check(world.active_slot==1 and world.local_character.data.xp[1]==3 and world.progress.knowledge==0,"first Garden preserves an existing guest character")
	world.queue_free()
	title.free()
	await process_frame
	if not failed: print("PASS: three isolated slots, legacy import, replacement backup, Continue, main-menu Join and failure recovery")
	quit(1 if failed else 0)
