extends PanelContainer
## Displays the local join attempt. Only the session owner advances its phase.
signal cancelled

const Style = preload("res://root_ui.gd")
const Palette = preload("res://ui/gameplay/wilds_gate_art.gd")
const PHASES := {
	"connect": "Connect to host",
	"compatibility": "Check game versions",
	"character": "Register your traveler",
	"garden": "Load the host’s Garden",
}
const COMPLETE := Color("#c3d4a8")
const CURRENT := Color("#f0cd93")
const PENDING := Color("#c7b69a")

var _identity: BoxContainer
var _traveler: Label
var _class: Label
var _endpoint: Label
var _message: Label
var _steps: VBoxContainer
var _cancel: Button
var _active_row: StyleBoxFlat
var _ordinary_row: StyleBoxFlat
var _last_phase := ""
var _last_context := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", Style.flat_style(Color("#211c15"), Color("#7c6242"), 1, 8, 8))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	add_child(content)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 7)
	scroll.add_child(body)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", Style.flat_style(Color("#2e3625"), Color("#676043"), 1, 5, 6))
	body.add_child(header)
	var header_content := VBoxContainer.new()
	header_content.add_theme_constant_override("separation", 5)
	header.add_child(header_content)
	var title := Style.label(header_content, 25, Style.INK)
	title.text = "Joining a Garden"
	Style.style_title(title)
	_identity = BoxContainer.new()
	_identity.hide()
	header_content.add_child(_identity)
	var traveler_row := HBoxContainer.new()
	traveler_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_identity.add_child(traveler_row)
	_traveler = Style.label(traveler_row, 16, Style.INK)
	_traveler.name = "CrossingTraveler"
	_traveler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_traveler.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_class = Style.label(traveler_row, 15, COMPLETE)
	_class.name = "CrossingClass"
	_endpoint = Style.label(_identity, 13, PENDING)
	_endpoint.name = "CrossingEndpoint"
	_endpoint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_endpoint.size_flags_stretch_ratio = 1.4
	_endpoint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_endpoint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_message = Style.label(body, 16, Style.INK)
	_message.name = "ConnectionLabel"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_steps = VBoxContainer.new()
	_steps.name = "ConnectionSteps"
	_steps.add_theme_constant_override("separation", 3)
	body.add_child(_steps)
	_active_row = Style.flat_style(Color("#352b1f"), Color("#806441"), 1, 4, 2)
	_ordinary_row = Style.flat_style(Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, 2)
	_ordinary_row.shadow_size = 0
	for caption: String in PHASES.values():
		var label := Style.label(_steps, 15, PENDING)
		label.text = caption
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_stylebox_override("normal", _ordinary_row)

	var separator := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color("#6d563b")
	separator.add_theme_stylebox_override("separator", line)
	content.add_child(separator)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(footer)
	_cancel = Style.button(footer, "Cancel join", func(): cancelled.emit())
	_cancel.name = "CancelConnection"
	_cancel.custom_minimum_size.y = 40
	_cancel.add_theme_stylebox_override("normal", Style.flat_style(Color("#33291e"), Color("#826749"), 1, 5, 5))
	_cancel.add_theme_stylebox_override("hover", Style.flat_style(Color("#473728"), Color("#d1ae79"), 1, 5, 5))

	var surface := get_parent() as Control
	surface.resized.connect(_fit_card)
	_fit_card()


func present(waiting: bool, message: String, phase: String, context: Dictionary) -> void:
	if not waiting:
		if visible: hide()
		return
	var opening := not visible
	_message.text = message
	var step := PHASES.keys().find(phase)
	_steps.visible = step >= 0
	# Structured attempts use the highlighted stage. Unstructured callers
	# retain their status message when there is no stage or endpoint to show.
	_message.visible = step < 0 or context.is_empty()
	if phase != _last_phase:
		_last_phase = phase
		_present_steps(step)
	if context != _last_context:
		_last_context = context.duplicate()
		_present_context(context)
	if opening:
		_fit_card()
		show()
		_cancel.grab_focus()


func _present_steps(step: int) -> void:
	for index in _steps.get_child_count():
		var label: Label = _steps.get_child(index)
		var marker := "✓" if index < step else "●" if index == step else "○"
		label.text = "%s   %s" % [marker, PHASES.values()[index]]
		label.add_theme_color_override("font_color", COMPLETE if index < step else CURRENT if index == step else PENDING)
		label.add_theme_stylebox_override("normal", _active_row if index == step else _ordinary_row)


func _present_context(context: Dictionary) -> void:
	_traveler.text = str(context.get("traveler", ""))
	_traveler.tooltip_text = _traveler.text
	_class.text = str(context.get("class_name", ""))
	var accent: Color = Palette.PALETTES.get(context.get("class_id", ""), Palette.PALETTES.warden).accent
	_class.add_theme_color_override("font_color", accent.lerp(Style.INK, 0.6) if accent.get_luminance() < 0.42 else accent)
	_endpoint.text = str(context.get("endpoint", ""))
	_identity.visible = not context.is_empty()


func _fit_card() -> void:
	var bounds: Vector2 = (get_parent() as Control).size
	if bounds.x <= 0 or bounds.y <= 0: return
	size = Vector2(510.0, 326.0).min((bounds - Vector2(24, 24)).max(Vector2.ONE))
	position = (bounds - size) / 2.0
	_identity.vertical = size.x < 435.0
	_endpoint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _identity.vertical else HORIZONTAL_ALIGNMENT_RIGHT
