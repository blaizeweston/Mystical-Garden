extends SceneTree
const Classes = preload("res://class_catalog.gd")
const Character = preload("res://character_profile.gd")
const Parts = preload("res://weapon_parts.gd")
const Items = preload("res://item_catalog.gd")
const Build = preload("res://affinity_build.gd")
const ViewFacts = preload("res://ui/gameplay/player_build_projection.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Skills = preload("res://skill_catalog.gd")
var failed := false
var requests: Array = []
var refreshes := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failed=true
		printerr("FAIL player build UI: ",message)

func _initialize() -> void:
	call_deferred("run")

func connect_view(view: Control) -> void:
	view.refresh_requested.connect(func(): refreshes+=1)
	view.requested.connect(func(command: String, data: Dictionary): requests.append({"command":command,"data":data.duplicate(true)}))
	root.add_child(view)

func loadout_facts(class_id: int, profile: Dictionary) -> Dictionary:
	var build := Build.resolve(class_id,0,[0,0,0],profile)
	return {"class_id":class_id,"weapon_kind":0,"prepared":true,"counts":Parts.empty_counts(),
		"equipment":[0,0,0],"cargo":Parts.empty_counts(),"profile":ViewFacts.class_profile(profile,class_id),
		"stats":Build.native_stats(build),"card_totals":{},"at_gate":true,"class_allowed":true,
		"cargo_limit":6,"party_size":1,"travel":{},"notice":""}

func run() -> void:
	# These real panels have no Game/World, player registry or save owner.
	var inventory = load("res://inventory_panel.gd").new()
	connect_view(inventory)
	var profile := Character.blank()
	var facts := {"wild":false,"carry":[],"pouch":[],"equipment":[0,0,0],
		"stash":[{"item":Items.seed_id(0),"quantity":2,"bucket":"stash","key":"stash|seed|0"}],"shared":[],
		"affinity_build":Build.resolve(0,0,[0,0,0],profile),"notice":"fixture notice"}
	var original := JSON.stringify(facts)
	inventory.present(facts)
	check(inventory.grid.get_child_count()==40 and inventory.heading.text=="Garden inventory","standalone inventory renders the real storage controls")
	inventory.select_all.pressed.emit()
	check(inventory.transfer_quantity.value==2 and inventory.transfer_button.text=="Move 2","All selects the movable amount")
	inventory.transfer_button.pressed.emit()
	check(requests.back()=={"command":"inventory_transfer","data":{"source":"stash","target":"shared","item":Items.seed_id(0),"quantity":2}},"transfer produces only a scoped request")
	check(JSON.stringify(facts)==original and inventory.shown[0].quantity==2,"a request cannot debit the supplied inventory snapshot")
	facts.stash[0].quantity=9
	check(inventory.state.stash[0].quantity==2,"inventory retains a detached display model")
	var before := requests.size()
	inventory.move_stack("stash",{"type":"garden_item_stack","source":"stash","item":Items.seed_id(0),"quantity":2,"key":"stash|seed|0"})
	check(requests.size()==before,"same-bucket visual ordering does not submit an inventory transaction")

	facts.stash.clear()
	facts.shared=[{"item":Items.seed_id(0),"quantity":5,"bucket":"shared","key":"shared|seed|0"}]
	facts.may_withdraw=false
	inventory.present(facts)
	check(inventory.transfer_rail.visible and inventory.transfer_button.disabled
		and inventory.find_child("TransferAvailable",true,false).text=="Shared withdrawals are disabled",
		"the rail explains blocked withdrawals and disables transfer")
	inventory.transfer_button.pressed.emit()
	check(requests.size()==before,"blocked actions cannot emit a transfer request")
	facts.may_withdraw=true
	inventory.present(facts)
	check(inventory.transfer_quantity.value==1 and not inventory.transfer_button.disabled,
		"re-enabling withdrawals leaves the existing stack selectable")
	facts.wild=true
	facts.carry=[{"item":Items.seed_id(0),"quantity":5,"bucket":"carry","key":"carry|seed|0"}]
	facts.pouch=[{"item":Items.seed_id(1),"quantity":1,"bucket":"pouch","key":"pouch|seed|1"}]
	inventory.present(facts)
	check(inventory.transfer_button.disabled and inventory.find_child("TransferAvailable",true,false).text=="Safe pouch has no room",
		"an incompatible protected stack blocks the rail")
	facts.pouch.clear()
	inventory.present(facts)
	inventory.find_child("TransferMore",true,false).pressed.emit()
	check(inventory.transfer_button.text=="Protect 2","the Wilds rail shows the chosen number of protected items")
	inventory.transfer_button.pressed.emit()
	check(requests.back()=={"command":"inventory_transfer","data":{"source":"carry","target":"pouch","item":Items.seed_id(0),"quantity":2}},
		"the safe-pouch rail sends the unchanged transfer request")
	facts.equipment=[1,0,0]
	inventory.present(facts)
	inventory.select_entry(inventory.equipment.get_child(0).entry)
	check(not inventory.transfer_rail.visible and inventory.transfer_button.disabled,"equipped parts remain read-only in inventory")
	var part_cell: Control=inventory.equipment.get_child(0)
	var quick_tag: Control=part_cell._make_custom_tooltip(part_cell.tooltip_text)
	var source: Label=quick_tag.find_child("QuickTagSource",true,false)
	var attributes: Label=quick_tag.find_child("QuickTagAttributes",true,false)
	check(source!=null and source.text=="Core" and attributes!=null and attributes.text=="Attributes · Piercing · Thorn"
		and quick_tag.find_child("QuickTagStock",true,false)==null,"the equipped Quick Tag shows the slot and part attributes")
	quick_tag.free()

	facts.carry=[{"item":Items.part_id(4),"quantity":2,"bucket":"carry","key":"carry|trophy"}]
	inventory.present(facts)
	var carry_cell: Control=inventory.grid.get_child(0)
	quick_tag=carry_cell._make_custom_tooltip(carry_cell.tooltip_text)
	source=quick_tag.find_child("QuickTagSource",true,false)
	attributes=quick_tag.find_child("QuickTagAttributes",true,false)
	var monster_source: Label=quick_tag.find_child("QuickTagMonsterSource",true,false)
	var graft_use: Label=quick_tag.find_child("QuickTagUse",true,false)
	check(source!=null and source.text=="Backpack" and attributes!=null and attributes.text=="Attributes · Grasp · Thorn"
		and monster_source!=null and monster_source.text=="From Brambleknot" and graft_use!=null and graft_use.text=="Grafting Altar · Bramble Hook",
		"the trophy Quick Tag shows the stock location, attributes, current monster name and matching graft")
	quick_tag.free()

	facts.carry=[{"item":"unidentified_seed","quantity":2,"bucket":"carry","key":"carry|mystery"}]
	inventory.present(facts)
	carry_cell=inventory.grid.get_child(0)
	quick_tag=carry_cell._make_custom_tooltip(carry_cell.tooltip_text)
	var kind: Label=quick_tag.find_child("QuickTagKind",true,false)
	var use_hint: Label=quick_tag.find_child("QuickTagUse",true,false)
	check(kind!=null and kind.text=="Unknown · Seed" and quick_tag.find_child("QuickTagAttributes",true,false)==null
		and quick_tag.find_child("QuickTagMonsterTags",true,false)==null
		and use_hint!=null and use_hint.text=="Identify at the Garden altar.","the Quick Tag preserves seed discovery and prompts safe identification")
	quick_tag.free()

	var loadout = load("res://loadout_panel.gd").new()
	connect_view(loadout)
	for class_id in Classes.DEFINITIONS.size():
		profile=Character.blank()
		var data := loadout_facts(class_id,profile)
		loadout.present(data)
		check(loadout.focus_options.visible and loadout.depart_button.disabled
			and loadout.focus_previews.all(func(label): return "cooldown" in label.text)
			and loadout.focus_buttons.all(func(button): return button.tooltip_text.length()>30),
			"zero-XP %s describes every native starting focus"%Classes.DEFINITIONS[class_id].name)
		loadout.focus_buttons[1].pressed.emit()
		check(requests.back()=={"command":"garden_action","data":{"action":"learn_%d_%d"%[class_id,Classes.ConnectedTree.REQUEST_OFFSET+1]}},"focus selection requests the existing host command")
		check(Classes.connected_tree(class_id).focus(profile).is_empty() and loadout.depart_button.disabled,"focus intent cannot grant itself progression")
		var tree = Classes.connected_tree(class_id)
		profile[tree.profile_key]=tree.state([tree.nodes[1].id])
		data=loadout_facts(class_id,profile)
		loadout.present(data)
		check(not loadout.focus_options.visible and not loadout.depart_button.disabled,"an accepted focus enables native empty-slot departure")
		loadout.depart_button.pressed.emit()
		check(requests.back().command=="depart","departure is requested without changing a participant record")
	var palette_names := ["Bark & brass", "Moonlit stone", "Fern green", "Bramble dusk", "Sunlit ivory"]
	var silhouettes := {}
	for class_id in Classes.DEFINITIONS.size():
		var native := loadout_facts(class_id, Character.blank())
		loadout.present(native)
		check(loadout.palette_name.text == palette_names[class_id] and loadout.class_buttons[class_id].button_pressed,
			"the selected class sets its approved gate palette")
		for index in Classes.DEFINITIONS[class_id].weapons.size():
			native.weapon_kind = index
			loadout.present(native)
			var image: AtlasTexture = loadout.weapon_art.texture
			check(loadout.weapon_name.text == Classes.DEFINITIONS[class_id].weapons[index].name and image != null,
				"the weapon selector displays the matching model silhouette")
			if image != null: silhouettes[image.region] = true
	check(silhouettes.size() == 15, "all catalog weapons have distinct atlas regions")
	loadout.class_buttons[0].pressed.emit()
	check(requests.back() == {"command":"garden_action", "data":{"action":"class_0"}}, "the class button requests the existing class command")
	loadout.weapon_buttons[0].pressed.emit()
	check(requests.back() == {"command":"garden_action", "data":{"action":"loadweapon_0"}}, "the weapon button requests the existing loadout command")
	loadout.slot_cards[2].pressed.emit()
	check(loadout.slot_editors[2].visible and not loadout.slot_editors[0].visible,
		"the Catalyst card reveals its own part editor")
	loadout.slot_cards[0].pressed.emit()
	var data := loadout_facts(0,profile)
	data.counts[1]=2
	data.personal_parts=Parts.empty_counts();data.personal_parts[1]=1
	data.shared_parts=Parts.empty_counts();data.shared_parts[1]=1
	loadout.present(data)
	for slot in loadout.slots.size():
		var picker: OptionButton = loadout.slots[slot]
		var empty_icon := picker.get_item_icon(0)
		var empty_height := picker.get_combined_minimum_size().y
		var choice := picker.get_item_index(1)
		picker.get_popup().index_pressed.emit(choice)
		var icon_width := picker.get_theme_constant("icon_max_width")
		check(picker.get_selected_id() == 1 and picker.get_combined_minimum_size().y == empty_height,
			"selecting a plant part keeps the slot's dropdown height")
		check(empty_icon != null and empty_icon.get_size() == Vector2(icon_width, icon_width)
			and picker.get_popup().get_item_icon_max_width(choice) == icon_width,
			"the closed dropdown and its popup reserve matching icon space")
		picker.select(0)
	loadout.slots[0].select(loadout.slots[0].get_item_index(1))
	loadout.show_part_preview(0)
	check("Personal 1 · Shared 1 available" in loadout.slot_summaries[0].text,"equipment source counts remain legible below the compact selector")
	loadout.select_part(0,1)
	loadout.present(data)
	check(loadout.displayed_parts[0]==1 and data.equipment==[0,0,0] and data.counts[1]==2,"optimistic equipment feedback does not equip or consume anything")
	loadout.pending_until=0
	loadout.present(data)
	check(loadout.displayed_parts==[0,0,0],"an unconfirmed equipment choice expires back to the owner projection")

	var summary = load("res://run_summary_panel.gd").new()
	connect_view(summary)
	var stats: Dictionary = Build.native_stats(Build.resolve(0,0,[0,0,0],profile))
	stats.affinity_build=Build.resolve(0,0,[0,0,0],profile)
	var summary_facts := {"active":true,"stats":stats,"class_id":0,"weapon_kind":0,
		"base_hp":100,"max_hp":80,"dodge_ms":850,"copies":[],"grafts":{},"kill_heal_limit":24,
		"skills":[Skills.resolve(0,0,profile),Skills.resolve(0,1,profile)]}
	summary.present(summary_facts)
	var shown: Dictionary = summary.shown.duplicate(true)
	check(shown.totals.any(func(row): return row[0]=="Attack speed" and "attacks/sec" in row[1])
		and shown.totals.any(func(row):return row[0]=="Max HP" and row[1].begins_with("80 HP")),"standalone Tab view resolves supplied combat facts")
	var long_detail: String=preload("res://affinity_card_catalog.gd").DEFINITIONS.bloodletting.detail
	summary.add_grouped_card({"title":"Bloodletting","summary":"Unique · Affinity\nDeal twice the aimed enemy’s Bleed tick damage.","tooltip":long_detail})
	var card: VBoxContainer=summary.grouped_cards.get_child(0)
	var button: Button=card.get_child(0)
	check(button.get_combined_minimum_size().y<=24 and card.get_theme_constant("separation")<=2 and not card.get_child(2).visible and card.get_child(1).text.contains("Bleed tick damage"),"Tab rows halve the previous large button height and keep the effect visible")
	var tooltip: Control=button._make_custom_tooltip(button.tooltip_text)
	var tooltip_label: Label=tooltip.get_child(0)
	check(tooltip.get_combined_minimum_size().x<=380 and tooltip_label.autowrap_mode==TextServer.AUTOWRAP_WORD_SMART and tooltip_label.text==long_detail,"long card tooltip retains full text in a bounded wrapping panel")
	tooltip.free()
	button.button_pressed=true
	check(card.get_child(2).visible and card.get_child(2).text==long_detail,"focused card action still expands the full details for keyboard/controller inspection")
	button.button_pressed=false
	check(not card.get_child(2).visible,"compact card collapses again")
	summary_facts.stats.interval=1
	check(summary.shown==shown,"later caller mutations cannot change displayed stats")
	check(summary.tabs.get_tab_count()==3 and summary.tabs.get_tab_title(0)=="Combat"
		and summary.tabs.get_tab_title(1)=="Active effects" and summary.tabs.get_tab_title(2)=="Upgrades",
		"the live summary separates combat, active effects and upgrades")
	summary.tabs.current_tab=1
	var frostbell: Dictionary = Items.get_item("plant_part_plant_frostbell")
	for class_id in Classes.DEFINITIONS.size():
		var definition: Dictionary = Classes.DEFINITIONS[class_id]
		summary_facts.class_id=class_id
		summary_facts.skills=[Skills.resolve(class_id,0,profile),Skills.resolve(class_id,1,profile)]
		for weapon_id in definition.weapons.size():
			var weapon: Dictionary = definition.weapons[weapon_id]
			var affinity := Build.resolve(class_id,weapon_id,[frostbell.legacy_part,frostbell.legacy_part,0],profile)
			summary_facts.weapon_kind=weapon_id
			summary_facts.stats=Build.native_stats(affinity)
			summary_facts.stats.affinity_build=affinity
			summary.present(summary_facts)
			var image: AtlasTexture = summary.weapon_art.texture
			var expected := GateArt.weapon_texture(weapon.visual)
			check(summary.class_label.text==definition.name and summary.weapon_name.text==weapon.name
				and summary.palette==GateArt.PALETTES[definition.id] and image!=null and image.region==expected.region,
				"live %s summary uses the matching gate palette and %s silhouette"%[definition.name,weapon.name])
	check(summary.tabs.current_tab==1 and summary.equipped_effects.get_child_count()==2
		and summary.shown.effects[0][1]=="Rime Bloom" and summary.shown.effects[1][1]==frostbell.name,
		"live refresh preserves the chosen tab and shows the equipped Core skill and Form")
	summary_facts.grafts={"copies":[{"id":"strike"}]}
	summary.present(summary_facts)
	check(summary.shown.effects.any(func(row):return row[0]=="Graft" and row[1]=="Honed Edge" and "3 damage" in row[2]),
		"the active effects tab presents the owned graft and its catalog effect")
	summary_facts.stats={}
	summary.present(summary_facts)
	check(summary.waiting.visible and not summary.tabs.visible and not summary.hero.visible,
		"the guest waiting state hides stale stats and art until its floor details arrive")
	summary.close_button.pressed.emit()
	check(requests.back().command=="close","closing a panel has no domain side effects")
	check(refreshes>0,"panel reads are explicit refresh requests")
	for panel in [inventory,loadout,summary]: panel.free()
	await process_frame
	if not failed: print("PASS: standalone inventory, five-class focus/loadout, accepted-vs-requested equipment and class-colored live summary without Game")
	quit(1 if failed else 0)
