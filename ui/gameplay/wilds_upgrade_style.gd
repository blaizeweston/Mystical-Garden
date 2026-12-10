extends RefCounted

const Style = preload("res://root_ui.gd")
const PULSE_SHADER = preload("res://ui/gameplay/checkpoint_corruption.gdshader")
const FRAME_TINT := Color("#bca7c4")
const INK := Color("#eee3d8")
const MUTED := Color("#c2b5c5")
const ACCENT := Color("#cbb47f")
const REINFORCEMENT := Color("#c1caab")
const ADAPTATION := Color("#c6a8e2")
const PANEL := Color("#201826")
const CARD_ACTION := Color("#49394d")
const BORDER := Color("#59465c")
const INSET := Color("#15111b")
const CARD_TINTS := {
	"Common": Color("#d9d2b1"), "Uncommon": Color("#aaca90"),
	"Rare": Color("#95c3da"), "Epic": Color("#caaaec"),
	"Unique": Color("#e0abc5"), "Mythic": Color("#e6a2a6"),
}


static func panel(fill: Color, border := BORDER, padding := 9) -> StyleBoxFlat:
	var surface := Style.flat_style(fill,border,1,6,padding)
	surface.shadow_size = 0
	return surface


static func darken(frame: PanelContainer, fill := Color("#1b1422")) -> void:
	var background := ColorRect.new()
	background.color = fill
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(background)
	frame.move_child(background,0)


static func action(button: Button, primary := false, surface := PANEL) -> void:
	var foreground := Color("#211a20") if primary else INK
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		button.add_theme_color_override(state,foreground)
	button.add_theme_color_override("font_disabled_color",Color("#b5a6b5"))
	var base := ACCENT if primary else surface
	var edge := ACCENT if primary else BORDER
	button.add_theme_stylebox_override("normal",panel(base,edge,6))
	button.add_theme_stylebox_override("hover",panel(base.lightened(0.16),ACCENT,6))
	button.add_theme_stylebox_override("pressed",panel(base.darkened(0.12),ACCENT,6))
	button.add_theme_stylebox_override("hover_pressed",panel(base.lightened(0.08),ACCENT,6))
	button.add_theme_stylebox_override("disabled",panel(Color("#332735"),BORDER,6))


class Corruption extends Node2D:
	var _frame: Control
	var _border: StyleBoxTexture
	var _motion_enabled: Callable
	var _shader_material := ShaderMaterial.new()
	var _tween: Tween

	func _init(frame: Control, border: StyleBoxTexture, motion_enabled: Callable) -> void:
		_frame = frame
		_border = border
		_motion_enabled = motion_enabled
		_shader_material.shader = PULSE_SHADER
		material = _shader_material
		_frame.resized.connect(queue_redraw)
		visibility_changed.connect(_stop_hidden)

	func _draw() -> void:
		draw_style_box(_border,Rect2(Vector2.ZERO,_frame.size))

	func pulse() -> void:
		if not is_visible_in_tree() or (_motion_enabled.is_valid() and not _motion_enabled.call()): return
		if _tween != null: _tween.kill()
		_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_method(_set_phase,0.0,1.0,3.2)

	func _stop_hidden() -> void:
		if is_visible_in_tree() or _tween == null: return
		_tween.kill()
		_set_phase(0.0)

	func _set_phase(value: float) -> void:
		_shader_material.set_shader_parameter("phase",value)
