extends ConfirmationDialog

const RootUI = preload("res://root_ui.gd")
const INK := Color("#f4e6cc")
const MUTED := Color("#d8bea0")

var _scroll: ScrollContainer
var _body: VBoxContainer
var _heading: Label
var _source_label: Label
var _source: Label
var _destination_label: Label
var _destination: Label
var _effect: Label


func _ready() -> void:
	name = "OlderSaveReview"
	borderless = true
	transient = true
	exclusive = true
	dialog_hide_on_ok = false
	cancel_button_text = "Cancel"
	theme = RootUI.make_theme()
	theme.set_stylebox("panel", "AcceptDialog", RootUI.flat_style(Color("#30241b"), Color("#a17a52"), 1, 8, 12))
	get_label().hide()

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)

	_heading = _label(_body, "OlderSaveHeading", 25, INK)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	_heading.add_theme_font_override("font", serif)

	var source_row := _row()
	_source_label = _label(source_row, "OlderSaveSourceLabel", 14, MUTED)
	_source = _label(source_row, "OlderSaveSource", 15, INK)
	_format_row(_source_label, _source)
	_body.add_child(HSeparator.new())
	var destination_row := _row()
	_destination_label = _label(destination_row, "OlderSaveDestinationLabel", 14, MUTED)
	_destination = _label(destination_row, "OlderSaveDestination", 15, INK)
	_format_row(_destination_label, _destination)
	_body.add_child(HSeparator.new())
	_effect = _label(_body, "OlderSaveEffect", 15, MUTED)

	var cancel := get_cancel_button()
	var confirm := get_ok_button()
	var footer := confirm.get_parent() as HBoxContainer
	footer.alignment = BoxContainer.ALIGNMENT_END
	for child in footer.get_children():
		if child != cancel and child != confirm:
			child.hide()
	footer.move_child(cancel, 0)
	footer.move_child(confirm, 1)
	footer.add_theme_constant_override("separation", 8)
	cancel.custom_minimum_size.y = 42
	confirm.custom_minimum_size.y = 42
	cancel.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#3b2c20"), Color("#876946"), 1, 5, 7))
	cancel.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#544032"), Color("#bf976c"), 1, 5, 7))
	confirm.add_theme_stylebox_override("normal", RootUI.flat_style(Color("#ddae79"), Color("#f0c392"), 1, 5, 7))
	confirm.add_theme_stylebox_override("hover", RootUI.flat_style(Color("#efc292"), Color("#f9d2a3"), 1, 5, 7))
	confirm.add_theme_stylebox_override("pressed", RootUI.flat_style(Color("#c99263"), Color("#e6b681"), 1, 5, 7))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		confirm.add_theme_color_override(state, Color("#25170e"))


func open_import() -> void:
	title = "Import older saves?"
	_source_label.text = "From"
	_source.text = "Older saves"
	_destination_label.text = "To"
	_destination.text = "Available Garden and traveler slots"
	_effect.text = "Import copies eligible Gardens and travelers. The original saves stay where they are."
	ok_button_text = "Import older saves"
	_open()


func open_assignment(garden: String, traveler: String, class_name_text: String) -> void:
	title = "Assign personal inventory?"
	_source_label.text = "Garden"
	_source.text = garden
	_destination_label.text = "Traveler"
	_destination.text = traveler if class_name_text.is_empty() else "%s · %s" % [traveler, class_name_text]
	_effect.text = "This permanently assigns the Garden’s unassigned personal inventory to %s. Shared resources stay in the Garden." % traveler
	ok_button_text = "Assign inventory"
	_open()


func _open() -> void:
	_heading.text = title
	popup_centered(RootUI.dialog_bounds(self, Vector2i(460, 312)))
	_scroll.scroll_vertical = 0
	get_cancel_button().grab_focus()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	return row


func _format_row(caption: Label, value: Label) -> void:
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _label(parent: Control, label_name: String, font_size: int, color: Color) -> Label:
	var label := RootUI.label(parent, font_size, color)
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("outline_size", 0)
	return label
