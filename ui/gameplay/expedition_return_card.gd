extends ConfirmationDialog
## A final review for the Return to Title action during an active expedition.
const Style = preload("res://root_ui.gd")
const INK := Color("#f3e1c9")

var _scroll: ScrollContainer
var _returning_root_note: Label


func _ready() -> void:
	title = "Return to title?"
	borderless = true
	transient = true
	exclusive = true
	ok_button_text = "Abandon & return to title"
	cancel_button_text = "Keep exploring"
	theme = Style.make_theme()
	theme.set_stylebox("panel", "AcceptDialog", Style.flat_style(Color("#30241e"), Color("#ad765d"), 1, 8, 12))
	get_label().hide()

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	_scroll.add_child(body)

	var heading := _label(body, title, 25, INK)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	heading.add_theme_font_override("font", serif)
	_label(body, "This abandons your current expedition.", 15, Color("#d9bd9e"))

	var losses := _row(body, "Forfeit", Color("#edb19a"))
	_label(losses, "This run’s cargo, including the safe pouch, earned Class XP, and monster familiarity.", 15, INK)
	body.add_child(HSeparator.new())
	var retained := _row(body, "Keep", Color("#e2c69f"))
	_label(retained, "Progress from earlier expeditions.", 15, INK)
	_returning_root_note = _label(retained, "Returning Root deliveries.", 15, INK)
	_returning_root_note.name = "ReturnCardRootNote"
	_returning_root_note.hide()

	var cancel := get_cancel_button()
	var confirm := get_ok_button()
	var footer := confirm.get_parent() as HBoxContainer
	footer.add_theme_constant_override("separation", 8)
	for child in footer.get_children():
		if child != cancel and child != confirm:
			child.hide()
	footer.move_child(cancel, 0)
	footer.move_child(confirm, 1)
	cancel.custom_minimum_size.y = 42
	confirm.custom_minimum_size.y = 42
	cancel.add_theme_stylebox_override("normal", Style.flat_style(Color("#493525"), Color("#927050"), 1, 5, 7))
	cancel.add_theme_stylebox_override("hover", Style.flat_style(Color("#614632"), Color("#c3a078"), 1, 5, 7))
	confirm.add_theme_stylebox_override("normal", Style.flat_style(Color("#824a3c"), Color("#ce886d"), 1, 5, 7))
	confirm.add_theme_stylebox_override("hover", Style.flat_style(Color("#a05b49"), Color("#efab8d"), 1, 5, 7))
	confirm.add_theme_stylebox_override("pressed", Style.flat_style(Color("#63382d"), Color("#ce886d"), 1, 5, 7))


func present_returning_root(unlocked: bool) -> void:
	_returning_root_note.visible = unlocked


func open() -> void:
	popup_centered(Style.dialog_bounds(self, Vector2i(480, 312)))
	_scroll.scroll_vertical = 0
	get_cancel_button().grab_focus()


func _row(body: VBoxContainer, caption: String, color: Color) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var label := _label(row, caption, 15, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = 56
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	return details


func _label(parent: Control, copy: String, font_size: int, color: Color) -> Label:
	var label := Style.label(parent, font_size, color)
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("outline_size", 0)
	return label
