extends Control

const Frames = preload("res://weapon_frames.gd")
const WildsSkills = preload("res://ui/gameplay/wilds_hud_skills.gd")
const Orb = preload("res://health_orb.gd")
const Settings = preload("res://app_settings.gd")
const GardenHud = preload("res://ui/gameplay/garden_hud.gd")
const FRAME = preload("res://assets/ui/root_frame.png")
const POOL_SHADER = preload("res://health_pool.gdshader")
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
var wilds_skills := WildsSkills.new()
var garden_hud := GardenHud.new()
var health_orb := Orb.new()
var health_pool := ColorRect.new()
var pool_vitals := Label.new()
var pool_material := ShaderMaterial.new()
var frame_style: StyleBoxTexture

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
		for prepared in [party_panel, floor_track, boss_panel, health_pool, pool_vitals, wilds_skills, garden_hud]:
			if is_instance_valid(prepared) and prepared.get_parent() == null:
				prepared.free()

static func configure_garden_hud(hud: GardenHud) -> void:
	var ledger_frame := root_style(true)
	ledger_frame.content_margin_left = 12
	ledger_frame.content_margin_right = 12
	ledger_frame.content_margin_top = 9
	ledger_frame.content_margin_bottom = 7
	var shortcut_frame := flat_style(Color("#1b120e"), Color("#76513b"), 1, 5, 4)
	var storage_hover := flat_style(Color("#39251a"), Color("#9d7050"), 1, 4, 2)
	hud.configure(ledger_frame, shortcut_frame, storage_hover)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(party_panel)
	add_child(floor_track)
	add_child(boss_panel)
	add_child(wilds_skills)
	wilds_skills.hide()
	configure_garden_hud(garden_hud)
	add_child(garden_hud)
	frame_style = root_style()
	setup_health_pool()
	resized.connect(layout_hud)

func update_state(new_state: Dictionary) -> void:
	state = new_state
	health_orb.update(state,Time.get_ticks_msec())
	if state.get("wild",false):
		garden_hud.hide()
		update_health_pool()
	else:
		health_pool.hide()
		garden_hud.present(state.get("garden_hud", Settings.DEFAULT_GARDEN_HUD), int(state.get("carried", 0)),
			int(state.get("insight", 0)), "", bool(state.get("water_carried", false)), bool(state.get("reduced_motion", false)))
	floor_track.update_track(int(state.get("floor",1)),bool(state.get("wild",false)))
	boss_panel.update_view(state.get("boss",{}))
	party_panel.update_party(state.get("party",[]),bool(state.get("wild",false)))
	layout_hud()
	wilds_skills.present(state)
	queue_redraw()

func setup_health_pool() -> void:
	health_pool.name = "HealthPool"
	health_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_pool.hide()
	pool_material.shader = POOL_SHADER
	pool_material.set_shader_parameter("bark", FRAME)
	health_pool.material = pool_material
	add_child(health_pool)
	pool_vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pool_vitals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pool_vitals.add_theme_color_override("font_outline_color", Color("#140a08"))
	pool_vitals.add_theme_constant_override("outline_size", 5)
	health_pool.add_child(pool_vitals)
	pool_vitals.add_theme_color_override("font_color", Color("#f4e5c8"))
	pool_vitals.add_theme_font_size_override("font_size", 17)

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
	if not health_pool.visible:
		health_pool.show()

func layout_hud() -> void:
	var active := bool(state.get("wild",false))
	var diameter := minf(148.0,size.x*.15)
	var left := 15.0 if active else size.x-diameter-16.0
	health_pool.position = Vector2(left,size.y-diameter-13)
	health_pool.size = Vector2.ONE*diameter
	pool_vitals.position = Vector2(0,diameter*.60)
	pool_vitals.size.x = diameter
	var span := minf(425,maxf(285,size.x-diameter-212))
	var bar_left := clampf((size.x-span)*.5,diameter+34,maxf(diameter+34,size.x-span-161))
	wilds_skills.position = Vector2(bar_left,size.y-137)
	wilds_skills.size = Vector2(span,122)

func text(canvas: Control, at: Vector2, value: String, font_size: int = 14, color: Color = INK) -> void:
	var font := ThemeDB.fallback_font
	canvas.draw_string(font, at + Vector2(1, 2), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.45))
	canvas.draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0.03, 0.05, 0.03, 0.9))
	canvas.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw() -> void:
	if state.is_empty() or not state.get("wild",false):
		return
	var damage_flash=clampf(float(state.get("damage_flash",0)),0,1)
	if damage_flash>0:
		for border in [Rect2(0,0,size.x,10),Rect2(0,size.y-10,size.x,10),Rect2(0,0,10,size.y),Rect2(size.x-10,0,10,size.y)]:
			draw_rect(border,Color(.7,.12,.08,damage_flash*.5))
	text(self, Vector2(24, 30), str(state.location), 15)
	text(self, Vector2(24, 49), str(state.encounter), 12, MUTED)
	var summary_key := Settings.hint("run_summary")
	if summary_key != "Unbound":
		text(self, Vector2(24, 67), summary_key + " · Expedition", 12, MUTED)
	var affinity_feed: String = state.get("affinity_feedback", "")
	if not affinity_feed.is_empty() and not state.get("fallen",false):
		var feed_y: float = 86.0 + (party_panel.size.y + 9.0 if party_panel.visible else 0.0)
		text(self, Vector2(24, feed_y), affinity_feed, 13, Color("#ded0f4"))
	if state.get("fallen",false):
		return
	var pack := _satchel_rect()
	draw_style_box(frame_style,pack)
	text(self,pack.position+Vector2(14,24),"Seeds   %d" % int(state.carried),13)
	text(self,pack.position+Vector2(14,45),"Safe pouch   %d / 1" % int(state.pouch),12,GREEN)
	text(self,pack.position+Vector2(14,65),"Essence   %d" % int(state.wallet),12,Color("#d2bd77"))
	var prepared: Dictionary = state.get("spirit_prepared",{})
	if int(prepared.get("echoes",0))+int(prepared.get("shadows",0))>0:
		text(self,wilds_skills.position+Vector2(73,-5),"Echoes %d · Shadows %d" % [prepared.get("echoes",0),prepared.get("shadows",0)],11,GREEN)

func _satchel_rect() -> Rect2:
	return Rect2(size.x-152,size.y-103,138,90)

func collection_anchor() -> Vector2:
	if state.get("wild",false):
		var satchel := _satchel_rect()
		return Vector2(satchel.end.x,satchel.position.y-6)
	return Vector2(garden_hud.position.x+garden_hud.size.x,garden_hud.position.y-6)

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
