extends Node2D

var _is_active: bool = false
var _has_shield: bool = false
var _boost_timer: float = 0.0
var _boost_ratio: float = 0.0
var _invuln_timer: float = 0.0
var _pulse_time: float = 0.0


func update_state(
	is_active: bool,
	has_shield: bool,
	boost_timer: float,
	boost_ratio: float,
	invuln_timer: float,
	pulse_time: float
) -> void:
	_is_active = is_active
	_has_shield = has_shield
	_boost_timer = boost_timer
	_boost_ratio = boost_ratio
	_invuln_timer = invuln_timer
	_pulse_time = pulse_time
	queue_redraw()


func _draw() -> void:
	var blink_alpha: float = 1.0
	if _invuln_timer > 0.0:
		blink_alpha = 0.42 if int(_invuln_timer * 14.0) % 2 == 0 else 0.95

	var neon_col: Color = Color(1.0, 0.84, 0.2, blink_alpha) if _boost_timer > 0.0 else Color(0.08, 0.95, 1.0, blink_alpha)
	var hull_col: Color = Color(0.04, 0.09, 0.16, blink_alpha)

	# Headlight beams
	var beam_col: Color = Color(neon_col.r, neon_col.g, neon_col.b, 0.10 * blink_alpha)
	draw_colored_polygon(
		PackedVector2Array([Vector2(18, -7), Vector2(90, -28), Vector2(90, 28), Vector2(18, 7)]),
		beam_col
	)

	# Boost exhaust flame
	if _boost_timer > 0.0 and _is_active:
		var flicker: float = randf_range(0.78, 1.25)
		draw_colored_polygon(
			PackedVector2Array([Vector2(-19, -6), Vector2(-38.0 * flicker, 0), Vector2(-19, 6)]),
			Color(1.0, 0.72, 0.12, 0.92 * blink_alpha)
		)
		draw_colored_polygon(
			PackedVector2Array([Vector2(-19, -3.5), Vector2(-28.0 * flicker, 0), Vector2(-19, 3.5)]),
			Color(1.0, 0.98, 0.82, 0.95 * blink_alpha)
		)

	# Sleek drift coupe body pointing +X
	var body: PackedVector2Array = PackedVector2Array([
		Vector2(21, 0),
		Vector2(16, -9),
		Vector2(-14, -10.5),
		Vector2(-19, -8),
		Vector2(-19, 8),
		Vector2(-14, 10.5),
		Vector2(16, 9),
	])
	draw_colored_polygon(body, hull_col)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, neon_col, 2.4, true)

	# Cockpit windshield & rear deck stripe
	var cockpit: PackedVector2Array = PackedVector2Array([
		Vector2(8, -6.2),
		Vector2(-5, -6.8),
		Vector2(-9, -4.5),
		Vector2(-9, 4.5),
		Vector2(-5, 6.8),
		Vector2(8, 6.2),
	])
	draw_colored_polygon(cockpit, Color(neon_col.r * 0.25, neon_col.g * 0.45, neon_col.b * 0.65, 0.9 * blink_alpha))
	draw_line(Vector2(10, 0), Vector2(18, 0), neon_col, 1.8, true)

	# Twin taillights
	draw_line(Vector2(-19, -7.2), Vector2(-19, -2.5), Color(1.0, 0.18, 0.45, blink_alpha), 2.8, true)
	draw_line(Vector2(-19, 2.5), Vector2(-19, 7.2), Color(1.0, 0.18, 0.45, blink_alpha), 2.8, true)

	# Boost duration arc around car
	if _boost_timer > 0.0:
		draw_arc(Vector2.ZERO, 28.0, -PI * 0.5, -PI * 0.5 + TAU * _boost_ratio, 28, Color(1.0, 0.85, 0.2, 0.78), 2.2, true)

	# Pulsing hexagonal shield ring
	if _has_shield:
		var pulse: float = 1.0 + sin(_pulse_time * 6.0) * 0.06
		var sr: float = 31.0 * pulse
		var hex: PackedVector2Array = PackedVector2Array()
		for i in 7:
			var ang: float = (TAU / 6.0) * float(i) + _pulse_time * 1.4
			hex.append(Vector2.from_angle(ang) * sr)
		draw_polyline(hex, Color(0.22, 0.95, 1.0, 0.88), 2.4, true)
		draw_circle(Vector2.ZERO, sr * 0.95, Color(0.18, 0.9, 1.0, 0.10))
