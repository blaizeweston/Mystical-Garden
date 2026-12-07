extends VBoxContainer

const Classes = preload("res://class_catalog.gd")
const Skills = preload("res://skill_catalog.gd")
const Campaign = preload("res://campaign.gd")
const HeartCatalog = preload("res://heart_catalog.gd")
const Structures = preload("res://garden_structure_catalog.gd")
const Seeds = preload("res://seed_catalog.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const SEED_COLORS := {
	"ground": Color("#170f20"), "surface": Color("#271933"), "selected": Color("#3e2953"),
	"line": Color("#715584"), "accent": Color("#c9a6e7"), "ink": Color("#f1e6f8"),
	"muted": Color("#cbb7d9"), "action_ink": Color("#22152c"), "plant": Color("#c2a6d3")
}
const HEART_COLORS := {
	"ground": Color("#130d0a"), "surface": Color("#261910"), "selected": Color("#493022"),
	"line": Color("#78472e"), "accent": Color("#d58d64"), "ink": Color("#f6ebd6"),
	"muted": Color("#d0ba9f"), "action_ink": Color("#271a12"), "plant": Color("#b9be94")
}
var _palette_id: StringName
## Presentation-only positions, with the same bottom-to-top roots as class paths.
## Cross-branch anchors are inspectable references, never additional purchases.
const HEART_LAYOUTS := [
	{"heart":Vector2(350,275),"clearing_1":Vector2(195,115),"cultivation_grounds":Vector2(505,115)},
	{"heart":Vector2(600,515),"clearing_1":Vector2(130,400),"cultivation_grounds":Vector2(730,400),
		"seed_conservation":Vector2(360,400),"seed_archive":Vector2(500,400),
		"irrigation":Vector2(130,285),"pollination_bloom":Vector2(370,285),"nursery":Vector2(750,285),"vital_roots":Vector2(1120,285),
		"sprinkler_effectiveness":Vector2(70,170),"sprinkler_coverage":Vector2(195,170),
		"pollination_bloom_effectiveness":Vector2(310,170),"pollination_bloom_coverage":Vector2(435,170),
		"refinement_grove":Vector2(560,170),"nursery_effectiveness":Vector2(690,170),"nursery_coverage":Vector2(820,170),"bud_sanctuary":Vector2(945,170),
		"vital_roots_effectiveness":Vector2(1060,170),"vital_roots_coverage":Vector2(1185,170),
		"refinement_grove_effectiveness":Vector2(495,55),"refinement_grove_coverage":Vector2(625,55),
		"bud_sanctuary_effectiveness":Vector2(880,55),"bud_sanctuary_coverage":Vector2(1010,55)},
	{"heart":Vector2(350,340),"careful_gathering":Vector2(95,240),"wild_harvest":Vector2(95,137),"refined_gathering":Vector2(95,35),
		"botanical_awareness":Vector2(255,240),"root_resonance":Vector2(255,137),"checkpoint_deposit":Vector2(455,240),
		"deep_root_network":Vector2(390,137),"reaching_tendrils":Vector2(525,137),"monster_studies":Vector2(620,240)}
]
signal refresh_requested(selection: Dictionary)
signal requested(command: String, data: Dictionary)
var _facts: Dictionary = {}
var _inspect_active_class := false
var research_tabs: TabBar
var tree_scroll: ScrollContainer
var scroll_reset_version: int=0
var tree: Control
var details: RichTextLabel
var tabs: TabBar
var notice: Label
var chosen := ""
var previewed := ""
var portraits := {}
var heart_buttons: HBoxContainer
var heart_start_button: Button
var tree_hint: Label
var class_pick: OptionButton
var learn_button: Button
var refund_button: Button
var inspected_class := 0
var from_crafting := false
var close_button: Button
var elapsed := 0.0
var nodes: Array = []
func _ready() -> void:
	var heading := Label.new()
	heading.text = "Living Roots"
	var heading_font := SystemFont.new()
	heading_font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	heading.add_theme_font_override("font", heading_font)
	heading.add_theme_font_size_override("font_size",32)
	add_child(heading)
	tabs = TabBar.new()
	for name_text in ["Seeds", "Heart / Knowledge", "Classes"]:
		tabs.add_tab(name_text)
	add_child(tabs)
	tabs.tab_changed.connect(change_tab)
	class_pick=OptionButton.new()
	for c in Classes.DEFINITIONS.size():
		class_pick.add_item("Class path: "+Classes.DEFINITIONS[c].name,c)
	add_child(class_pick)
	class_pick.item_selected.connect(func(index): inspected_class=class_pick.get_item_id(index);chosen="";previewed="";refresh())
	research_tabs = TabBar.new()
	research_tabs.focus_mode = Control.FOCUS_ALL
	for branch in HeartCatalog.BRANCHES: research_tabs.add_tab(branch)
	add_child(research_tabs)
	research_tabs.tab_changed.connect(func(_index):
		chosen = ""
		previewed = ""
		tree.selected = ""
		tree.set_hover("")
		refresh()
		request_tree_base())
	var row := HBoxContainer.new()
	add_child(row)
	var scroll := ScrollContainer.new()
	tree_scroll=scroll
	scroll.custom_minimum_size = Vector2(710,clampf(get_viewport_rect().size.y * 0.49,290,400))
	row.add_child(scroll)
	tree = preload("res://progression_tree.gd").new()
	scroll.add_child(tree)
	tree.node_selected.connect(select_node)
	tree.node_hovered.connect(func(id): previewed=id; show_details())
	tree.pan_requested.connect(func(delta: Vector2):
		tree_scroll.scroll_horizontal+=roundi(delta.x)
		tree_scroll.scroll_vertical+=roundi(delta.y))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 240
	row.add_child(side)
	details = RichTextLabel.new()
	details.custom_minimum_size = Vector2(240,330)
	details.bbcode_enabled = true
	details.scroll_active = true
	side.add_child(details)
	var hint := Label.new()
	tree_hint=hint
	hint.text = "Select a seed to inspect it. ? marks an undiscovered species."
	hint.add_theme_font_size_override("font_size",12)
	add_child(hint)
	var class_buttons:=HBoxContainer.new()
	add_child(class_buttons)
	learn_button=Button.new()
	learn_button.text="Learn · 1 point"
	class_buttons.add_child(learn_button)
	learn_button.pressed.connect(func():
		var pieces:=chosen.split("_")
		if pieces.size()==3 and pieces[2].is_valid_int():
			_garden_request("learn_%d_%d"%[int(pieces[1]),int(pieces[2])])
		refresh())
	refund_button=Button.new()
	refund_button.text="Refund class points"
	refund_button.tooltip_text="Refund class choices at the Heart between expeditions."
	class_buttons.add_child(refund_button)
	refund_button.pressed.connect(func(): _garden_request("respec_%d"%inspected_class);refresh())
	heart_buttons=HBoxContainer.new()
	add_child(heart_buttons)
	heart_start_button=Button.new()
	heart_start_button.theme_type_variation = &"PrimaryButton"
	heart_start_button.text="Begin research"
	heart_buttons.add_child(heart_start_button)
	research_tabs.focus_neighbor_bottom=research_tabs.get_path_to(tree)
	tree.focus_neighbor_top=tree.get_path_to(research_tabs)
	tree.focus_neighbor_bottom=tree.get_path_to(heart_start_button)
	heart_start_button.focus_neighbor_top=heart_start_button.get_path_to(tree)
	tree.node_confirmed.connect(func(_id):
		if tabs.current_tab==1 and not heart_start_button.disabled: heart_start_button.grab_focus())
	heart_start_button.pressed.connect(func():
		var selected_node: Dictionary=tree.node_at(chosen)
		if selected_node.get("reference",false):
			var id := chosen
			research_tabs.current_tab=HeartCatalog.BRANCHES.find(selected_node.branch)
			select_node(id)
		elif chosen.begins_with("heart_") and selected_node.get("purchasable",false) and bool(_facts.get("may_start_research",false)):
			_garden_request("heart_start_" + chosen.trim_prefix("heart_"))
		refresh()
		tree.grab_focus())
	notice = Label.new()
	notice.custom_minimum_size.x = 900
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_font_size_override("font_size",12)
	add_child(notice)
	close_button=Button.new()
	close_button.text="Close"
	close_button.pressed.connect(func(): requested.emit("close_progression",{"from_crafting":from_crafting}))
	add_child(close_button)
	_update_tab_layout()
	refresh()
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			from_crafting=false
		else:
			request_tree_base())
func open_from_crafting() -> void:
	from_crafting=true
	if tabs.current_tab==2:
		change_tab(2)
	else:
		tabs.current_tab=2
	requested.emit("open_progression",{})

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	if elapsed >= 0.25:
		elapsed = 0
		refresh()
func _garden_request(action: String) -> void:
	requested.emit("garden_action",{"action":action})
func known_flags() -> Array:
	return _facts.get("known_seeds",Seeds.counts(false)).duplicate()
func stocks() -> Array:
	return _facts.get("seed_stock",Seeds.counts()).duplicate()

func refresh() -> void:
	if tree == null: return
	refresh_requested.emit({"tab":tabs.current_tab,"chosen":chosen})

func _update_tab_layout() -> void:
	_apply_tab_palette()
	var class_tab: bool=tabs.current_tab==2
	var heart_tab: bool=tabs.current_tab==1
	research_tabs.visible=heart_tab
	tree.enable_navigation(heart_tab)
	tree_scroll.custom_minimum_size.y=clampf(get_viewport_rect().size.y*(0.56 if heart_tab else 0.49),290,415 if heart_tab else 400)
	class_pick.visible=class_tab
	learn_button.get_parent().visible=class_tab
	heart_buttons.visible=heart_tab
	close_button.text="Back to weapon crafting" if from_crafting else "Close"

func _apply_tab_palette() -> void:
	var id: StringName = &"seeds"
	var colors := SEED_COLORS
	match tabs.current_tab:
		1:
			id = &"heart"
			colors = HEART_COLORS
		2:
			id = StringName(Classes.DEFINITIONS[inspected_class].id)
			colors = GateArt.PALETTES[id]
	if id == _palette_id: return
	_palette_id = id
	theme = GateArt.make_theme(colors)
	tree.palette = colors
	tree.queue_redraw()
	var frame := get_parent() as PanelContainer
	if frame != null:
		frame.add_theme_stylebox_override("panel", GateArt.panel_style(colors))

func present(facts: Dictionary) -> void:
	if facts.is_empty() or tree == null: return
	_facts = facts.duplicate(true)
	if _inspect_active_class:
		inspected_class=int(_facts.class_id)
		class_pick.select(inspected_class)
		_inspect_active_class=false
	_update_tab_layout()
	var class_tab := tabs.current_tab == 2
	var heart_tab := tabs.current_tab == 1
	var known := known_flags()
	var counts := stocks()
	nodes = seed_nodes(known,counts) if tabs.current_tab==0 else heart_nodes() if tabs.current_tab==1 else class_nodes()
	tree.set_nodes(nodes)
	var at_altar := bool(_facts.at_altar)
	refund_button.disabled=not bool(_facts.may_respec)
	var can_learn:=false
	if class_tab and bool(_facts.may_learn):
		var pieces:=chosen.split("_")
		var data: Dictionary=_facts.profile
		if pieces.size()==3 and pieces[2].is_valid_int():
			var c:=int(pieces[1])
			var n:=int(pieces[2])
			var connected = Classes.connected_tree(c)
			if connected != null:
				can_learn = connected.refusal(data,n).is_empty()
	learn_button.disabled=not can_learn
	if heart_tab:
		var state: Dictionary=_facts.get("heart",{})
		var owns: bool=bool(_facts.may_start_research)
		var node: Dictionary=tree.node_at(chosen)
		heart_start_button.disabled=not owns or not node.get("purchasable",false) or node.get("unlocked",false) or not str(_facts.research_refusal).is_empty()
		heart_start_button.text="Select a research node" if node.is_empty() else "Unlocked" if node.get("unlocked",false) else "Unlock · %d Knowledge" % int(node.get("cost",0))
		if node.get("purchasable",false) and not node.unlocked and not bool(_facts.is_host):
			heart_start_button.text="Host unlocks · %d Knowledge" % int(node.cost)
		if node.get("reference",false):
			heart_start_button.text="View " + node.branch
			heart_start_button.disabled=false
		for i in HeartCatalog.BRANCHES.size():
			var branch: String=HeartCatalog.BRANCHES[i]
			var purchases: Array=HeartCatalog.DEFINITIONS.filter(func(entry):return entry.get("branch", "")==branch)
			var taken: int=purchases.filter(func(entry):return state.get("unlocked",[]).has(entry.id)).size()
			research_tabs.set_tab_title(i,"%s · %d/%d" % [branch,taken,purchases.size()])
	notice.text = ("Combine seeds at the Altar. Failed combinations return materials and a clue." if at_altar else "Identify and combine seeds at the Altar.")
	if class_tab:
		var class_profile: Dictionary=_facts.profile
		refund_button.text="Refund historical class choices" if not Classes.connected_tree(inspected_class).eligible(class_profile) else "Refund class choices"
	if class_tab:
		var data: Dictionary=_facts.profile
		var connected = Classes.connected_tree(inspected_class)
		var class_name_text: String=Classes.DEFINITIONS[inspected_class].name
		if not connected.eligible(data):
			notice.text="%s has preserved historical investments. Refund this class at the Heart to activate its connected tree; Class XP is preserved." % class_name_text
		elif not connected.valid(data):
			notice.text="Connected %s data needs review before it can change." % class_name_text
		else:
			var level: int=connected.level(data)
			notice.text="%s level %d / %d · %d XP · %d available" % [class_name_text,level,
				connected.XP_THRESHOLDS.size(),data.xp[inspected_class],level-connected.path(data).size()]
	tree_hint.text="Select an upgrade to inspect it. Roots mark your chosen path." if class_tab else "Select a seed to inspect it. ? marks an undiscovered species."
	if heart_tab:
		var state: Dictionary=_facts.get("heart",{})
		notice.text="Lifetime Knowledge %d · Available Knowledge %d · %s"%[int(_facts.knowledge),state.get("insight",0),HeartCatalog.phase_name(int(state.get("phase",0)))]
		tree_hint.text="Select a node · Arrows/D-pad inspect · Middle-drag/scroll pan · Bright ring: available · Roots: prerequisites"
	if not str(_facts.notice).is_empty():
		notice.text += "\n"+str(_facts.notice)
	show_details()
func seed_nodes(known: Array,counts: Array) -> Array:
	var result: Array=[]
	var tiers: Dictionary={}
	for i in Seeds.DEFINITIONS.size():
		var d: Dictionary=Seeds.DEFINITIONS[i]
		if not tiers.has(d.tier): tiers[d.tier]=[]
		tiers[d.tier].append(i)
	var width := 700.0
	for row in tiers.values():
		width = maxf(width, row.size()*170.0+30.0)
	var base_y := maxf(325.0, (tiers.size()-1)*70.0+45.0)
	for i in Seeds.DEFINITIONS.size():
		var d: Dictionary=Seeds.DEFINITIONS[i]
		var siblings: Array=tiers[d.tier]
		var x: float=width/2.0+(siblings.find(i)-(siblings.size()-1)/2.0)*170.0
		var parents: Array=[]
		var recorded: bool=_facts.get("recorded_seed_recipes",[]).has(i)
		var visible_hint: bool=d.parents.is_empty()
		for parent in d.parents:
			if recorded: parents.append(str(parent))
			visible_hint=visible_hint or (known[parent] and not Seeds.wild_only(i))
		var unlocked: bool=known[i]
		var info := "[b]%s[/b]\n%s · Tier %d\n\n%s\n\nGrowth: %ds\nStored seeds: %d\nWilds: possible from encounter %d (favours %s)." % [
			d.name,d.rarity,d.tier,Seeds.modifier_text(i),d.grow_seconds,counts[i],d.wild_min,Campaign.NAMES[int(d.biome)]]
		if not unlocked:
			info="[b]Undiscovered possibility[/b]\n\n"+(d.hint if visible_hint else "Discover lower lineages to reveal a clue.")+"\n\nUnidentified seeds can also be found deeper in the Wilds."
		if not unlocked and Seeds.wild_only(i): info="An undiscovered species of the Wilds."
		if unlocked and (Seeds.wild_only(i) or d.parents.is_empty()): info+="\n\nNatural Wilds species. No seed-producing recipe."
		elif unlocked and not recorded: info+="\n\nSpecies discovered. Seed recipe untested."
		if unlocked and recorded:
			info+="\n\nRecorded recipe: "+Seeds.NAMES[int(d.parents[0])]+" + "+Seeds.NAMES[int(d.parents[1])]+"."
		result.append({"id":str(i),"label":d.name,"parents":parents,"position":Vector2(x,base_y-(int(d.tier)-1)*70),"unlocked":unlocked,"detail":info,"color":d.color,"icon":portrait(str(d.id)) if unlocked else null,"summary":(str(d.name)+" · "+str(d.rarity)+"\n"+Seeds.modifier_text(i)) if unlocked else ("An undiscovered species of the Wilds." if Seeds.wild_only(i) else "Undiscovered seed\n"+(str(d.hint) if visible_hint else "Discover lower lineages to reveal a clue."))})
	return result
func heart_nodes() -> Array:
	var state: Dictionary = _facts.get("heart",{})
	var known: Array = state.get("unlocked",["heart"])
	var result: Array = []
	var branch: String=HeartCatalog.BRANCHES[research_tabs.current_tab]
	var positions: Dictionary=HEART_LAYOUTS[research_tabs.current_tab]
	# The catalog decides which purchases and ancestor references exist; layout
	# coordinates never become a second catalog or hide a newly added purchase.
	var visible_ids := {"heart":true}
	for node in HeartCatalog.DEFINITIONS:
		if node.get("branch","")==branch:visible_ids[node.id]=true
	for i in range(HeartCatalog.DEFINITIONS.size()-1,-1,-1):
		var node: Dictionary=HeartCatalog.DEFINITIONS[i]
		if visible_ids.has(node.id):
			for parent in node.parents:visible_ids[parent]=true
	var spare_x:=700.0
	for at: Vector2 in positions.values():spare_x=maxf(spare_x,at.x)
	for node: Dictionary in HeartCatalog.DEFINITIONS:
		if not visible_ids.has(node.id):continue
		var node_id: String=node.id
		var node_position: Vector2=positions.get(node_id,Vector2(spare_x+145.0,115.0))
		if not positions.has(node_id):spare_x=node_position.x
		var starting: bool=node_id=="heart"
		var reference: bool=not starting and node.get("branch","")!=branch
		var owned: bool = known.has(node.id)
		var reason := ""
		var requirements: Array[String] = []
		var parents: Array[String] = []
		for parent in node.parents:
			var dependency := HeartCatalog.get_node(parent)
			var label := str(dependency.name)
			if dependency.has("branch") and dependency.branch != branch: label += " (" + str(dependency.branch) + ")"
			requirements.append(label)
			parents.append("heart_"+str(parent))
			if not known.has(parent): reason = "Requires " + label + "."
		if reason.is_empty() and int(state.get("insight",0)) < node.insight:
			reason = "Need %d more Knowledge." % (node.insight - int(state.get("insight",0)))
		var status := "Unlocked" if owned else "Available" if reason.is_empty() else "Locked"
		var levels := _research_levels(node_id,known)
		var detail := "[b]%s[/b]\n%s\n\n%d Knowledge · %s" % [node.name,node.description,node.insight,status]
		if not requirements.is_empty(): detail += "\nRequires " + ", ".join(requirements) + "."
		if not str(levels.get("detail","")).is_empty(): detail += "\n\n" + levels.detail
		if reference: detail += "\n\nResearch in " + str(node.branch) + "."
		if starting: detail += "\n\nStarting node; no research purchase required."
		if not owned and not reason.is_empty(): detail += "\n" + reason
		var badge := "Owned" if owned else "%d K" % node.insight
		if levels.has("rank"): badge = "Lv %d/2 · %s" % [levels.rank,badge]
		if reference: badge = "Other branch"
		if starting: badge = "Starting node"
		var summary := "%s · %s\n%s" % [node.name,status,node.description]
		if levels.has("detail"): summary += "\n" + levels.detail
		if not owned and not reason.is_empty(): summary += "\n" + reason
		if reference: summary += "\nFrom " + str(node.branch)
		result.append({"id":"heart_"+node_id,"label":node.name,"research_caption":_heart_caption(node.name),"position":node_position,
			"parents":parents,"unlocked":owned,"available":not owned and reason.is_empty(),"show_route":true,"research":true,
			"purchasable":not starting and not reference,"reference":reference,"branch":str(node.get("branch","")),
			"cost":node.insight,"badge":badge,"color":"#c9d9ab" if owned else "#f1d998" if reason.is_empty() else "#b5b9a8",
			"badge_color":"#9bc982" if owned else "#d8bd78" if reason.is_empty() else "#9b9e90",
			"detail":detail,"summary":summary,"rank":levels.get("rank",-1)})
	return result

func _heart_caption(name_text: String) -> String:
	var lines:=PackedStringArray()
	var line:=""
	for word in name_text.split(" "):
		var candidate:=word if line.is_empty() else line+" "+word
		if not line.is_empty() and ThemeDB.fallback_font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>116.0:
			lines.append(line)
			line=word
		else: line=candidate
	if not line.is_empty(): lines.append(line)
	return "\n".join(lines)

func _research_levels(id: String, known: Array) -> Dictionary:
	# The current catalog is one-time purchases: each structure has two
	# independent base-to-improved tracks, not a repeatable Knowledge purchase.
	for kind: String in Structures.DEFINITIONS:
		var definition: Dictionary=Structures.DEFINITIONS[kind]
		if not definition.has("effect"):continue
		var base: String=definition.research
		var effect:=kind+"_effectiveness"
		var coverage:=kind+"_coverage"
		var base_level:=int(known.has(base))
		var effectiveness:=2 if known.has(effect) else base_level
		var radius:=2 if known.has(coverage) else base_level
		if id==base:return {"detail":"Effectiveness %d/2 · Coverage %d/2" % [effectiveness,radius]}
		if id==effect:return {"rank":effectiveness,"detail":"Effectiveness level %d/2" % effectiveness}
		if id==coverage:return {"rank":radius,"detail":"Coverage level %d/2" % radius}
	var root_base:=int(known.has("checkpoint_deposit"))
	var capacity:=2 if known.has("deep_root_network") else root_base
	var frequency:=2 if known.has("reaching_tendrils") else root_base
	if id=="checkpoint_deposit":return {"detail":"Deposit capacity %d/2 · Appearance %d/2" % [capacity,frequency]}
	if id=="deep_root_network":return {"rank":capacity,"detail":"Deposit capacity level %d/2" % capacity}
	if id=="reaching_tendrils":return {"rank":frequency,"detail":"Appearance level %d/2" % frequency}
	return {}
func class_nodes() -> Array:
	return connected_nodes(_facts.profile,inspected_class)

func connected_nodes(data: Dictionary, c: int) -> Array:
	var connected = Classes.connected_tree(c)
	var base := "class_%d_base" % c
	var title: String=Classes.DEFINITIONS[c].name
	var level: int=connected.level(data)
	var selected: Array=connected.path(data) if connected.eligible(data) else []
	var focus_id: String=connected.focus(data) if connected.eligible(data) else ""
	var focus: String=Classes.focus_name(focus_id)
	var starting_ability: String=Skills.resolve(c,0,data).name if not focus_id.is_empty() else ""
	var base_y := 628.0
	var introduction := "%s · Lv %d\n%s\n\nChoose one node per level through level 6. Follow a connected root into each next tier; crossing lanes preserves your starting Q." % [title,level,focus if not focus.is_empty() else "Choose a starting focus"]
	if not connected.eligible(data):
		introduction += "\n\nHistorical investments are preserved. Refund this class at the Heart to activate the connected tree without losing Class XP."
	var result: Array=[{"id":base,"label":title,"parents":[],"position":Vector2(350,base_y),
		"unlocked":true,"color":"#c4be83","detail":introduction,
		"summary":title+" · "+", ".join(connected.LANES),"caption":title}]
	var nodes_by_id: Dictionary={}
	for i in connected.nodes.size():
		nodes_by_id[connected.nodes[i].id]="class_%d_%d" % [c,connected.REQUEST_OFFSET+i]
	for i in connected.nodes.size():
		var node: Dictionary=connected.nodes[i]
		var index: int=connected.REQUEST_OFFSET+i
		var learned: bool=selected.has(node.id)
		var reason: String=connected.refusal(data,index)
		var is_ready := reason.is_empty()
		var parents: Array=[base] if node.parents.is_empty() else node.parents.map(func(id):return nodes_by_id[id])
		var description: String=node.description
		match c:
			0: description=preload("res://warden_connected_tree.gd").description(node,focus_id,starting_ability)
			1: description=Classes.Weaver.description(node,focus_id,starting_ability)
			2: description=Classes.Ranger.description(node,focus_id,starting_ability)
			3: description=Classes.Reaper.description(node,focus_id,starting_ability)
			4: description=preload("res://connected_class_tree.gd").focus_text(node.description,starting_ability)
		if c==2 and node.id in ["trail_ward","clear_trail"] and not starting_ability.is_empty():
			description+="\nSupport radius: %.2f m." % Skills.resolve(c,0,data).ranger_support_radius
		var summary: String=node.name+" · "+connected.LANES[node.lane]+"\n"+description
		if node.tier==0 and connected.eligible(data):
			var candidate: Dictionary=data.duplicate(true)
			if not learned:candidate[connected.profile_key]=connected.state([node.id])
			summary+="\n"+Skills.describe(Skills.resolve(c,0,candidate))
		var detail: String=summary+"\n\nLevel %d · %s" % [node.level,"Learned" if learned else "Available" if is_ready else "Locked"]
		if not is_ready and not learned:detail+="\n"+reason
		result.append({"id":nodes_by_id[node.id],"label":node.name,"parents":parents,
			"position":Vector2(145+205*int(node.lane),base_y-98-88*int(node.tier)),"unlocked":learned,
			"available":is_ready,"show_route":true,"color":Classes.Warden.COLORS[node.lane],
			"summary":summary,"detail":detail,"caption":node.name if node.tier==0 else ""})
	return result

func select_node(id: String) -> void:
	previewed=""
	chosen=id
	tree.selected=id
	refresh()
	if tabs.current_tab==1:
		scroll_reset_version+=1
		apply_tree_base.call_deferred(scroll_reset_version)
func show_details() -> void:
	for node in nodes:
		if node.id==(previewed if not previewed.is_empty() else chosen):
			details.text=node.get("summary",str(node.label)+"\n"+str(node.detail).split("\n\n")[0]) if not previewed.is_empty() else node.detail
			return
	if tabs.current_tab==1:
		details.text="[b]Heart / Knowledge[/b]\n\nResearch Garden upgrades and planting beds. Unlocks take effect immediately.\n\nSelect a technology to inspect it."
		return
	if tabs.current_tab==2:
		details.text="[b]Class progression[/b]\n\nSelect a node to see its requirements and what it unlocks."
		return
	details.text="[b]Seed discoveries[/b]\n\nSelect a seed to inspect it. Roots connect successfully tested seed recipes. Undiscovered nodes may offer breeding clues."


func portrait(key: String) -> Texture2D:
	if not portraits.has(key):
		portraits[key]=load("res://assets/ui/seeds/"+key+".png")
	return portraits[key]


func change_tab(index: int) -> void:
	scroll_reset_version+=1
	chosen=""
	previewed=""
	tree.set_hover("")
	tree.selected=""
	if index==2 and class_pick!=null:
		_inspect_active_class=true
	refresh()
	request_tree_base()


func request_tree_base() -> void:
	if tabs==null or tabs.current_tab not in [1,2]: return
	scroll_reset_version+=1
	apply_tree_base.call_deferred(scroll_reset_version)
func apply_tree_base(version: int) -> void:
	# Containers need their visible layout before scrollbar limits are trustworthy.
	await get_tree().process_frame
	await get_tree().process_frame
	if version!=scroll_reset_version or not is_visible_in_tree() or tabs.current_tab not in [1,2]: return
	if tabs.current_tab==1 and not chosen.is_empty():
		var selected_node: Dictionary=tree.node_at(chosen)
		if not selected_node.is_empty():
			_ensure_research_visible(selected_node.position)
			return
	var bar:=tree_scroll.get_v_scroll_bar()
	tree_scroll.scroll_vertical=maxi(0,ceili(bar.max_value-bar.page))
	var base_id: String="heart_heart" if tabs.current_tab==1 else "class_%d_base"%inspected_class
	for node in nodes:
		if node.id==base_id:
			tree_scroll.scroll_horizontal=maxi(0,roundi(Vector2(node.position).x-tree_scroll.size.x*.5))
			break

func _ensure_research_visible(at: Vector2) -> void:
	# Directional focus can select a node outside the currently visible portion.
	# Keep its clickable circle, name and rank badge fully inside the scroll view.
	var origin:=Vector2(tree_scroll.scroll_horizontal,tree_scroll.scroll_vertical)
	var extent:=tree_scroll.size-Vector2(17,17)
	var first:=at-Vector2(64,38)
	var last:=at+Vector2(64,86)
	if first.x<origin.x:origin.x=first.x
	if last.x>origin.x+extent.x:origin.x=last.x-extent.x
	if first.y<origin.y:origin.y=first.y
	if last.y>origin.y+extent.y:origin.y=last.y-extent.y
	tree_scroll.scroll_horizontal=maxi(0,roundi(origin.x))
	tree_scroll.scroll_vertical=maxi(0,roundi(origin.y))
