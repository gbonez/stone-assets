class_name MenuTheme
extends RefCounted
## One look for the main menu and freeplay screens: dark glass panels, teal accents, rounded buttons.

const ACCENT := Color(0.36, 0.8, 0.92)
const PANEL_COLOR := Color(0.05, 0.09, 0.14, 0.86)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 20

	for type_name in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type_name, _button_box(Color(0.13, 0.35, 0.5)))
		theme.set_stylebox("hover", type_name, _button_box(Color(0.2, 0.48, 0.68)))
		theme.set_stylebox("pressed", type_name, _button_box(Color(0.09, 0.24, 0.36)))
		theme.set_stylebox("disabled", type_name, _button_box(Color(0.2, 0.22, 0.25)))
		theme.set_stylebox("focus", type_name, _focus_box())
		theme.set_color("font_color", type_name, Color.WHITE)
		theme.set_color("font_hover_color", type_name, Color.WHITE)
		theme.set_color("font_pressed_color", type_name, Color.WHITE)
		theme.set_color("font_focus_color", type_name, Color.WHITE)

	theme.set_stylebox("panel", "PanelContainer", panel_box())

	for style_name in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(style_name, "CheckBox", StyleBoxEmpty.new())

	for style_name in ["normal", "focus", "read_only"]:
		theme.set_stylebox(style_name, "LineEdit", _line_edit_box(style_name == "focus"))
	theme.set_color("font_color", "LineEdit", Color.WHITE)
	theme.set_color("caret_color", "LineEdit", ACCENT)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 4.0
	fill.content_margin_bottom = 4.0
	var fill_bright := fill.duplicate() as StyleBoxFlat
	fill_bright.bg_color = ACCENT.lightened(0.3)
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill_bright)
	return theme


static func panel_box() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(22.0)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 10
	return style


static func _button_box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	style.border_color = color.lightened(0.25)
	style.set_border_width_all(1)
	return style


static func _focus_box() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style


static func _line_edit_box(focused: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	style.border_color = ACCENT if focused else Color(1.0, 1.0, 1.0, 0.25)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style
