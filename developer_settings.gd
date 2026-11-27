extends VBoxContainer

const Developer = preload("res://developer_mode.gd")
const Transactions = preload("res://game_transaction.gd")
var context: Node
var settings: Window
var title_menu := false
var toggle: CheckBox
var hint: Label
var tools: VBoxContainer
var reset: CheckBox
var reset_digests := {}
var tech_picker: OptionButton
var unlock_button: Button
var arena_button: Button
var grant_button: Button
var materials_button: Button


func _ready() -> void:
	toggle = settings.check(self,"Developer Mode")
	toggle.toggled.connect(func(_value): refresh_tools())
	hint = settings.label(self,"")
	if context != null and (not OS.has_feature("template_release") or Developer.is_test_garden(context)):
		settings.button(self,"Stock affinity materials in isolated Garden",func():
			settings.notice.text = stock_test_garden(context))
	tools = VBoxContainer.new()
	tools.add_theme_constant_override("separation",8)
	add_child(tools)
	if title_menu:
		reset = settings.check(tools,"Start fresh and back up the previous test save")
		reset.toggled.connect(func(value):
			if context != null and context.guarded_persistence:
				reset_digests = Developer.reset_snapshot(context) if value else {})
		settings.button(tools,"Open Developer Garden",open_garden)
		if context != null and context.production_route:
			settings.button(tools,"Review Developer Garden Recovery…",func():
				settings.cancel()
				context.review_developer_recovery())
	elif context != null and Developer.is_test_garden(context):
		arena_button = Button.new()
		arena_button.text = "Enter Testing Arena"
		arena_button.pressed.connect(func():
			if Developer.can_enter_arena(context):
				settings.cancel()
				Developer.enter_arena(context))
		tools.add_child(arena_button)
		grant_button = Button.new()
		grant_button.text = "Grant Knowledge and starter supplies"
		grant_button.pressed.connect(func(): run_tool("grant"))
		tools.add_child(grant_button)
		materials_button = Button.new()
		materials_button.text = "Stock every material"
		materials_button.tooltip_text = "Top up to 25 of each crafting part and 5 of each seed, including mystery seeds."
		materials_button.pressed.connect(func(): run_tool("materials"))
		tools.add_child(materials_button)
		var unlock_row := HBoxContainer.new()
		tools.add_child(unlock_row)
		tech_picker = OptionButton.new()
		tech_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		unlock_row.add_child(tech_picker)
		unlock_button = Button.new()
		unlock_button.text = "Test unlock"
		unlock_button.pressed.connect(func(): run_tool("unlock"))
		unlock_row.add_child(unlock_button)


func setup(enabled: bool) -> void:
	if not Developer.authorized_build():
		toggle.set_pressed_no_signal(false)
		hide()
		return
	toggle.set_pressed_no_signal(enabled)
	toggle.disabled = context != null and not title_menu and not Developer.is_solo(context)
	if reset != null:
		reset.button_pressed = false
	refresh_tools()


func refresh_tools() -> void:
	tools.visible = toggle.button_pressed and not toggle.disabled and (title_menu or tech_picker != null)
	if toggle.disabled:
		hint.text = "Developer Mode is available in single player."
	elif title_menu:
		hint.text = "The Developer Garden uses its own save and character."
	elif tech_picker != null:
		hint.text = "Use these tools between expeditions. Test unlocks stage their prerequisites and play the selected reveal."
	else:
		hint.text = "Open the Developer Garden from Settings on the main menu."
	if tech_picker == null or not tools.visible:
		return
	var selected: String = tech_picker.get_selected_metadata() if tech_picker.selected >= 0 else ""
	tech_picker.clear()
	for tech in Developer.available_tech(context):
		tech_picker.add_item(tech.name)
		tech_picker.set_item_metadata(tech_picker.item_count-1,tech.id)
		if tech.id == selected:
			tech_picker.select(tech_picker.item_count-1)
	var available := Developer.can_edit(context)
	unlock_button.disabled = not available or tech_picker.item_count == 0
	arena_button.disabled = not Developer.can_enter_arena(context)
	grant_button.disabled = not available
	materials_button.disabled = not available
	if not available and toggle.button_pressed and not context.app_settings.values.get("developer_mode",false):
		hint.text = "Apply Settings to enable the tools."
	var pending: String = "" if title_menu else context.persistence_session.pending_notice()
	if not pending.is_empty(): hint.text = pending


func open_garden() -> void:
	if not title_menu or not settings.visible or not toggle.button_pressed:
		return
	if context.guarded_persistence:
		settings.save()
		if settings.visible:
			return
		var error := Developer.open_garden(context, reset.button_pressed, reset_digests)
		if error != OK:
			settings.begin(context.app_settings)
			settings.notice.text = context.notice.text
			reset_digests = {}
		return
	settings.save()
	if settings.visible:
		return
	var result := Developer.open_garden(context,reset.button_pressed)
	if result != OK:
		context.notice.text = "The Developer Garden is already open." if result == ERR_BUSY else "Could not open the Developer Garden (%s)." % error_string(result)


func run_tool(action: String) -> void:
	if not toggle.button_pressed:
		return
	if not Developer.can_edit(context):
		var pending_rewards: String = "" if title_menu else context.persistence_session.pending_notice()
		settings.notice.text = "Developer tools are available in the single-player Developer Garden." if pending_rewards.is_empty() else pending_rewards
		return
	var result := ""
	var tech := ""
	match action:
		"grant":
			result = Developer.grant_resources(context)
		"materials":
			result = Developer.stock_materials(context)
		"unlock":
			if tech_picker.selected < 0:
				return
			tech = tech_picker.get_selected_metadata()
			result = Developer.test_unlock(context,tech)
	settings.notice.text = Transactions.feedback_text(context, result)
	refresh_tools()
	# An uncertain save retains tentative research in memory for recovery.
	var pending: String = "" if title_menu else context.persistence_session.pending_notice()
	if not tech.is_empty() and context.progress.heart.has(tech) and (pending.is_empty() or pending == Transactions.CLEANUP_NOTICE):
		context.tell(context.HOST,result)
		settings.cancel()
		context.ui.close_panels()


static func stock_test_garden(game: Node) -> String:
	# The older source-editor affinity fixture permits an isolated host tool.
	# A marked retail developer playtest must never grant to an ordinary Garden,
	# even if the experimental-terrain presentation is enabled.
	if OS.has_feature("template_release"):
		return Developer.stock_materials(game) if Developer.can_edit(game) else "Developer tools are available only in the isolated solo Developer Garden."
	var ruleset = load("res://combat_ruleset.gd")
	if not Developer.authorized_build() or not game.has_meta(&"experimental_terrain") or not "participation" in game or not preload("res://assets/terrain_m02/experimental/experiment_mode.gd").verified() or not game.multiplayer.is_server() or game.participation.active() or not game.persistence_session.is_guarded():
		return "Affinity supplies are available to the host in the isolated affinity Garden."
	return game.run_heart_save(func():
		for part in game.Parts.DEFINITIONS.size():
			var plant_material := preload("res://plant_affinities.gd").for_part(part)
			if not ruleset.FAMILIES.has(plant_material.get("primary_affinity", "")):
				continue
			game.progress.add_parts(part, maxi(0, 12 - game.progress.part_count(part)))
		return "Test Garden stocked with supported ordinary and refined affinity materials.")
