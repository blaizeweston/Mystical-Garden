extends Control

const Frames = preload("res://weapon_frames.gd")
const ClassIcons = preload("res://class_skill_icons.gd")
const Orb = preload("res://health_orb.gd")
const FRAME = preload("res://assets/ui/root_frame.png")
const POOL_SHADER = preload("res://health_pool.gdshader")
const Exploration = preload("res://exploration.gd")
const INK := Color("#e6ddbd")
const MUTED := Color("#acaa8a")
const GREEN := Color("#90af6a")

const ACCENT := Color("#c9b26a")
const BTN_BG := Color("#20301f")
const BTN_BG_HOVER := Color("#2f4a2b")
const BTN_BG_PRESSED := Color("#1a2718")
const BTN_BG_DISABLED := Color("#1b211a")
const BTN_BORDER := Color("#5d6f44")
const BTN_BORDER_HOVER := Color("#b7c489")
const SHADOW := Color("#05080460")

static func flat_style(bg: Color, border: Color, border_w: int = 2, radius: int = 7, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(border_w)
	s.border_color = border
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad + 6
	s.content_margin_right = pad + 6
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	s.anti_aliasing = true
	s.shadow_color = SHADOW
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", flat_style(BTN_BG, BTN_BORDER))
	t.set_stylebox("hover", "Button", flat_style(BTN_BG_HOVER, BTN_BORDER_HOVER))
	t.set_stylebox("pressed", "Button", flat_style(BTN_BG_PRESSED, ACCENT))
	t.set_stylebox("hover_pressed", "Button", flat_style(BTN_BG_HOVER, ACCENT))
	var focus := flat_style(Color.TRANSPARENT, Color("#efda97"), 2, 7, 0)
	focus.draw_center = false
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("focus", "CheckBox", focus)
	t.set_stylebox("disabled", "Button", flat_style(BTN_BG_DISABLED, Color("#3a4432")))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color("#f3ecc9"))
	t.set_color("font_pressed_color", "Button", ACCENT)
	t.set_color("font_focus_color", "Button", Color("#f3ecc9"))
	t.set_color("font_disabled_color", "Button", Color("#6b7360"))
	t.set_font_size("font_size", "Button", 15)
	t.set_type_variation("PrimaryButton", "Button")
	t.set_stylebox("normal", "PrimaryButton", flat_style(Color("#3b4d29"), Color("#a19456")))
	t.set_stylebox("hover", "PrimaryButton", flat_style(Color("#4c6335"), Color("#e2cf88")))
	t.set_color("font_color", "CheckBox", MUTED)
	t.set_color("font_hover_color", "CheckBox", INK)
	t.set_color("font_pressed_color", "CheckBox", ACCENT)
	t.set_font_size("font_size", "CheckBox", 14)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_outline_color", "Label", Color("#0a0f07b4"))
	t.set_constant("outline_size", "Label", 3)
	# The same palette serves the game's rooted overlays and native dialogs.
	var surface := flat_style(Color("#141e16"), Color("#43543c"), 1, 5, 4)
	var selected := flat_style(Color("#35482b"), ACCENT, 1, 4, 4)
	var field := flat_style(Color("#1c291c"), BTN_BORDER, 1, 4, 5)
	for type in ["TabBar", "TabContainer"]:
		t.set_stylebox("tab_selected", type, selected)
		t.set_stylebox("tab_unselected", type, surface)
		t.set_stylebox("tab_hovered", type, flat_style(BTN_BG_HOVER, BTN_BORDER_HOVER, 1, 4, 4))
		t.set_stylebox("tab_disabled", type, surface)
		t.set_color("font_selected_color", type, INK)
		t.set_color("font_unselected_color", type, MUTED)
		t.set_color("font_disabled_color", type, Color("#77806d"))
		t.set_font_size("font_size", type, 15)
	t.set_stylebox("panel", "TabContainer", surface)
	t.set_stylebox("panel", "ItemList", surface)
	t.set_stylebox("selected", "ItemList", selected)
	t.set_stylebox("selected_focus", "ItemList", selected)
	t.set_color("font_color", "ItemList", INK)
	t.set_color("font_selected_color", "ItemList", INK)
	t.set_constant("v_separation", "ItemList", 5)
	t.set_stylebox("panel", "PopupMenu", surface)
	t.set_stylebox("hover", "PopupMenu", selected)
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_color("font_disabled_color", "PopupMenu", Color("#89917c"))
	t.set_constant("v_separation", "PopupMenu", 7)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", selected)
	t.set_stylebox("read_only", "LineEdit", surface)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_stylebox("panel", "AcceptDialog", flat_style(Color("#151d15"), BTN_BORDER, 1, 5, 12))
	t.set_stylebox("panel", "TooltipPanel", flat_style(Color("#152218"), BTN_BORDER_HOVER, 1, 5, 8))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 14)
	return t

static func dialog_bounds(window: Window, preferred: Vector2i) -> Vector2i:
	var visible_size := Vector2i(window.get_tree().root.get_visible_rect().size)
	return preferred.min((visible_size - Vector2i(40, 40)).max(Vector2i.ONE))

static func item_tooltip(tooltip_text_value: String, viewport_width: float) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", flat_style(Color("#152218"), BTN_BORDER_HOVER, 1, 5, 8))
	var copy := Label.new()
	copy.text = tooltip_text_value
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.custom_minimum_size.x = minf(350.0, maxf(180.0, viewport_width - 70.0))
	copy.add_theme_font_size_override("font_size", 14)
	copy.add_theme_color_override("font_color", INK)
	box.add_child(copy)
	return box

# Use the same bounded, wrapping inventory tooltip for skill and upgrade text.
class WrappedTooltipButton extends Button:
	func _make_custom_tooltip(tooltip_text_value: String) -> Control:
		return load("res://root_ui.gd").item_tooltip(tooltip_text_value,get_viewport_rect().size.x)

class WrappedTooltipLabel extends Label:
	func _make_custom_tooltip(tooltip_text_value: String) -> Control:
		return load("res://root_ui.gd").item_tooltip(tooltip_text_value,get_viewport_rect().size.x)

static func style_title(l: Label, color: Color = Color("#ece0ad")) -> void:
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("#1c2a12c8"))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_shadow_color", Color("#c9b26a40"))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 10)
static var frame_texture: Texture2D
static var compact_texture: Texture2D
var party_panel=preload("res://party_hud.gd").new()
var floor_track=preload("res://expedition_track.gd").new()
var boss_panel=preload("res://boss_health_hud.gd").new()
var state := {}
var skill_hover: Array[Control]=[]
var core_icon: Texture2D
var core_icon_path: String=""
var health_orb := Orb.new()
var health_pool := ColorRect.new()
var pool_vitals := Label.new()
var pool_capacity := Label.new()
var pool_material := ShaderMaterial.new()
var chart_expanded := false
var frame_style: StyleBoxTexture
var slot_style: StyleBoxTexture

static func root_style(compact: bool = false) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	if frame_texture == null:
		var image := FRAME.get_image()
		image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		frame_texture = ImageTexture.create_from_image(image)
	if compact and compact_texture == null:
		var image := FRAME.get_image()
		image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		compact_texture = ImageTexture.create_from_image(image)
	style.texture = compact_texture if compact else frame_texture
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 12.0 if compact else 24.0)
		style.set_content_margin(side, 18.0)
	return style

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# A scene can be discarded before _ready parents its prepared HUD nodes.
		for prepared in [party_panel, floor_track, boss_panel, health_pool, pool_vitals, pool_capacity]:
			if is_instance_valid(prepared) and prepared.get_parent() == null:
				prepared.free()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(party_panel)
	add_child(floor_track)
	add_child(boss_panel)
	for slot_index in 3:
		var hover:=Control.new()
		hover.name="SkillTooltip%d"%slot_index
		hover.mouse_filter=Control.MOUSE_FILTER_PASS
		hover.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		hover.offset_left=192.0+100.0*slot_index
		hover.offset_right=hover.offset_left+98
		hover.offset_top=-101
		hover.offset_bottom=-24
		hover.hide()
		add_child(hover)
		skill_hover.append(hover)
	frame_style = root_style()
	slot_style = root_style(true)
	setup_health_pool()
	resized.connect(layout_health_pool)

func update_state(new_state: Dictionary) -> void:
	state = new_state
	health_orb.update(state,Time.get_ticks_msec())
	update_health_pool()
	floor_track.update_track(int(state.get("floor",1)),bool(state.get("wild",false)))
	boss_panel.update_view(state.get("boss",{}))
	party_panel.update_party(state.get("party",[]),bool(state.get("wild",false)))
	var active: bool=state.get("wild",false) and not state.get("fallen",false)
	var core: Dictionary=state.get("core",{})
	var tips: Array=state.get("skill_tooltips",["",""]).duplicate()
	tips.append(core.get("tooltip",""))
	for index in skill_hover.size():
		var target:=skill_hover[index]
		var tip := str(tips[index])
		target.visible=active and not tip.is_empty()
		if target.visible:
			tip+="\nHold to aim. Release to cast."
		if target.tooltip_text!=tip: target.tooltip_text=tip
	var path: String=core.get("icon","")
	if path!=core_icon_path:
		core_icon_path=path
		core_icon=load(path) if not path.is_empty() else null
	queue_redraw()

func setup_health_pool() -> void:
	health_pool.name = "HealthPool"
	health_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_pool.hide()
	pool_material.shader = POOL_SHADER
	pool_material.set_shader_parameter("bark", FRAME)
	health_pool.material = pool_material
	add_child(health_pool)
	for caption in [pool_vitals, pool_capacity]:
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_outline_color", Color("#140a08"))
		caption.add_theme_constant_override("outline_size", 5)
		health_pool.add_child(caption)
	pool_vitals.add_theme_color_override("font_color", Color("#f4e5c8"))
	pool_vitals.add_theme_font_size_override("font_size", 17)
	pool_capacity.add_theme_color_override("font_color", Orb.CAP)
	pool_capacity.add_theme_font_size_override("font_size", 12)

func set_chart_expanded(expanded: bool) -> void:
	if chart_expanded != expanded:
		chart_expanded = expanded
		layout_health_pool()

func update_health_pool() -> void:
	var fill := Orb.fractions(health_orb.hp, health_orb.maximum, health_orb.lost)
	var previous := Orb.fractions(health_orb.from_hp, health_orb.maximum, health_orb.lost)
	var flash := 1.0 - clampf(float(Time.get_ticks_msec() - health_orb.changed_at) / Orb.CHANGE_MS, 0.0, 1.0)
	pool_material.set_shader_parameter("health", fill.x)
	pool_material.set_shader_parameter("capacity", fill.y)
	pool_material.set_shader_parameter("previous", previous.x)
	pool_material.set_shader_parameter("flash", flash)
	var vitals := "%d / %d HP" % [int(health_orb.hp), health_orb.maximum]
	if pool_vitals.text != vitals:
		pool_vitals.text = vitals
	var sealed := "−%d max HP" % health_orb.lost if health_orb.lost > 0 else ""
	if pool_capacity.text != sealed:
		pool_capacity.text = sealed
	if not health_pool.visible:
		health_pool.show()
	layout_health_pool()

func layout_health_pool() -> void:
	var active := bool(state.get("wild", false))
	var chart := Exploration.chart_bounds(size, chart_expanded)
	var diameter := minf(166.0, size.x * 0.16)
	var right := chart.position.x - 8.0 if active else size.x - 16.0
	var bottom := size.y - 12.0
	var action_end := 672.0 if not state.get("core", {}).is_empty() else 572.0
	if active and (chart_expanded or right - diameter < action_end + 8.0):
		# Move above the map when the horizontal gap is too narrow.
		right = Exploration.chart_bounds(size, false).position.x - 8.0
		bottom = chart.position.y - 8.0
	health_pool.position = Vector2(right - diameter, bottom - diameter)
	health_pool.size = Vector2.ONE * diameter
	pool_vitals.position = Vector2(0, diameter * 0.55)
	pool_vitals.size.x = diameter
	pool_capacity.position = Vector2(0, diameter * 0.69)
	pool_capacity.size.x = diameter

func text(canvas: Control, at: Vector2, value: String, font_size: int = 14, color: Color = INK) -> void:
	var font := ThemeDB.fallback_font
	canvas.draw_string(font, at + Vector2(1, 2), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.45))
	canvas.draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0.03, 0.05, 0.03, 0.9))
	canvas.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func slot(canvas: Control, rect: Rect2, key: String, name_text: String, is_ready: bool, glyph: String) -> void:
	canvas.draw_style_box(slot_style, rect)
	var center := rect.get_center()
	canvas.draw_circle(center - Vector2(0, 8), 15, Color("#34492b") if is_ready else Color("#292821"))
	text(canvas, center + Vector2(-7, -2), glyph, 21, Color("#c6d5a3") if is_ready else MUTED)
	text(canvas, rect.position + Vector2(11, 26), key, 11, MUTED)
	text(canvas, rect.position + Vector2(11, rect.size.y - 19), name_text, 12, INK if is_ready else MUTED)
	if not is_ready:
		canvas.draw_rect(Rect2(rect.position + Vector2(9, rect.size.y - 7), Vector2(rect.size.x - 18, 2)), Color("#6c5d3d"))

func _draw() -> void:
	if state.is_empty():
		return
	var damage_flash=clampf(float(state.get("damage_flash",0)),0,1)
	if damage_flash>0:
		for border in [Rect2(0,0,size.x,10),Rect2(0,size.y-10,size.x,10),Rect2(0,0,10,size.y),Rect2(size.x-10,0,10,size.y)]:
			draw_rect(border,Color(.7,.12,.08,damage_flash*.5))
	text(self, Vector2(24, 30), str(state.location), 15)
	text(self, Vector2(24, 49), str(state.encounter), 12, MUTED)
	var active := bool(state.wild)
	if active:
		var summary_key := preload("res://app_settings.gd").hint("run_summary")
		if summary_key != "Unbound":
			text(self, Vector2(24, 67), summary_key + " · Expedition", 12, MUTED)
		var affinity_feed: String = state.get("affinity_feedback", "")
		if not affinity_feed.is_empty() and not state.get("fallen",false):
			text(self, Vector2(24, 86), affinity_feed, 13, Color("#ded0f4"))
	var bottom := size.y - (150 if active else 100)
	var core: Dictionary=state.get("core",{})
	var has_core: bool=active and not state.get("fallen",false) and not core.is_empty()
	draw_style_box(frame_style, Rect2(12, bottom, (660 if has_core else 560) if active else 360, 138 if active else 88))
	if not active:
		var storage_hint := preload("res://app_settings.gd").hint("pack_menu")
		var garden_line := "Seeds %d · Knowledge %d available" % [int(state.carried), int(state.get("insight", 0))]
		if storage_hint != "Unbound": garden_line += " · %s Storage" % storage_hint
		text(self, Vector2(30, bottom + 50), garden_line, 12, GREEN)
		return
	if state.get("fallen",false):
		text(self,Vector2(30,bottom+75),"FALLEN · awaiting a teammate",15,MUTED)
		return
	slot(self, Rect2(24, bottom + 49, 82, 77), preload("res://app_settings.gd").hint("attack").to_upper(), "Strike", active, "✦")
	slot(self, Rect2(108, bottom + 49, 82, 77), preload("res://app_settings.gd").hint("dodge").to_upper(), ("Dodge %d/%d" % [state.dodge_state.available,state.dodge_state.capacity] if not state.get("dodge_state",{}).is_empty() and int(state.dodge_state.capacity)>1 else "Dodge"), active and bool(state.dodge_ready), "»")
	var names: Array=state.get("skill_names",[Frames.DEFINITIONS[int(state.frame)].skill,"Skill II"])
	var cooldowns: Array=state.get("skill_cooldowns",[0.0,0.0])
	skill_slot(self,Rect2(192,bottom+49,98,77),preload("res://app_settings.gd").hint("class_skill"),str(names[0]),float(cooldowns[0]),bool(state.skill_ready))
	skill_slot(self,Rect2(292,bottom+49,98,77),preload("res://app_settings.gd").hint("class_skill_two"),str(names[1]),float(cooldowns[1]),bool(state.get("skill_two_ready",true)))
	if has_core:
		draw_core_slot(Rect2(392,bottom+49,98,77),core)
	var prepared: Dictionary=state.get("spirit_prepared",{})
	var card_actions: Array=state.get("card_actions",[])
	for index in card_actions.size():
		var card: Dictionary=card_actions[index]
		var action: String=preload("res://card_active_actions.gd").INPUTS[index] if index<preload("res://card_active_actions.gd").INPUTS.size() else ""
		skill_slot(self,Rect2(24+index*102,bottom-34,98,77),preload("res://app_settings.gd").hint(action),card.name,float(card.remaining),float(card.remaining)<=0.0)
	if int(prepared.get("echoes",0))+int(prepared.get("shadows",0))>0:text(self,Vector2(24,bottom-45) if not card_actions.is_empty() else Vector2(204,bottom+33),"Echoes %d · Shadows %d" % [prepared.get("echoes",0),prepared.get("shadows",0)],11,GREEN)
	var satchel_x:=504 if has_core else 404
	text(self, Vector2(satchel_x, bottom + 33), "SATCHEL" if active else "GARDEN", 12, MUTED)
	text(self, Vector2(satchel_x, bottom + 56), "Seeds   %d" % int(state.carried), 14)
	text(self, Vector2(satchel_x, bottom + 77), "Pouch   %d / 1" % int(state.pouch) if active else "Stored materials · I", 12, GREEN)
	text(self, Vector2(satchel_x, bottom + 98), "Essence   %d" % int(state.wallet) if active else "Knowledge   %d" % int(state.knowledge), 12, Color("#d2bd77"))

func draw_core_slot(rect: Rect2,core: Dictionary) -> void:
	draw_style_box(slot_style,rect)
	var remaining: float=core.remaining
	var is_ready:=remaining<=0.0
	var tint:=Color.WHITE if is_ready else Color(.78,.78,.69,.72)
	var center:=rect.get_center()
	if core_icon!=null:
		draw_texture_rect(core_icon,Rect2(center-Vector2(17,25),Vector2(34,34)),false,tint)
	else:
		text(self,center-Vector2(6,2),"❧",16,GREEN)
	var key:=preload("res://app_settings.gd").hint("core_skill")
	text(self,rect.position+Vector2(9,17),key,11,INK)
	if remaining>0.0:
		text(self,rect.position+Vector2(62,17),"%.1f"%remaining,11,MUTED)
	var caption: String=core.name
	var font:=ThemeDB.fallback_font
	var width:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	text(self,Vector2(center.x-width*.5,rect.end.y-15),caption,11,INK if is_ready else MUTED)


func skill_slot(canvas: Control,rect: Rect2,key: String,caption: String,remaining: float,is_ready: bool) -> void:
	canvas.draw_style_box(slot_style,rect)
	var center:=rect.get_center()
	var icon := ClassIcons.icon(caption.trim_suffix(" •"))
	if icon != null:
		var tint := Color.WHITE if is_ready else Color(.63,.65,.61,.78)
		canvas.draw_texture_rect(icon,Rect2(center-Vector2(18,27),Vector2(36,36)),false,tint)
	text(canvas,rect.position+Vector2(10,18),key,11,MUTED)
	if not is_ready:
		var value := "%.1f" % remaining
		var width := ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		text(canvas,rect.position+Vector2(rect.size.x-width-8,18),value,11,MUTED)
	var words:=caption.split(" ")
	if words.size()>1:
		var first: String=words[0]
		var rest: String=" ".join(words.slice(1))
		text(canvas,rect.position+Vector2(10,rect.size.y-23),first,11,INK if is_ready else MUTED)
		text(canvas,rect.position+Vector2(10,rect.size.y-10),rest,11,INK if is_ready else MUTED)
	else:
		text(canvas,rect.position+Vector2(10,rect.size.y-15),caption,11,INK if is_ready else MUTED)
	if not is_ready:
		canvas.draw_rect(Rect2(rect.position+Vector2(9,rect.size.y-6),Vector2(rect.size.x-18,2)),Color("#6c5d3d"))

static func panel(parent: Node, _color: Color, margin: Vector2) -> PanelContainer:
	var frame_panel := PanelContainer.new()
	parent.add_child(frame_panel)
	frame_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := root_style()
	style.content_margin_left = maxf(18.0, margin.x)
	style.content_margin_right = maxf(18.0, margin.x)
	style.content_margin_top = maxf(16.0, margin.y)
	style.content_margin_bottom = maxf(16.0, margin.y)
	frame_panel.add_theme_stylebox_override("panel", style)
	return frame_panel

static func label(parent: Control, font_size: int, color: Color) -> Label:
	var caption := Label.new()
	caption.add_theme_font_size_override("font_size", font_size)
	caption.add_theme_color_override("font_color", color)
	parent.add_child(caption)
	return caption

static func button(parent: Control, caption: String, action: Callable, focus: int = Control.FOCUS_ALL) -> Button:
	var action_button := Button.new()
	action_button.text = caption
	action_button.focus_mode = focus as Control.FocusMode
	action_button.pressed.connect(action)
	parent.add_child(action_button)
	return action_button
