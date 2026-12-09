extends PanelContainer

const Style = preload("res://root_ui.gd")
const Traveler = preload("res://title_traveler_preview.gd")
const Palette = preload("res://ui/gameplay/wilds_gate_art.gd")
const Network = preload("res://network_settings.gd")
const MUTED := Color("#d4bda1")
const AMBER := Color("#e2b682")

signal rejoin_requested
signal menu_requested

var _portrait: Traveler
var _name_label: Label
var _class_label: Label
var _endpoint: Label
var _held: Label
var _feedback: Label
var _rejoin: Button
var _menu: Button


func _ready() -> void:
	name = "RejoinCard"
	add_theme_stylebox_override("panel", Style.flat_style(Color("#251c15"), Color("#785737"), 1, 8, 12))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	add_child(body)
	var title := _caption(body, "Host disconnected", 28, Style.INK)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif"])
	title.add_theme_font_override("font", serif)
	_caption(body, "Rejoin when the host returns to the Garden or resumes the expedition.", 15, MUTED)

	var identity := PanelContainer.new()
	identity.add_theme_stylebox_override("panel", Style.flat_style(Color("#31291d"), Color("#6f5b40"), 1, 5, 6))
	body.add_child(identity)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	identity.add_child(row)
	_portrait = Traveler.new()
	_portrait.roster_mode = true
	_portrait.thumbnail_only = true
	row.add_child(_portrait)

	var traveler := VBoxContainer.new()
	traveler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traveler.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(traveler)
	_name_label = _caption(traveler, "", 21, Style.INK)
	_name_label.name = "RejoinTraveler"
	_name_label.add_theme_font_override("font", serif)
	_class_label = _caption(traveler, "", 14, MUTED)

	var host := VBoxContainer.new()
	host.alignment = BoxContainer.ALIGNMENT_CENTER
	host.custom_minimum_size.x = 152
	row.add_child(host)
	_caption(host, "Last host", 13, MUTED)
	_endpoint = _caption(host, "", 15, Style.INK)
	_endpoint.name = "RejoinEndpoint"

	_held = _caption(body, "", 15, AMBER)
	_held.name = "RejoinInventoryHold"
	_feedback = _caption(body, "", 15, MUTED)
	_feedback.name = "RejoinStatus"
	body.add_child(HSeparator.new())
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(actions)
	_menu = Style.button(actions, "Main Menu", menu_requested.emit)
	_menu.name = "RejoinMainMenu"
	_rejoin = Style.button(actions, "Rejoin Garden", rejoin_requested.emit)
	_rejoin.name = "RejoinGarden"
	_rejoin.add_theme_stylebox_override("normal", Style.flat_style(AMBER, Color("#ae8357"), 1, 6, 7))
	_rejoin.add_theme_stylebox_override("hover", Style.flat_style(Color("#f3c99a"), AMBER, 1, 6, 7))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		_rejoin.add_theme_color_override(state, Color("#281a10"))


func present(offer: Dictionary, profile: Dictionary, available: bool, feedback: String) -> void:
	_name_label.text = str(profile.name) if available else str(offer.traveler)
	_class_label.text = "%s · Level %d" % [profile.class_name, profile.level] if available else "Traveler unavailable"
	var class_key := str(profile.get("class_name", "")).to_lower()
	var colors: Dictionary = Palette.PALETTES.get(class_key, Palette.PALETTES.warden)
	var accent: Color = colors.accent
	_class_label.add_theme_color_override("font_color", accent.lerp(Style.INK, .6) if accent.get_luminance() < .42 else accent)
	_portrait.visible = available
	if available:
		var summaries: Array[Dictionary] = [profile]
		_portrait.present(summaries, 0)
	_endpoint.text = Network.format_endpoint(offer.address, offer.port)
	_held.text = "Personal inventory is held by this Garden. Rejoin with this traveler to recover it."
	_held.visible = bool(offer.held)
	_feedback.text = feedback
	_feedback.visible = not feedback.is_empty()
	_rejoin.disabled = not available


func focus_action() -> void:
	if _rejoin.disabled: _menu.grab_focus()
	else: _rejoin.grab_focus()


func _caption(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var control := Style.label(parent, font_size, color)
	control.text = value
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.add_theme_constant_override("outline_size", 0)
	return control
