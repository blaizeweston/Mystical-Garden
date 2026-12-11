extends PanelContainer
## Presentation shared by the Garden overlay and the return-to-title popup.
signal dismissed

const UI = preload("res://root_ui.gd")
const GateArt = preload("res://ui/gameplay/wilds_gate_art.gd")
const Classes = preload("res://class_catalog.gd")
const PALETTE := {"ground":Color("#21191b"),"surface":Color("#2e2326"),"selected":Color("#493331"),
	"line":Color("#6c4b49"),"accent":Color("#efbd8d"),"ink":Color("#f4e8d8"),"muted":Color("#d5bfb7"),"action_ink":Color("#2f201d")}
const LABELS := {"damage":"Damage dealt","kills":"Enemies defeated","elites":"Elite defeats","bosses":"Boss defeats",
	"taken":"Damage taken","healing":"Effective healing provided","prevented":"Damage prevented on this character",
	"revives":"Allies revived","falls":"Times fallen","xp":"Class XP earned before forfeiture","cards":"Cards acquired","grafts":"Graft improvements"}
const OUTCOMES := {"Extraction":"You extracted","Returned fallen":"You returned fallen","Party wipe":"The party fell",
	"Abandonment":"You abandoned the expedition","Disconnected":"Connection lost during the expedition",
	"Host ended expedition":"The host ended the expedition"}
const Items = preload("res://item_catalog.gd")
const CARGO := {"Extraction":"Your carried seeds and parts are safe.",
	"Party wipe":"Only safe-pouch cargo was recoverable on this return.",
	"Returned fallen":"Only safe-pouch cargo was recoverable on this return.",
	"Abandonment":"This run’s rewards, including Class XP and safe-pouch cargo, were forfeited.",
	"Host ended expedition":"Only safe-pouch cargo was recoverable on this return."}

var _subject: Label
var _outcome: Label
var _party_outcome: Label
var _cargo: Label
var _navigation: VBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _close: Button
var _choices := ButtonGroup.new()
var _report: Dictionary = {}


func _ready() -> void:
	theme = GateArt.make_theme(PALETTE)
	add_theme_stylebox_override("panel",_surface(PALETTE.ground,PALETTE.line,15))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	_label(header,"Expedition Report",26).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subject = _label(header,"",14)
	_subject.custom_minimum_size.x = 150
	_subject.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var banner := _block(box,PALETTE.surface,10)
	_outcome = _label(banner,"",27)
	_outcome.add_theme_color_override("font_color",PALETTE.accent)
	_party_outcome = _label(banner,"",14,"GateMuted")
	_cargo = _label(banner,"",14)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",9)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(columns)
	_navigation = VBoxContainer.new()
	_navigation.custom_minimum_size.x = 148
	_navigation.add_theme_constant_override("separation",5)
	columns.add_child(_navigation)
	var detail_frame := PanelContainer.new()
	detail_frame.add_theme_stylebox_override("panel",_surface(PALETTE.surface,PALETTE.line,8))
	detail_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(detail_frame)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	detail_frame.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",8)
	_scroll.add_child(_body)
	_close = UI.button(box,"Continue",func(): dismissed.emit())
	_close.theme_type_variation = &"PrimaryButton"
	_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	get_tree().root.size_changed.connect(_fit)
	_fit()


## Voluntary return to title can retire the gameplay scene during settlement.
static func show_at_title(menu: Node, report: Dictionary) -> void:
	var dialog := PopupPanel.new()
	dialog.name = "ExpeditionResults"
	dialog.wrap_controls = false
	dialog.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	menu.add_child(dialog)
	var content := new()
	dialog.add_child(content)
	content.size = content.custom_minimum_size
	content.present(report)
	content.dismissed.connect(dialog.hide)
	dialog.popup_hide.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(content.custom_minimum_size.ceil()))
	content.focus_navigation()


func _fit() -> void:
	custom_minimum_size = Vector2(660,554).min(get_tree().root.get_visible_rect().size - Vector2(28,28)).max(Vector2(430,300))


func focus_navigation() -> void:
	if _navigation.get_child_count()>0: _navigation.get_child(0).grab_focus()


static func number(value: float) -> String:
	var fixed := ("%.2f" % absf(value)).split(".")
	var whole := fixed[0]
	var groups := PackedStringArray()
	while whole.length() > 3:
		groups.insert(0,whole.right(3))
		whole = whole.left(whole.length()-3)
	groups.insert(0,whole)
	var decimal := ("."+fixed[1]).rstrip("0").trim_suffix(".")
	return ",".join(groups) + decimal


func present(report: Dictionary) -> void:
	_report = report.duplicate(true)
	_clear(_navigation)
	var index := int(_report.personal_index)
	var personal: Dictionary = _report.players[index]
	_subject.text = "%s · %s" % [personal.name,personal.class_name]
	_subject.add_theme_color_override("font_color",_class_ink(personal.class_name))
	_outcome.text = str(OUTCOMES.get(_report.outcome,_report.outcome))
	_party_outcome.text = "Your party was still in the Wilds when you left." if _report.party_outcome=="In progress at departure" else "Party outcome · " + _outcome_label(_report.party_outcome)
	var cargo_lines := _cargo_lines(2)
	_cargo.text = "\n".join(cargo_lines) if not cargo_lines.is_empty() else str(CARGO.get(_report.outcome,""))
	_cargo.visible = not _cargo.text.is_empty()
	_choice("Whole party",-1,PALETTE.ink).button_pressed=true
	for i in _report.players.size():
		var row: Dictionary = _report.players[i]
		var caption := "%s\n%s%s" % [row.name,row.class_name," · You" if i==index else ""]
		_choice(caption,i,_class_ink(row.class_name))
	_show_page(-1)


func _cargo_lines(limit := 0) -> PackedStringArray:
	var lines := PackedStringArray()
	var cargo: Dictionary = _report.get("cargo",{})
	for bucket in ["pouch","backpack"]:
		var contents: Dictionary = cargo.get(bucket,{})
		if contents.is_empty(): continue
		var names := PackedStringArray()
		for id: String in contents:
			var item := Items.get_item(id)
			if not item.is_empty(): names.append("%d × %s" % [contents[id],item.name])
		if names.is_empty(): continue
		names.sort()
		var extra := maxi(0,names.size()-limit) if limit>0 else 0
		if extra>0:
			names.resize(limit)
			names.append("+%d more" % extra)
		var kept: bool = _report.outcome=="Extraction" or (bucket=="pouch" and _report.outcome!="Abandonment")
		var source := "Safe pouch" if bucket=="pouch" else "Backpack"
		lines.append("%s %s · %s" % [source,"kept" if kept else "lost",", ".join(names)])
	return lines


func _choice(caption: String, index: int, ink: Color) -> Button:
	var choice := UI.button(_navigation,caption,func(): _show_page(index))
	choice.button_group = _choices
	choice.toggle_mode = true
	choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
	choice.clip_text = true
	choice.tooltip_text = caption
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		choice.add_theme_color_override(state,ink)
	return choice


func _show_page(index: int) -> void:
	_clear(_body)
	_scroll.scroll_vertical=0
	if index<0:
		_overview()
		return
	var row: Dictionary = _report.players[index]
	var caption := _label(_body,"%s · %s" % [row.name,row.class_name],18)
	caption.add_theme_color_override("font_color",_class_ink(row.class_name))
	_label(_body,_outcome_label(row.outcome),14,"GateMuted")
	if index==int(_report.personal_index):
		for line in _cargo_lines(): _label(_body,line,14)
	var grid := _grid()
	for key: String in LABELS: _line(grid,LABELS[key],number(row[key]))
	for effect: String in row.affinity: _line(grid,effect+" damage",number(row.affinity[effect]))


func _overview() -> void:
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",6)
	_body.add_child(metrics)
	var seconds := floori(float(_report.elapsed_ms)/1000.0)
	var time := "%dm %02ds" % [floori(seconds/60.0),seconds%60]
	_metric(metrics,"Deepest floor",str(_report.floor))
	_metric(metrics,"Encounters cleared",str(_report.clears))
	_metric(metrics,"Time at departure",time)
	var grid := _grid()
	for key in ["kills","elites","bosses","damage","healing"]: _line(grid,LABELS[key],number(_report.party[key]))
	for key in ["damage","healing"]:
		if _report.party["unattributed_"+key]>0: _line(grid,"Unattributed "+key,number(_report.party["unattributed_"+key]))
	var roster := _grid()
	for i in _report.players.size():
		var row: Dictionary = _report.players[i]
		var tag: String = row.name + (" · You" if i==int(_report.personal_index) else "")
		_line(roster,tag,_outcome_label(row.outcome)).add_theme_color_override("font_color",_class_ink(row.class_name))


func _metric(parent: HBoxContainer, title: String, value: String) -> void:
	var tile := _block(parent,Color("#1a1417"),6)
	tile.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(tile,title,12,"GateMuted")
	_label(tile,value,18)


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",4)
	_body.add_child(grid)
	return grid


func _line(grid: GridContainer, title: String, value: String) -> Label:
	var entry := _label(grid,title,14,"GateMuted")
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var data := _label(grid,value,14)
	data.custom_minimum_size.x = minf(150,data.get_theme_font("font").get_string_size(value).x)
	data.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return entry


func _label(parent: Control, text: String, font_size: int, variation := "") -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	if not variation.is_empty(): label.theme_type_variation=StringName(variation)
	parent.add_child(label)
	return label


func _block(parent: Control, fill: Color, padding: int) -> VBoxContainer:
	var block := PanelContainer.new()
	block.add_theme_stylebox_override("panel",_surface(fill,PALETTE.line,padding))
	parent.add_child(block)
	var layout := VBoxContainer.new()
	block.add_child(layout)
	return layout


func _surface(fill: Color, line: Color, padding: int) -> StyleBoxFlat:
	var style := UI.flat_style(fill,line,1,7,padding)
	style.shadow_size=0
	return style


func _class_ink(name_text: String) -> Color:
	for definition: Dictionary in Classes.DEFINITIONS:
		if definition.name==name_text:
			var palette: Dictionary = GateArt.PALETTES[definition.id]
			return palette.accent if definition.id!="oracle" else Color("#ffda91")
	return PALETTE.ink


func _outcome_label(outcome: String) -> String:
	return str({"Extraction":"Extracted","In the Wilds":"Still in the Wilds","Abandonment":"Abandoned","Party wipe":"Fell"}.get(outcome,outcome))


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
