extends RefCounted
const Catalog = preload("res://developer_arena/tuning.gd")
const Presets = preload("res://developer_arena/tuning_presets.gd")
var panel: Control
var tuning: RefCounted
var store: RefCounted
var category := TabContainer.new()
var search := LineEdit.new()
var modified := CheckButton.new()
var rows := {}
var lab: Control
var visual_property := OptionButton.new()
var name_entry := LineEdit.new()
var saved := OptionButton.new()
var graphics_info := Label.new()
var feedback := Label.new()
var decision := ConfirmationDialog.new()
var confirm_action: Callable

func setup(workbench: Control, parent: Control) -> void:
	panel=workbench
	tuning=panel.world.developer_tuning
	store=Presets.new(panel.world)
	search.placeholder_text="Search objects and properties"
	parent.add_child(search)
	modified.text="Modified only"
	parent.add_child(modified)
	parent.add_child(category)
	for group in ["Gameplay","Garden","World","Visuals","Presets"]:
		var page:=VBoxContainer.new()
		page.name=group
		category.add_child(page)
		if group=="Presets":
			preset_page(page)
			continue
		if group=="World":
			var original := CheckButton.new()
			original.text = "Use production Wilds art with local graphics"
			original.button_pressed = tuning.showing_wilds_baseline
			original.toggled.connect(func(enabled: bool): tuning.compare_wilds(panel.world,enabled))
			page.add_child(original)
		if group=="Visuals":
			graphics_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			page.add_child(graphics_info)
			playback(page)
		var ids: Array=[]
		for id in Catalog.PROPERTIES:
			if Catalog.PROPERTIES[id].category!=group: continue
			ids.append(id)
			property_row(page,id)
		panel.command(page,"Reset "+group,func():tuning.reset(panel.world,ids);refresh())
	var actions := HBoxContainer.new()
	parent.add_child(actions)
	panel.command(actions,"Apply pending changes",func():tuning.apply(panel.world,Catalog.PROPERTIES.keys());refresh())
	panel.command(actions,"Reset all",func():tuning.reset(panel.world,Catalog.PROPERTIES.keys());refresh())
	parent.add_child(feedback)
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	search.text_changed.connect(search_properties)
	modified.toggled.connect(func(_v):refresh())
	category.tab_changed.connect(func(_v):refresh())
	panel.add_child(decision)
	decision.confirmed.connect(func():if confirm_action.is_valid(): confirm_action.call())
	refresh()

func property_row(parent: Control,id: String) -> void:
	var d: Dictionary = Catalog.PROPERTIES[id]
	var box:=VBoxContainer.new()
	parent.add_child(box)
	var name_label:=Label.new()
	name_label.text="%s · %s (%s)"%[d.object_name,d.label,d.unit]
	box.add_child(name_label)
	var values:=Label.new()
	box.add_child(values)
	var controls:=HBoxContainer.new()
	box.add_child(controls)
	var slider:=HSlider.new()
	var number:=SpinBox.new()
	for input in [slider,number]:
		input.min_value=d.minimum
		input.max_value=d.maximum
		input.step=d.step
		controls.add_child(input)
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.x=100
	number.step=d.step if d.unit in ["pieces","off/on","°"] else 0.01
	number.suffix=d.unit
	var tint: ColorPickerButton
	if id.ends_with(".hue"):
		tint=ColorPickerButton.new()
		tint.custom_minimum_size.x=36
		tint.edit_alpha=false
		tint.tooltip_text="Choose hue. The effect preserves its material saturation and brightness."
		controls.add_child(tint)
		tint.color_changed.connect(func(value: Color): change(id,roundf(value.h*360.0)))
	panel.command(controls,"Reset",func():tuning.reset(panel.world,[id]);refresh())
	var timing:=Label.new()
	timing.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	timing.text=d.timing
	box.add_child(timing)
	rows[id]={"box":box,"values":values,"slider":slider,"number":number,"tint":tint}
	slider.value_changed.connect(func(value):change(id,value))
	number.value_changed.connect(func(value):change(id,value))

func search_properties(term: String) -> void:
	if not term.is_empty():
		var matches: Array[String]=[]
		for id in Catalog.PROPERTIES:
			var d: Dictionary=Catalog.PROPERTIES[id]
			if " ".join([d.category,d.object_name,d.label,id]).containsn(term): matches.append(d.category)
		var current:=category.get_current_tab_control()
		if not matches.is_empty() and (current==null or not str(current.name) in matches):
			category.current_tab=category.get_node(matches[0]).get_index()
	refresh()

func change(id: String,value: float) -> void:
	if not tuning.request(panel.world,id,value):
		feedback.text="Value refused."
		return
	if Catalog.PROPERTIES[id].category=="Visuals" and lab!=null and lab.is_visible_in_tree():
		if id in ["rupture.repeat_labels","text.detail"]:
			feedback.text="Applied to live combat captions, not the detached preview."
		elif lab.selection.selected==3:
			feedback.text="Applied. Replay tuned impact to inspect it in the world."
		elif preview_control(id):
			lab.preview_edit()
			feedback.text="Experimental preview updated. Select Production baseline to compare the same phase."
			if lab.selection.selected in [6,7] and not lab.water.button_pressed:
				feedback.text="Applied. Enable Water supplied to see the water effect."
		else:
			feedback.text="Applied. Choose the matching effect to preview this property."
	refresh()

func refresh() -> void:
	if not tuning.authorized(panel.world): return
	graphics_info.text="Visual changes apply immediately. Editing a preview control shows Experimental art; Production baseline compares the same phase. Live combat still uses local graphics (%s)." % panel.world.app_settings.values.graphics.level
	if lab!=null: lab.refresh_ambient()
	for id in rows:
		var row: Dictionary=rows[id]
		var d: Dictionary = Catalog.PROPERTIES[id]
		var base: float=tuning.baseline(id)
		var proposed: float=tuning.requested(id)
		var actual: float=tuning.applied(id)
		var label: String=" ".join([d.category,d.object_name,d.label,id])
		var changed:=not is_equal_approx(base,proposed) or not is_equal_approx(base,actual)
		row.box.visible=(not modified.button_pressed or changed) and (search.text.is_empty() or label.containsn(search.text))
		if d.category=="Visuals" and search.text.is_empty() and not modified.button_pressed:
			row.box.visible=visual_property.get_selected_metadata()==id
		row.slider.set_value_no_signal(proposed)
		row.number.set_value_no_signal(proposed)
		if row.tint!=null:row.tint.color=Color.from_hsv(proposed/360.0,0.6,0.97)
		var state: String="Pending Apply" if not is_equal_approx(proposed,actual) else "Applied" if changed else "Production"
		if state=="Applied" and id in [Catalog.SPEAR,Catalog.FLORA,Catalog.IMPACT]: state="Ready for next use"
		row.values.text="Baseline %s   ·   Applied %s   ·   %s"%[String.num(base,3),String.num(actual,3),state]
		if tuning.last_used.has(id): row.values.text+="   ·   Last used %s"%String.num(tuning.last_used[id],3)
	if category.get_current_tab_control()!=null and category.get_current_tab_control().name=="Presets": refresh_names()

func playback(page: Control) -> void:
	var legacy:=VBoxContainer.new()
	lab=preload("res://developer_arena/contact_lab.gd").new()
	page.add_child(lab)
	page.add_child(legacy)
	lab.setup(panel,legacy)
	lab.selection.item_selected.connect(func(_index): populate_visual_properties(); refresh())
	lab.weapon_choice.item_selected.connect(func(_index): populate_visual_properties(); refresh())
	page.add_child(visual_property)
	visual_property.tooltip_text="Select a parameter to tune beside the preview"
	visual_property.item_selected.connect(func(_index): refresh())
	populate_visual_properties()
	var abilities:=OptionButton.new()
	var build=panel.world.combat_build(panel.world.players[panel.world.HOST])
	for i in 2:
		var skill: Dictionary=build.class_skill(i)
		abilities.add_item(skill.get("name","Ability %d"%(i+1)))
	abilities.select(tuning.replay_slot)
	abilities.item_selected.connect(func(index):if tuning.authorized(panel.world): tuning.replay_slot=index)
	legacy.add_child(abilities)
	var buttons:=HBoxContainer.new()
	legacy.add_child(buttons)
	for baseline: bool in [false,true]:
		panel.command(buttons,"Replay baseline impact" if baseline else "Replay tuned impact",func():
			if not tuning.replay(panel.world,baseline): feedback.text="Choose an equipped ability first.")

func preview_control(id: String) -> bool:
	var index: int=lab.selection.selected
	if id==Catalog.SUN: return true
	if index<4: return id.begins_with("rupture." if index==2 else "impact.") or (index==2 and id=="frost.mist")
	if index<lab.WEAPON_SEQUENCE: return id.begins_with(lab.Exhibit.GROUPS[index-4]+".")
	if index==lab.WEAPON_SEQUENCE:
		var form: String=lab.WeaponExhibit.Classes.DEFINITIONS[lab.weapon_choice.selected/3].weapons[lab.weapon_choice.selected%3].visual
		return id=="text.detail" or (id.begins_with("trail.") and form in lab.WeaponExhibit.Trail.FORMS) or (id=="projectile.tail" and lab.WeaponExhibit.Motion.is_projectile(form))
	if index==lab.DODGE: return id=="dodge.dust"
	var kind: String=lab.AFFINITY_KINDS[index-lab.AFFINITY_START]
	if kind in lab.Payoffs.PREVIEWS: return id.begins_with("payoff.")
	if kind in lab.ClassArt.PREVIEWS: return id.begins_with("class.")
	if kind in lab.Astral.PREVIEWS:
		if kind=="spirit_step": return id=="spirit.wisp"
		if kind=="wraithcast_shadow": return id=="spirit.veil"
		return id.begins_with(lab.Astral.family(kind)+".")
	if kind in lab.Shelter.PREVIEWS:
		if kind=="drenched": return id=="water.opacity"
		if kind=="vital_heal": return id=="vital.pollen"
		return id.begins_with(lab.Shelter.family(kind)+".")
	match kind:
		"fire": return id.begins_with("fire.")
		"wildfire","flashover":return id in [kind+".density",kind+".emission","fire.height","fire.embers"]
		"open": return id.begins_with("frost.")
		"thorn","patch": return id.begins_with("thorn.")
		"burning": return id in ["fire.height","fire.flicker","fire.embers","affinity.status"]
		"brittle","bleeding": return id=="affinity.status"
	return false

func populate_visual_properties() -> void:
	var selected: Variant=visual_property.get_selected_metadata() if visual_property.selected>=0 else null
	visual_property.clear()
	for id: String in Catalog.PROPERTIES:
		if not preview_control(id): continue
		var definition: Dictionary=Catalog.PROPERTIES[id]
		var live_only: bool=id in ["rupture.repeat_labels","text.detail"] or lab.selection.selected==3
		visual_property.add_item(("Live only · " if live_only else "Tune · ")+str(definition.label))
		visual_property.set_item_metadata(visual_property.item_count-1,id)
		if selected==id: visual_property.select(visual_property.item_count-1)

func preset_page(page: Control) -> void:
	page.add_child(saved)
	page.add_child(name_entry)
	name_entry.placeholder_text="Name for new, renamed or duplicated preset"
	var creation:=HBoxContainer.new()
	page.add_child(creation)
	panel.command(creation,"Save new",func():finish(store.save_new(name_entry.text),name_entry.text))
	panel.command(creation,"Rename",func():finish(store.copy_named(selection(),name_entry.text,true),name_entry.text))
	panel.command(creation,"Duplicate",func():finish(store.copy_named(selection(),name_entry.text,false),name_entry.text))
	panel.command(creation,"Delete…",func():
		var name:=selection()
		if not name.is_empty(): confirm("Delete preset “"+name+"”?",func():finish(store.remove(name,true))))
	var use:=HBoxContainer.new()
	page.add_child(use)
	panel.command(use,"Compare",func():inspect(false))
	panel.command(use,"Load…",func():inspect(true))
	panel.command(use,"Export preset",func():feedback.text=store.export_review(selection()) if not selection().is_empty() else "Choose a preset.")
	panel.command(page,"Export current changes",func():feedback.text=store.export_review())

func selection() -> String:
	return saved.get_item_text(saved.selected) if saved.selected>=0 else ""

func refresh_names(preferred: String="") -> void:
	if preferred.is_empty(): preferred=selection()
	var names: Array=store.names()
	saved.clear()
	for name in names:
		saved.add_item(name)
		if name==preferred: saved.select(saved.item_count-1)

func finish(error: String, preferred: String="") -> void:
	feedback.text=error if not error.is_empty() else "Preset updated."
	refresh_names(preferred)
	refresh()

func confirm(prompt: String, action: Callable) -> void:
	confirm_action=action
	decision.dialog_text=prompt
	decision.popup_centered()

func inspect(loading: bool) -> void:
	var name:=selection()
	if name.is_empty(): feedback.text="Choose a preset."; return
	var record: Dictionary=store.read(name)
	var report: Dictionary=store.compare(record)
	var lines:=PackedStringArray()
	var entries: Variant=record.get("properties",[])
	for e in entries if entries is Array else []:
		if e is Dictionary and report.values.has(e.get("id","")) and e.has_all(["modified","unit"]):
			lines.append("%s: baseline %s → proposed %s %s"%[e.id,tuning.baseline(e.id),e.modified,e.unit])
	for issue in report.invalid+report.conflicts: lines.append(str(issue))
	if lines.is_empty(): lines.append("Production defaults.")
	feedback.text="\n".join(lines)
	if not loading or not report.invalid.is_empty(): return
	var token: String=store.review_token(record,report)
	var prompt: String="Replace current tuning with “%s”?"%name
	if not report.conflicts.is_empty(): prompt+="\n"+"\n".join(report.conflicts)+"\nApply against the new baseline?"
	confirm(prompt,func():finish(store.load_named(name,token),name))
