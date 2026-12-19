class_name UITheme
extends RefCounted
## Programmatic visual design system for Battle Arena Draw.
## Clean light battlefield palette, high-contrast Red/Blue team accents,
## rounded cards, and generous touch targets for landscape Android phones.

const BG_CANVAS: Color = Color(0.957, 0.965, 0.980, 1.0)
const BG_PANEL: Color = Color(1.0, 1.0, 1.0, 1.0)
const BG_SUBTLE: Color = Color(0.922, 0.937, 0.961, 1.0)
const BORDER_LIGHT: Color = Color(0.808, 0.843, 0.894, 1.0)
const TEXT_PRIMARY: Color = Color(0.086, 0.118, 0.180, 1.0)
const TEXT_SECONDARY: Color = Color(0.353, 0.408, 0.494, 1.0)
const ACCENT_RED: Color = Color(0.878, 0.235, 0.235, 1.0)
const ACCENT_RED_DARK: Color = Color(0.718, 0.145, 0.145, 1.0)
const ACCENT_BLUE: Color = Color(0.176, 0.478, 0.902, 1.0)
const ACCENT_BLUE_DARK: Color = Color(0.110, 0.337, 0.722, 1.0)
const ACCENT_GOLD: Color = Color(0.925, 0.588, 0.082, 1.0)
const ACCENT_GREEN: Color = Color(0.125, 0.659, 0.408, 1.0)
const ACCENT_DARK: Color = Color(0.118, 0.161, 0.231, 1.0)


static func make_panel_style(
	bg: Color = BG_PANEL,
	border: Color = BORDER_LIGHT,
	radius: int = 16,
	border_width: int = 2,
	shadow_size: int = 8
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	if shadow_size > 0:
		sb.shadow_color = Color(0.08, 0.13, 0.24, 0.08)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 3)
	return sb


static func style_button(
	btn: Button,
	bg_color: Color = ACCENT_BLUE,
	text_color: Color = Color.WHITE,
	font_size: int = 20,
	radius: int = 14,
	min_size: Vector2 = Vector2(0, 54)
) -> void:
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.60, 0.67, 1.0))

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = bg_color
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	normal.shadow_color = Color(0.06, 0.10, 0.20, 0.14)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0, 3)

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = bg_color.lightened(0.08)

	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = bg_color.darkened(0.12)
	pressed.shadow_size = 2
	pressed.shadow_offset = Vector2(0, 1)

	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color(0.84, 0.87, 0.91, 1.0)
	disabled.shadow_size = 0

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)


static func style_secondary_button(
	btn: Button,
	font_size: int = 18,
	radius: int = 12,
	min_size: Vector2 = Vector2(0, 48)
) -> void:
	style_button(btn, BG_PANEL, TEXT_PRIMARY, font_size, radius, min_size)
	for state_name in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = btn.get_theme_stylebox(state_name).duplicate() as StyleBoxFlat
		sb.border_color = BORDER_LIGHT
		sb.set_border_width_all(2)
		if state_name == "hover":
			sb.bg_color = BG_SUBTLE
		elif state_name == "pressed":
			sb.bg_color = Color(0.86, 0.89, 0.94, 1.0)
		btn.add_theme_stylebox_override(state_name, sb)


static func attach_tap_feedback(btn: Button) -> void:
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.button_down.connect(func() -> void:
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.96, 0.96), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK)
	)
