class_name UIThemeHelper
extends RefCounted

const COL_INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const COL_BG: Color = Color(0.106, 0.078, 0.071, 0.96)
const COL_CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const COL_RED: Color = Color(0.851, 0.220, 0.161, 1.0)
const COL_GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)
const COL_ORANGE: Color = Color(0.910, 0.416, 0.090, 1.0)
const COL_GREEN: Color = Color(0.243, 0.537, 0.282, 1.0)
const COL_BLUE: Color = Color(0.184, 0.431, 0.651, 1.0)
const COL_MUTED: Color = Color(0.651, 0.588, 0.478, 1.0)
const COL_TEXT: Color = Color(0.961, 0.914, 0.800, 1.0)

const RETRO_FONT_PATH: String = "res://assets/fonts/drift_arcade.ttf"

static var _retro_font: Font = null


static func get_retro_font() -> Font:
	if _retro_font == null:
		var loaded: Font = load(RETRO_FONT_PATH) as Font
		if loaded != null:
			_retro_font = loaded
		else:
			var f: SystemFont = SystemFont.new()
			f.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"])
			f.font_weight = 700
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			_retro_font = f
	return _retro_font


static func make_panel(border_color: Color, bg_alpha: float = 0.96, _radius: int = 0, border_width: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(COL_INK.r, COL_INK.g, COL_INK.b, bg_alpha)
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(4.0, 4.0)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	return sb


static func make_button(border_color: Color, fill_color: Color, _radius: int = 0, border_width: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(3.0, 3.0)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func style_button(btn: Button, accent: Color, font_size: int = 20, min_height: float = 56.0, filled: bool = false) -> void:
	btn.custom_minimum_size.y = min_height
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", get_retro_font())
	btn.add_theme_font_size_override("font_size", font_size)

	var is_mobile: bool = OS.has_feature("mobile")
	var normal_bg: Color = accent if filled else Color(COL_INK.r, COL_INK.g, COL_INK.b, 0.94)
	var border_col: Color = COL_CREAM if filled else accent
	var hover_bg: Color = normal_bg if is_mobile else (accent.lightened(0.14) if filled else COL_INK.lightened(0.14))
	var hover_border: Color = border_col if is_mobile else COL_CREAM
	var press_bg: Color = accent.darkened(0.18) if filled else accent

	btn.add_theme_stylebox_override("normal", make_button(border_col, normal_bg, 0, 3))
	btn.add_theme_stylebox_override("hover", make_button(hover_border, hover_bg, 0, 3))
	btn.add_theme_stylebox_override("pressed", make_button(COL_CREAM, press_bg, 0, 3))
	btn.add_theme_stylebox_override("disabled", make_button(border_col, normal_bg, 0, 3))

	var is_light_fill: bool = filled and (accent.get_luminance() > 0.48)
	var text_col: Color = COL_INK if is_light_fill else COL_CREAM
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col if is_mobile else (COL_INK if is_light_fill else Color.WHITE))
	btn.add_theme_color_override("font_pressed_color", COL_INK if is_light_fill else Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", text_col)


static func style_label(lbl: Label, font_size: int, color: Color, shadow_px: int = 2) -> void:
	lbl.add_theme_font_override("font", get_retro_font())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if shadow_px > 0:
		lbl.add_theme_color_override("font_shadow_color", COL_INK)
		lbl.add_theme_constant_override("shadow_offset_x", shadow_px)
		lbl.add_theme_constant_override("shadow_offset_y", shadow_px)
		lbl.add_theme_constant_override("shadow_outline_size", 0)
		lbl.add_theme_color_override("font_outline_color", COL_INK)
		lbl.add_theme_constant_override("outline_size", 2)


static func make_progress_bg() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_INK
	sb.border_color = COL_CREAM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	return sb


static func make_progress_fill(color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(0)
	return sb


static func make_badge(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb


static func format_time(seconds: float) -> String:
	var total: int = maxi(int(floor(seconds)), 0)
	var mins: int = total / 60
	var secs: int = total % 60
	return "%02d:%02d" % [mins, secs]


static func apply_safe_margins(margin: MarginContainer, viewport_size: Vector2, base_pad: int = 16) -> void:
	if margin == null:
		return
	var insets: Dictionary = get_safe_insets(viewport_size)
	margin.add_theme_constant_override("margin_top", base_pad + int(insets["top"]))
	margin.add_theme_constant_override("margin_bottom", base_pad + int(insets["bottom"]))
	margin.add_theme_constant_override("margin_left", base_pad + int(insets["left"]))
	margin.add_theme_constant_override("margin_right", base_pad + int(insets["right"]))


static func get_safe_insets(viewport_size: Vector2) -> Dictionary:
	var empty: Dictionary = {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	if not OS.has_feature("mobile"):
		return empty
	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0:
		return empty
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var scale_x: float = viewport_size.x / float(win_size.x)
	var scale_y: float = viewport_size.y / float(win_size.y)
	return {
		"top": maxf(0.0, float(safe.position.y) * scale_y),
		"left": maxf(0.0, float(safe.position.x) * scale_x),
		"right": maxf(0.0, float(win_size.x - safe.end.x) * scale_x),
		"bottom": maxf(0.0, float(win_size.y - safe.end.y) * scale_y),
	}
