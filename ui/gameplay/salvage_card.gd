extends ConfirmationDialog
## Shows the payment receipt for a specific structure selected in Garden Development.
const RootUI = preload("res://root_ui.gd")
const INK := Color("#f4e7cd")
const COPPER := Color("#ffc99d")

var _heading: Label
var _scroll: ScrollContainer
var _refund: VBoxContainer
var _amount: Label
var _effect: Label


func _ready() -> void:
	name = "SalvageCard"
	borderless = true
	transient = true
	exclusive = true
	ok_button_text = "Deconstruct"
	cancel_button_text = "Cancel"
	theme = RootUI.make_theme()
	theme.set_stylebox("panel", "AcceptDialog", RootUI.flat_style(Color("#30221c"), Color("#aa7455"), 1, 8, 12))
	get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_label().hide()

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	_scroll.add_child(body)

	_heading = _line(body, "SalvageHeading", 23, INK)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	_heading.add_theme_font_override("font", serif)

	_refund = VBoxContainer.new()
	body.add_child(_refund)
	_refund.add_child(HSeparator.new())
	var receipt := HBoxContainer.new()
	receipt.add_theme_constant_override("separation", 14)
	_refund.add_child(receipt)
	var refund_heading := _line(receipt, "Refund", 15, INK)
	refund_heading.text = "Refund"
	refund_heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	refund_heading.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_amount = _line(receipt, "SalvageRefund", 15, COPPER)
	_amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_refund.add_child(HSeparator.new())
	_effect = _line(body, "SalvageEffect", 14, INK)

	var cancel := get_cancel_button()
	var confirm := get_ok_button()
	var footer := confirm.get_parent() as HBoxContainer
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	for child in footer.get_children():
		if child != cancel and child != confirm:
			child.hide()
	footer.move_child(cancel, 0)
	footer.move_child(confirm, 1)
	footer.add_spacer(true)
	cancel.custom_minimum_size.y = 42
	confirm.custom_minimum_size.y = 42
	cancel.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#3c2d22"), Color("#806245"), 1, 5, 7))
	cancel.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#554030"), Color("#bc936c"), 1, 5, 7))
	confirm.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#df9b76"), Color("#edaf90"), 1, 5, 7))
	confirm.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#f0b492"), Color("#f7c6ac"), 1, 5, 7))
	confirm.add_theme_stylebox_override("pressed", RootUI.flat_style(Color("#bd7855"), Color("#ffc99d"), 1, 5, 7))
	confirm.add_theme_stylebox_override("disabled", RootUI.flat_style(Color("#352720"), Color("#645044"), 1, 5, 7))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		confirm.add_theme_color_override(state, Color("#25150d"))


func open(structure_name: String, exact_refund: String, has_crop: bool) -> void:
	title = "Deconstruct %s?" % structure_name
	_heading.text = title
	_amount.text = exact_refund
	_refund.visible = not has_crop
	_effect.text = "Harvest the crop before deconstructing this bed." if has_crop \
		else "This permanently removes the structure from the Garden."
	_effect.add_theme_color_override("font_color", COPPER if has_crop else INK)
	dialog_text = "%s\n%s\n%s" % [title, exact_refund if not has_crop else "", _effect.text]
	get_label().hide()
	get_ok_button().disabled = has_crop
	popup_centered(RootUI.dialog_bounds(self, Vector2i(430, 234)))
	_scroll.scroll_vertical = 0
	get_cancel_button().grab_focus()


func _line(parent: Control, label_name: String, font_size: int, ink: Color) -> Label:
	var label := RootUI.label(parent, font_size, ink)
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("outline_size", 0)
	return label
