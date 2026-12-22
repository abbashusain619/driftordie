extends Control

const TARMAC: Color = Color(0.212, 0.180, 0.173, 1.0)
const TARMAC_STRIPE: Color = Color(0.961, 0.914, 0.800, 0.65)
const KERB_RED: Color = Color(0.820, 0.200, 0.149, 1.0)
const KERB_CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const CAR_DRAW_SCALE: float = 3.2

var _car_id: String = CarCatalog.DEFAULT_CAR_ID
var _index_text: String = "1 / 10"
var _status_text: String = "EQUIPPED"
var _status_color: Color = Color(0.243, 0.537, 0.282, 1.0)
var _has_shield_perk: bool = false
var _time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(268.0, 128.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_car(car_id: String, index_text: String, status_text: String, status_color: Color, has_shield_perk: bool) -> void:
	_car_id = car_id
	_index_text = index_text
	_status_text = status_text
	_status_color = status_color
	_has_shield_perk = has_shield_perk
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 10.0:
		return

	# Pit-lane tarmac floor
	draw_rect(Rect2(Vector2.ZERO, size), TARMAC)

	# Scrolling red/cream arcade racing kerbs (top & bottom, moving left so car drives forward)
	var scroll_speed: float = 72.0
	var kerb_w: float = 18.0
	var kerb_h: float = 8.0
	var kerb_shift: float = fposmod(_time * scroll_speed, kerb_w * 2.0)
	var x: float = -kerb_shift
	var toggle: int = 0
	while x < w + kerb_w:
		var kc: Color = KERB_RED if toggle % 2 == 0 else KERB_CREAM
		draw_rect(Rect2(x, 3.0, kerb_w, kerb_h), kc)
		draw_rect(Rect2(x, h - 3.0 - kerb_h, kerb_w, kerb_h), kc)
		x += kerb_w
		toggle += 1

	# Scrolling center dashed road line (moving left to match kerbs)
	var dash_w: float = 22.0
	var dash_gap: float = 22.0
	var period: float = dash_w + dash_gap
	var dx: float = -fposmod(_time * scroll_speed, period)
	while dx < w + dash_w:
		draw_rect(Rect2(dx, h * 0.5 - 2.0, dash_w, 4.0), TARMAC_STRIPE)
		dx += period

	# Warm overhead showroom spotlight oval
	var center: Vector2 = Vector2(w * 0.5, h * 0.54)
	draw_set_transform(center, 0.0, Vector2(1.45, 0.72))
	draw_circle(Vector2.ZERO, 44.0, Color(0.961, 0.914, 0.800, 0.10))
	draw_circle(Vector2.ZERO, 28.0, Color(0.949, 0.788, 0.161, 0.10))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Car sprite dimensions & idle engine bob
	var bob_y: float = round(sin(_time * 24.0) * 0.6)
	var tex: ImageTexture = CarCatalog.get_sprite(_car_id)
	var draw_sz: Vector2 = Vector2(tex.get_width(), tex.get_height()) * CAR_DRAW_SCALE
	var car_pos: Vector2 = center - draw_sz * 0.5 + Vector2(0.0, bob_y)

	# Soft headlight cones projecting onto tarmac ahead
	var lamp_origin: Vector2 = Vector2(car_pos.x + draw_sz.x - 4.0, center.y + bob_y)
	var cone: PackedVector2Array = PackedVector2Array([
		lamp_origin + Vector2(0.0, -14.0),
		lamp_origin + Vector2(72.0, -34.0),
		lamp_origin + Vector2(72.0, 34.0),
		lamp_origin + Vector2(0.0, 14.0),
	])
	draw_colored_polygon(cone, Color(1.0, 0.92, 0.55, 0.13))

	# Pixel idle exhaust puffs behind rear bumper
	for p in 3:
		var phase: float = fposmod(_time * 1.8 + float(p) * 0.33, 1.0)
		var px: float = car_pos.x - 4.0 - phase * 28.0
		var py: float = center.y + (-8.0 if p % 2 == 0 else 6.0) + sin(phase * 6.0) * 2.0
		var p_sz: float = 4.0 + phase * 4.0
		draw_rect(Rect2(px, py - p_sz * 0.5, p_sz, p_sz), Color(0.90, 0.85, 0.75, (1.0 - phase) * 0.45))

	# Grounded dark-ink drop shadow & crisp 16-bit car sprite
	draw_texture_rect(tex, Rect2(car_pos + Vector2(5.0, 7.0), draw_sz), false, Color(0.06, 0.04, 0.04, 0.52))
	draw_texture_rect(tex, Rect2(car_pos, draw_sz), false, Color.WHITE)

	# Live rotating shield preview for shield-perk cars
	if _has_shield_perk:
		var spin: float = _time * 2.0
		for i in 4:
			var a0: float = spin + float(i) * PI * 0.5 - 0.38
			var a1: float = a0 + 0.76
			draw_arc(center + Vector2(0.0, bob_y), 52.0, a0, a1, 8, UIThemeHelper.COL_INK, 6.0, false)
			draw_arc(center + Vector2(0.0, bob_y), 52.0, a0, a1, 8, UIThemeHelper.COL_BLUE, 3.5, false)
			draw_arc(center + Vector2(0.0, bob_y), 52.0, a0 + 0.14, a1 - 0.14, 4, KERB_CREAM, 1.5, false)

	# Clean index tag (top-left) and status pill (top-right)
	var font: Font = UIThemeHelper.get_retro_font()
	var idx_w: float = maxf(52.0, font.get_string_size(_index_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 14.0)
	var idx_rect: Rect2 = Rect2(8.0, 14.0, idx_w, 18.0)
	draw_rect(idx_rect, Color(0.106, 0.078, 0.071, 0.86))
	draw_string(font, Vector2(idx_rect.position.x, 28.0), _index_text, HORIZONTAL_ALIGNMENT_CENTER, idx_w, 11, KERB_CREAM)

	var pill_w: float = maxf(68.0, font.get_string_size(_status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 14.0)
	var pill_rect: Rect2 = Rect2(w - pill_w - 8.0, 14.0, pill_w, 18.0)
	draw_rect(pill_rect, _status_color)
	draw_rect(pill_rect, UIThemeHelper.COL_INK, false, 2.0)
	var label_col: Color = UIThemeHelper.COL_INK if _status_color.get_luminance() > 0.48 else KERB_CREAM
	draw_string(font, Vector2(pill_rect.position.x, 28.0), _status_text, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 10, label_col)

	# Outer 3px cream frame
	draw_rect(Rect2(Vector2.ZERO, size), KERB_CREAM, false, 3.0)
