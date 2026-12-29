class_name UIStyle
extends Node
## Unified premium frosted-glass UI style factory for Bramble & Pip v2.3.

const BG_DARK := Color(0.05, 0.08, 0.16, 0.86)
const BG_PANEL := Color(0.06, 0.10, 0.20, 0.88)
const GOLD := Color(1.0, 0.84, 0.30)
const GOLD_SOFT := Color(1.0, 0.86, 0.42, 0.58)
const EMERALD := Color(0.16, 0.72, 0.42)
const AMBER := Color(0.92, 0.52, 0.14)
const AZURE := Color(0.20, 0.58, 0.96)
const VIOLET := Color(0.56, 0.34, 0.86)
const SLATE := Color(0.16, 0.22, 0.36, 0.90)


static func glass_panel(bg: Color = BG_PANEL, border: Color = GOLD_SOFT, radius: int = 20, pad_h: int = 22, pad_v: int = 16, shadow: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	s.shadow_size = shadow
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_offset = Vector2(0, 6)
	return s


static func pill_badge(bg: Color = Color(0.05, 0.09, 0.18, 0.78), border: Color = Color(1, 1, 1, 0.22), radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	s.shadow_size = 8
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	s.shadow_offset = Vector2(0, 3)
	return s


static func style_button(btn: Button, bg: Color, border: Color = Color(1, 1, 1, 0.34), radius: int = 14, shadow: int = 8) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	normal.shadow_size = shadow
	normal.shadow_color = Color(0, 0, 0, 0.36)
	normal.shadow_offset = Vector2(0, 4)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.10)
	hover.border_color = GOLD

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.14)
	pressed.border_color = Color.WHITE
	pressed.shadow_size = 2
	pressed.shadow_offset = Vector2(0, 1)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88))


static func divider(col: Color = Color(1.0, 0.86, 0.42, 0.28)) -> ColorRect:
	var cr := ColorRect.new()
	cr.color = col
	cr.custom_minimum_size = Vector2(0, 2)
	return cr
