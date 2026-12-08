extends ConfirmationDialog
## Shared title-menu recovery card. File paths stay in the optional details.
const RootUI = preload("res://root_ui.gd")

var recovery_picker: OptionButton
var heading: Label
var status: Label
var description: Label
var affected: VBoxContainer
var disclosure: Button
var file_scroll: ScrollContainer
var file_details: Label
var content_scroll: ScrollContainer
var expanded_height := 430
var collapsed_height := 340

func _ready() -> void:
 title = "Save Recovery"
 dialog_hide_on_ok = false
 get_label().hide()
 get_ok_button().theme_type_variation = &"PrimaryButton"
 content_scroll = ScrollContainer.new()
 content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 add_child(content_scroll)
 var panel := PanelContainer.new()
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
 panel.add_theme_stylebox_override("panel", RootUI.flat_style(Color("#211a14"), Color("#846548"), 1, 8, 12))
 content_scroll.add_child(panel)
 var body := VBoxContainer.new()
 body.add_theme_constant_override("separation", 6)
 panel.add_child(body)
 status = _label(body, 14, Color("#dcb47e"))
 heading = _label(body, 26, RootUI.INK)
 RootUI.style_title(heading)
 description = _label(body, 16, Color("#e4ceb1"))
 recovery_picker = OptionButton.new()
 body.add_child(recovery_picker)
 affected = VBoxContainer.new()
 affected.add_theme_constant_override("separation", 5)
 body.add_child(affected)
 disclosure = Button.new()
 disclosure.text = "Save details"
 disclosure.toggle_mode = true
 disclosure.alignment = HORIZONTAL_ALIGNMENT_LEFT
 body.add_child(disclosure)
 file_scroll = ScrollContainer.new()
 file_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 file_scroll.custom_minimum_size.y = 82
 body.add_child(file_scroll)
 file_details = _label(file_scroll, 13, Color("#d3b691"))
 file_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 disclosure.toggled.connect(func(expanded: bool):
  file_scroll.visible = expanded
  if expanded:
   size.y = expanded_height
   move_to_center()
   content_scroll.ensure_control_visible.call_deferred(file_scroll)
  else:
   size.y = collapsed_height
   move_to_center()
   content_scroll.scroll_vertical = 0)

func open() -> void:
 var bounds := get_parent().get_viewport().get_visible_rect().size
 var card_width := int(clampf(bounds.x - 24.0, 280.0, 510.0))
 expanded_height = int(minf(bounds.y - 48.0, 435.0))
 file_scroll.custom_minimum_size.y = 58 if bounds.y < 440.0 else 82
 collapsed_height = mini(expanded_height, 340)
 popup_centered(Vector2i(card_width, collapsed_height))
 content_scroll.scroll_vertical = 0
 get_cancel_button().grab_focus()

func present(title_text: String, status_text: String, message: String, saves: PackedStringArray,
 details: String, action: String, available: bool) -> void:
 heading.text = title_text
 status.text = status_text
 description.text = message
 for child in affected.get_children():
  affected.remove_child(child)
  child.queue_free()
 for name_text in saves:
  var row := PanelContainer.new()
  row.add_theme_stylebox_override("panel", RootUI.flat_style(Color("#30261c"), Color("#624c37"), 1, 5, 5))
  affected.add_child(row)
  var save := _label(row, 15, RootUI.INK)
  save.text = name_text
 file_details.text = details
 disclosure.visible = not details.is_empty()
 disclosure.set_pressed_no_signal(false)
 file_scroll.hide()
 ok_button_text = action
 get_ok_button().disabled = not available
 get_ok_button().visible = not action.is_empty()
 cancel_button_text = "Cancel" if available else "Close"
 content_scroll.scroll_vertical = 0

func _label(parent: Node, font_size: int, color: Color) -> Label:
 var control := Label.new()
 control.add_theme_font_size_override("font_size", font_size)
 control.add_theme_color_override("font_color", color)
 control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 parent.add_child(control)
 return control
