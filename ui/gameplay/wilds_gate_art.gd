extends Control
## Class colors, weapon silhouettes, and the presentation-only loadout diagram.

const Root = preload("res://root_ui.gd")
const ATLAS = preload("res://assets/ui/wilds_gate_silhouettes.png")
const TILE := Vector2(256, 224)
const PALETTES := {
	"warden": {"name": "Bark & brass", "ground": Color("#201713"), "surface": Color("#302219"), "selected": Color("#443023"), "line": Color("#795d43"), "accent": Color("#eac781"), "ink": Color("#f6ebd6"), "muted": Color("#d0ba9f"), "action_ink": Color("#271a12"), "plant": Color("#91a97b"), "metal": Color("#d5b878")},
	"ranger": {"name": "Fern green", "ground": Color("#102618"), "surface": Color("#1e3929"), "selected": Color("#32533c"), "line": Color("#658759"), "accent": Color("#c6e88d"), "ink": Color("#edf6e2"), "muted": Color("#c2d6af"), "action_ink": Color("#152617"), "plant": Color("#96b966"), "metal": Color("#b3d47f")},
	"weaver": {"name": "Moonlit stone", "ground": Color("#1c2435"), "surface": Color("#26324b"), "selected": Color("#344463"), "line": Color("#647795"), "accent": Color("#c9e1ef"), "ink": Color("#edf0f7"), "muted": Color("#bdc8df"), "action_ink": Color("#192032"), "plant": Color("#a2cbd2"), "metal": Color("#b3c4da")},
	"reaper": {"name": "Bramble dusk", "ground": Color("#2a1927"), "surface": Color("#3f2638"), "selected": Color("#533147"), "line": Color("#8b586f"), "accent": Color("#f1a997"), "ink": Color("#f8e7e4"), "muted": Color("#d9b8c5"), "action_ink": Color("#321923"), "plant": Color("#bf9d84"), "metal": Color("#da9f8b")},
	"oracle": {"name": "Sunlit ivory", "ground": Color("#f5ead3"), "surface": Color("#fff6e2"), "selected": Color("#e9d4ac"), "line": Color("#ab8b63"), "accent": Color("#73502b"), "ink": Color("#352b27"), "muted": Color("#674b3b"), "action_ink": Color("#fff5e2"), "plant": Color("#776238"), "metal": Color("#8d5e29")},
}
const FRAMES := {
	"bulwark": Vector2(0, 0), "spear": Vector2(1, 0), "hammer": Vector2(2, 0),
	"staff": Vector2(0, 1), "threadbloom": Vector2(1, 1), "orb": Vector2(2, 1),
	"bow": Vector2(0, 2), "crossbow": Vector2(1, 2), "ring": Vector2(2, 2),
	"knives": Vector2(0, 3), "scythe": Vector2(1, 3), "whip": Vector2(2, 3),
	"bell": Vector2(0, 4), "censer": Vector2(1, 4), "fan": Vector2(2, 4),
}

var palette: Dictionary = PALETTES.warden
var weapon: TextureRect
var plant_buttons: Array[Button]

static func weapon_texture(form: String) -> AtlasTexture:
	if not FRAMES.has(form): return null
	return _texture(Rect2(FRAMES[form] * TILE, TILE))

static func glyph(slot: int) -> AtlasTexture:
	return _texture(Rect2(Vector2(slot * 64, TILE.y * 5), Vector2(64, 64)))

static func swatch(colors: Dictionary) -> ImageTexture:
	var image := Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var distance := Vector2(x - 6.5, y - 6.5).length()
			if distance > 6.7: continue
			image.set_pixel(x, y, colors.line if distance > 5.5 else colors.surface if x + y < 13 else colors.metal)
	return ImageTexture.create_from_image(image)

static func _texture(region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ATLAS
	texture.region = region
	texture.filter_clip = true
	return texture

static func panel_style(colors: Dictionary) -> StyleBoxFlat:
	var panel := _flat(colors.ground, colors.line, 1, 14, 15)
	panel.set_content_margin(SIDE_LEFT, 22)
	panel.set_content_margin(SIDE_RIGHT, 22)
	return panel

static func make_theme(colors: Dictionary) -> Theme:
	var theme := Root.make_theme()
	var ink: Color = colors.ink
	var muted: Color = colors.muted
	var accent: Color = colors.accent
	var focus := _flat(Color.TRANSPARENT, accent, 2, 5, 0)
	focus.draw_center = false
	for type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, _flat(colors.surface, colors.line))
		theme.set_stylebox("hover", type, _flat(colors.selected, colors.line))
		theme.set_stylebox("pressed", type, _flat(colors.selected, accent))
		theme.set_stylebox("hover_pressed", type, _flat(colors.selected, accent))
		theme.set_stylebox("focus", type, focus)
		theme.set_stylebox("disabled", type, _flat(colors.ground, colors.line))
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			theme.set_color(state, type, ink)
		theme.set_color("font_disabled_color", type, muted.lerp(colors.ground, .22))
		theme.set_font_size("font_size", type, 15)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		theme.set_stylebox(state, "PrimaryButton", _flat(accent if state == "normal" else accent.lerp(muted, .16), accent))
	var primary_focus := focus.duplicate() as StyleBoxFlat
	primary_focus.set_expand_margin_all(3)
	theme.set_stylebox("focus", "PrimaryButton", primary_focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "PrimaryButton", colors.action_ink)
	theme.set_color("font_color", "Label", ink)
	theme.set_color("default_color", "RichTextLabel", ink)
	theme.set_color("font_color", "PopupMenu", ink)
	theme.set_color("font_hover_color", "PopupMenu", ink)
	theme.set_stylebox("panel", "PopupMenu", _flat(colors.surface, colors.line))
	theme.set_stylebox("hover", "PopupMenu", _flat(colors.selected, accent))
	theme.set_constant("outline_size", "Label", 0)
	theme.set_type_variation("GateMuted", "Label")
	theme.set_color("font_color", "GateMuted", muted)
	for type in ["TabBar", "TabContainer"]:
		theme.set_stylebox("tab_selected", type, _flat(colors.selected, accent))
		theme.set_stylebox("tab_hovered", type, _flat(colors.selected, colors.line))
		theme.set_stylebox("tab_unselected", type, _flat(colors.ground, colors.line))
		theme.set_color("font_selected_color", type, ink)
		theme.set_color("font_unselected_color", type, muted)
	var tabs := StyleBoxEmpty.new()
	tabs.set_content_margin(SIDE_TOP, 7)
	theme.set_stylebox("panel", "TabContainer", tabs)
	return theme

static func _flat(fill: Color, border: Color, weight := 1, radius := 5, padding := 7) -> StyleBoxFlat:
	var style := Root.flat_style(fill, border, weight, radius, padding)
	style.shadow_size = 0
	return style

func bind(preview: TextureRect, slots: Array[Button]) -> void:
	weapon = preview
	plant_buttons = slots
	for item: Control in [weapon, plant_buttons[0], plant_buttons[1], plant_buttons[2]]:
		item.item_rect_changed.connect(queue_redraw)
	resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(weapon): return
	var inverse := get_global_transform().affine_inverse()
	var center := inverse * (weapon.get_global_transform() * (weapon.size * .5))
	var radius := minf(size.x * .20, size.y * .44)
	var line: Color = palette.line
	draw_arc(center, radius, 0.0, TAU, 80, Color(line, .64), 1.0, true)
	draw_arc(center, radius * .84, 0.0, TAU, 80, Color(line, .40), 1.0, true)
	for slot in plant_buttons.size():
		var card := plant_buttons[slot]
		var from_right := slot == 2
		var edge := Vector2(0.0 if from_right else card.size.x, card.size.y * .5)
		var start := inverse * (card.get_global_transform() * edge)
		var vertical := clampf((start.y - center.y) * .63, -radius * .74, radius * .74)
		var x := sqrt(maxf(0.0, radius * radius - vertical * vertical)) * (1.0 if from_right else -1.0)
		var finish := center + Vector2(x, vertical)
		var distance := finish.x - start.x
		if (distance > 0.0) == from_right: continue
		var branch := Curve2D.new()
		branch.add_point(start, Vector2.ZERO, Vector2(distance * .55, 0))
		branch.add_point(finish, Vector2(-distance * .38, 0), Vector2.ZERO)
		draw_polyline(branch.tessellate(4), Color(line, .86), 1.0, true)
