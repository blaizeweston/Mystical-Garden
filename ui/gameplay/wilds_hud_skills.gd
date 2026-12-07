extends Control
## A single row of detached class, Core and card actions. Input stays with Game.

const Settings = preload("res://app_settings.gd")
const Classes = preload("res://class_catalog.gd")
const ClassIcons = preload("res://class_skill_icons.gd")
const Ledger = preload("res://affinity_card_ledger.gd")
const CardActions = preload("res://card_active_actions.gd")
const RIM = preload("res://assets/ui/wilds_hud_skill_rim.png")
const BARK = preload("res://assets/ui/root_frame.png")
const CARD_ICONS := {
	"bloodletting": preload("res://assets/ui/core_skills/thorn_line.png"),
	"wildfire": preload("res://assets/ui/core_skills/ember_wake.png"),
	"flashover": preload("res://assets/ui/core_skills/lantern_burst.png"),
	"splinterburst": preload("res://assets/ui/core_skills/ironbark.png"),
	"harvest": preload("res://assets/ui/core_skills/worldbloom.png"),
	"singularity": preload("res://assets/ui/core_skills/gravity_well.png"),
}
const INK := Color("#f5eddb")
const GOLD := Color("#efc787")
const MUTED := Color("#c8c4ad")

var entries: Array[Dictionary] = []
var targets: Array[Control] = []
var weapon_icon: Texture2D
var weapon_size := Vector2.ZERO
var weapon_visual := ""
var weapon_key := ""
var dodge_key := ""
var palette: Dictionary = {}
var _class_index := -1
var _aim_entries := 0
var _core_path := ""
var _core_icon: Texture2D
var attack_fraction := 0.0
var dodge_fraction := 0.0
var dodge_count := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in 3+Ledger.MAX_ACTIVE_ACTIONS:
		var target := Control.new()
		target.name = "SkillTooltip%d" % index
		target.mouse_filter = Control.MOUSE_FILTER_PASS
		target.hide()
		add_child(target)
		targets.append(target)
	resized.connect(_layout)


func present(state: Dictionary) -> void:
	visible = state.get("wild",false) and not state.get("fallen",false)
	if not visible: return
	var class_index := clampi(int(state.get("frame",0)),0,Classes.DEFINITIONS.size()-1)
	var definition: Dictionary = Classes.DEFINITIONS[class_index]
	var weapon: Dictionary = definition.weapons[clampi(int(state.get("weapon_kind",0)),0,definition.weapons.size()-1)]
	if class_index != _class_index:
		palette = load("res://ui/gameplay/wilds_gate_art.gd").PALETTES[definition.id]
		_class_index = class_index
	if weapon.visual != weapon_visual or weapon_icon == null:
		weapon_visual = weapon.visual
		weapon_icon = load("res://ui/gameplay/wilds_gate_art.gd").weapon_texture(weapon_visual)
		weapon_size = weapon_icon.get_size() if weapon_icon != null else Vector2.ZERO
	weapon_key = Settings.hint("attack")
	dodge_key = Settings.hint("dodge")
	attack_fraction = _remaining_fraction(state.get("attack_recovery",{}))
	var dodge: Dictionary = state.get("dodge_state",{})
	dodge_fraction = _remaining_fraction(dodge)
	var capacity := int(dodge.get("capacity",1))
	dodge_count = "%d/%d" % [int(dodge.get("available",0)),capacity] if capacity>1 else ""
	var names: Array = state.get("skill_names",["Class skill 1","Class skill 2"])
	var cooldowns: Array = state.get("skill_cooldowns",[0.0,0.0])
	var tips: Array = state.get("skill_tooltips",["",""])
	entries.clear()
	for index in 2:
		var name_text := str(names[index])
		var key := Settings.hint("class_skill" if index==0 else "class_skill_two")
		entries.append(_entry(name_text,key,ClassIcons.icon(name_text.trim_suffix(" •")),float(cooldowns[index]),str(tips[index]),palette.plant))
	var core: Dictionary = state.get("core",{})
	if not core.is_empty():
		var path := str(core.get("icon",""))
		if path != _core_path:
			_core_path = path
			_core_icon = load(path) if not path.is_empty() else null
		entries.append(_entry(core.name,Settings.hint("core_skill"),_core_icon,float(core.remaining),str(core.get("tooltip","")),Color(core.get("color","#b6dcea"))))
	_aim_entries = entries.size()
	var cards: Array = state.get("card_actions",[])
	for index in mini(cards.size(),Ledger.MAX_ACTIVE_ACTIONS):
		var card: Dictionary = cards[index]
		entries.append(_entry(card.name,Settings.hint(CardActions.INPUTS[index]),CARD_ICONS.get(card.id),float(card.remaining),str(card.get("tooltip","")),Color("#db9ca0")))
	_layout()


func _entry(title: String, key: String, icon: Texture2D, remaining: float, tip: String, ink: Color) -> Dictionary:
	return {"title":title,"key":key,"icon":icon,"remaining":remaining,"tooltip":tip,"ink":ink}


static func _remaining_fraction(recovery: Dictionary) -> float:
	var remaining := maxf(0,float(recovery.get("remaining_ms",0)))
	return remaining / maxf(1,maxf(remaining,float(recovery.get("duration_ms",0))))


func _step() -> float:
	return minf(105.0,(size.x-76.0)/maxi(1,entries.size()))


func _diameter() -> float:
	return minf(_step()-7.0,76.0 - 6.0 * maxi(0,entries.size()-3))


func _start_x() -> float:
	return (size.x-(_step()*entries.size()+76.0))*.5


func _layout() -> void:
	if targets.is_empty(): return
	for index in targets.size():
		var target := targets[index]
		target.visible = index<entries.size() and not str(entries[index].tooltip).is_empty()
		if not target.visible: continue
		var tip: String = entries[index].tooltip
		if index<_aim_entries:
			tip += "\nHold to aim. Release to cast."
		if target.tooltip_text!=tip: target.tooltip_text=tip
		target.position = Vector2(_start_x()+76+index*_step(),0)
		target.size = Vector2(_step(),size.y)
	queue_redraw()


func _draw() -> void:
	if entries.is_empty(): return
	var x := _start_x()
	var center_y := size.y-45.0-_diameter()*.5
	var origin := Vector2(x+16,center_y+2)
	_draw_control(origin-Vector2(0,21),weapon_key,attack_fraction,true)
	_draw_control(origin+Vector2(0,21),dodge_key,dodge_fraction,false)
	var bough := Rect2(Vector2(x+75,center_y+_diameter()*.38),Vector2(_step()*entries.size(),16))
	var source_size := BARK.get_size()
	draw_texture_rect_region(BARK,bough,Rect2(source_size*Vector2(.025,.89),source_size*Vector2(.95,.098)))
	for index in entries.size():
		_draw_skill(Vector2(x+76+_step()*(index+.5),center_y),entries[index])


func _draw_control(center: Vector2, key: String, fraction: float, attack: bool) -> void:
	if attack and weapon_icon != null:
		var art := weapon_size * (31.0/maxf(weapon_size.x,weapon_size.y))
		var tilt := -.36 if weapon_visual == "bow" else 0.0
		draw_set_transform(center,tilt)
		draw_texture_rect(weapon_icon,Rect2(-art*.5,art),false,palette.metal.lightened(.35))
		draw_set_transform(Vector2.ZERO)
	elif attack:
		draw_line(center+Vector2(-4,7),center+Vector2(4,-7),palette.accent,2,true)
	else:
		for shift_x in [-3.0,3.0]:
			var at := center+Vector2(shift_x,0)
			draw_polyline(PackedVector2Array([at+Vector2(-3,-5),at+Vector2(2,0),at+Vector2(-3,5)]),palette.accent.lightened(.35),1.8,true)
	if fraction>0:
		draw_arc(center,15,0,TAU,36,Color("#68533a"),1.7,true)
		draw_arc(center,15,-PI*.5,-PI*.5+TAU*fraction,36,GOLD,2,true)
	_key(center+Vector2(17,-8),key,43)
	if not attack and not dodge_count.is_empty():
		_text_in(Rect2(center+Vector2(18,7),Vector2(42,16)),dodge_count,10,MUTED)


func _draw_skill(center: Vector2, entry: Dictionary) -> void:
	var diameter := _diameter()
	var art_size := diameter*.55
	var ready: bool = entry.remaining<=0.0
	var ink: Color = entry.ink
	draw_circle(center,diameter*.405,Color("#1a1b13").lerp(ink,.16 if ready else .07),true,-1,true)
	draw_texture_rect(RIM,Rect2(center-Vector2.ONE*diameter*.5,Vector2.ONE*diameter),false)
	var icon: Texture2D = entry.icon
	if icon != null:
		draw_texture_rect(icon,Rect2(center-Vector2.ONE*art_size*.5,Vector2.ONE*art_size),false,Color.WHITE if ready else Color(.7,.7,.65,.68))
	else:
		_text_in(Rect2(center-Vector2(15,9),Vector2(30,18)),str(entry.title).left(2),13,ink)
	_key(center+Vector2(diameter*.12,diameter*.22),str(entry.key),_step()*.42)
	var font_size := 11 if entries.size()>=5 else 12
	var caption := _skill_caption(str(entry.title),font_size,_step()-4)
	_text_in(Rect2(center+Vector2(-_step()*.5,diameter*.5+2),Vector2(_step(),30)),caption,font_size,INK)
	var status := "Ready" if ready else "%.1f s" % entry.remaining
	_text_in(Rect2(center+Vector2(-_step()*.5,diameter*.5+31),Vector2(_step(),16)),status,11,ink.lightened(.28) if ready else GOLD)


func _skill_caption(title: String, font_size: int, width: float) -> String:
	if ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=width: return title
	var split := title.rfind(" ")
	return title.substr(0,split)+"\n"+title.substr(split+1) if split>0 else title


func _key(point: Vector2, key: String, limit: float) -> void:
	var width := clampf(ThemeDB.fallback_font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+8,17,limit)
	var rect := Rect2(point,Vector2(width,16))
	draw_rect(rect,Color("#201c14"))
	draw_rect(rect,Color("#846d45"),false,1)
	_text_in(rect,key,10,INK)


func _text_in(rect: Rect2, value: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var y := rect.position.y+font_size
	for line in value.split("\n"):
		var point := Vector2(rect.position.x,y)
		draw_string_outline(font,point,line,HORIZONTAL_ALIGNMENT_CENTER,int(rect.size.x),font_size,3,Color("#0c0b08"))
		draw_string(font,point,line,HORIZONTAL_ALIGNMENT_CENTER,int(rect.size.x),font_size,color)
		y += font_size+2
