extends RefCounted
## Controls shared by the Garden Vista title pages and their dialogs.

const Style = preload("res://root_ui.gd")
const BARK := Color("#292017")
const EDGE := Color("#795d43")
const BRASS := Color("#deba88")
const INK := Color("#f4e0c2")
const MUTED := Color("#c5ad93")
const DARK_INK := Color("#281b10")


static func make_theme() -> Theme:
	var theme := Style.make_theme()
	var normal := Style.flat_style(BARK, EDGE, 1, 5, 6)
	var hover := Style.flat_style(Color("#392a1c"), Color("#ae8557"), 1, 5, 6)
	var selected := Style.flat_style(Color("#493525"), BRASS, 1, 5, 6)
	var disabled := Style.flat_style(Color("#241d18"), Color("#514338"), 1, 5, 6)
	var focus := Style.flat_style(Color.TRANSPARENT, Color("#f6d496"), 2, 5, 0)
	focus.draw_center = false
	focus.shadow_size = 0

	for type in ["Button", "OptionButton"]:
		_button_faces(theme, type, normal, hover, selected)
		theme.set_stylebox("disabled", type, disabled)
		theme.set_stylebox("focus", type, focus)
	for type in ["Button", "OptionButton", "CheckBox"]:
		_button_text(theme, type, INK)
		theme.set_color("font_disabled_color", type, Color("#ab9986"))
	theme.set_stylebox("focus", "CheckBox", focus)
	theme.set_icon("unchecked", "CheckBox", preload("res://assets/ui/title_checkbox_empty.svg"))
	theme.set_color("checkbox_checked_color", "CheckBox", BRASS)
	theme.set_color("checkbox_unchecked_color", "CheckBox", MUTED)

	_button_faces(theme, "PrimaryButton", Style.flat_style(BRASS, Color("#f6d496"), 1, 5, 6),
			Style.flat_style(Color("#f0c99a"), Color("#ffe0b4"), 1, 5, 6),
			Style.flat_style(Color("#c99b68"), BRASS, 1, 5, 6))
	_button_text(theme, "PrimaryButton", DARK_INK)
	var primary_focus := focus.duplicate() as StyleBoxFlat
	primary_focus.set_expand_margin_all(2)
	theme.set_stylebox("focus", "PrimaryButton", primary_focus)

	theme.set_type_variation("DangerButton", "Button")
	_button_faces(theme, "DangerButton", Style.flat_style(Color("#38251d"), Color("#895544"), 1, 5, 6),
			Style.flat_style(Color("#4b3026"), Color("#c28570"), 1, 5, 6),
			Style.flat_style(Color("#573327"), Color("#df9c80"), 1, 5, 6))

	var panel := Style.flat_style(Color("#211a15"), EDGE, 1, 5, 5)
	theme.set_stylebox("panel", "PopupMenu", panel)
	theme.set_stylebox("hover", "PopupMenu", selected)
	theme.set_color("font_color", "PopupMenu", INK)
	theme.set_color("font_hover_color", "PopupMenu", Color("#fff0d9"))
	theme.set_color("font_disabled_color", "PopupMenu", MUTED)
	theme.set_stylebox("normal", "LineEdit", normal)
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_stylebox("read_only", "LineEdit", disabled)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("selection_color", "LineEdit", Color("#745238"))
	theme.set_color("caret_color", "LineEdit", BRASS)
	for arrow in ["up", "down"]:
		theme.set_color(arrow + "_icon_modulate", "SpinBox", INK)
		theme.set_color(arrow + "_hover_icon_modulate", "SpinBox", BRASS)
		theme.set_color(arrow + "_pressed_icon_modulate", "SpinBox", BRASS)
	for type in ["TabContainer", "TabBar"]:
		theme.set_stylebox("tab_selected", type, selected)
		theme.set_stylebox("tab_unselected", type, panel)
		theme.set_stylebox("tab_hovered", type, hover)
		theme.set_stylebox("tab_disabled", type, disabled)
		theme.set_stylebox("tab_focus", type, focus)
		theme.set_color("font_selected_color", type, INK)
		theme.set_color("font_unselected_color", type, MUTED)
	theme.set_stylebox("panel", "TabContainer", panel)
	theme.set_stylebox("panel", "AcceptDialog", Style.flat_style(Color("#241b14"), EDGE, 1, 7, 12))
	theme.set_stylebox("panel", "TooltipPanel", panel)
	theme.set_color("font_color", "TooltipLabel", INK)
	return theme


static func _button_faces(theme: Theme, type: StringName, normal: StyleBox, hover: StyleBox, pressed: StyleBox) -> void:
	theme.set_stylebox("normal", type, normal)
	theme.set_stylebox("hover", type, hover)
	theme.set_stylebox("pressed", type, pressed)
	theme.set_stylebox("hover_pressed", type, pressed)


static func _button_text(theme: Theme, type: StringName, ink: Color) -> void:
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, type, ink)
