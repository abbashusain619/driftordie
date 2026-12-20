class_name UIThemeHelper
extends RefCounted

const COL_BG: Color = Color(0.03, 0.045, 0.10, 0.90)
const COL_CYAN: Color = Color(0.10, 0.92, 1.0, 1.0)
const COL_MAGENTA: Color = Color(1.0, 0.22, 0.62, 1.0)
const COL_GOLD: Color = Color(1.0, 0.84, 0.20, 1.0)
const COL_GREEN: Color = Color(0.20, 1.0, 0.56, 1.0)
const COL_VIOLET: Color = Color(0.76, 0.42, 1.0, 1.0)
const COL_MUTED: Color = Color(0.64, 0.74, 0.88, 1.0)
const COL_TEXT: Color = Color(0.95, 0.98, 1.0, 1.0)


static func make_panel(border_color: Color, bg_alpha: float = 0.90, radius: int = 18, border_width: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.045, 0.10, bg_alpha)
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(border_color.r, border_color.g, border_color.b, 0.18)
	sb.shadow_size = 10
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 20.0
	sb.content_margin_bottom = 20.0
	return sb


static func make_button(border_color: Color, fill_color: Color, radius: int = 14, border_width: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func style_button(btn: Button, accent: Color, font_size: int = 20, min_height: float = 58.0, filled: bool = false) -> void:
	btn.custom_minimum_size.y = min_height
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)

	var normal_bg: Color = Color(accent.r, accent.g, accent.b, 0.24) if filled else Color(0.05, 0.08, 0.16, 0.88)
	var hover_bg: Color = Color(accent.r, accent.g, accent.b, 0.36) if filled else Color(accent.r, accent.g, accent.b, 0.18)
	var press_bg: Color = Color(accent.r, accent.g, accent.b, 0.50)

	btn.add_theme_stylebox_override("normal", make_button(accent, normal_bg, 14, 2))
	btn.add_theme_stylebox_override("hover", make_button(accent.lightened(0.2), hover_bg, 14, 2))
	btn.add_theme_stylebox_override("pressed", make_button(Color.WHITE, press_bg, 14, 2))
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)


static func style_label(lbl: Label, font_size: int, color: Color, outline_size: int = 0) -> void:
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.92))
		lbl.add_theme_constant_override("outline_size", outline_size)


static func make_progress_bg() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.20, 0.85)
	sb.set_corner_radius_all(4)
	return sb


static func make_progress_fill(color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(4)
	return sb


static func format_time(seconds: float) -> String:
	var total: int = maxi(int(floor(seconds)), 0)
	var mins: int = total / 60
	var secs: int = total % 60
	return "%02d:%02d" % [mins, secs]
