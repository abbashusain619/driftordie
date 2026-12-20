extends Control

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const RED: Color = Color(0.851, 0.220, 0.161, 1.0)
const DARK_RED: Color = Color(0.600, 0.129, 0.094, 1.0)
const STEEL: Color = Color(0.550, 0.510, 0.450, 1.0)

var pos_vector: Vector2 = Vector2.ZERO
var knob_pos: Vector2 = Vector2.ZERO
var max_length: float = 58.0
var active_touch_index: int = -1


func _ready() -> void:
	_apply_safe_area()
	knob_pos = size * 0.5
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()
		if active_touch_index == -1:
			knob_pos = size * 0.5
			queue_redraw()


func _apply_safe_area() -> void:
	if not is_inside_tree():
		return
	var bottom_inset: float = float(UIThemeHelper.get_safe_insets(get_viewport_rect().size)["bottom"])
	var target_bottom: float = -36.0 - bottom_inset
	var target_top: float = -216.0 - bottom_inset
	if not is_equal_approx(offset_bottom, target_bottom) or not is_equal_approx(offset_top, target_top):
		offset_bottom = target_bottom
		offset_top = target_top


func reset_stick() -> void:
	active_touch_index = -1
	pos_vector = Vector2.ZERO
	knob_pos = size * 0.5
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		if active_touch_index != -1:
			reset_stick()
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed and active_touch_index == -1:
			if local_pos.distance_to(size * 0.5) <= max_length + 36.0:
				active_touch_index = touch.index
				_update_joystick(local_pos)
				get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == active_touch_index:
			reset_stick()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == active_touch_index:
			var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag.position
			_update_joystick(local_pos)


func _update_joystick(local_pos: Vector2) -> void:
	var center: Vector2 = size * 0.5
	var vector: Vector2 = local_pos - center
	if vector.length() > max_length:
		vector = vector.normalized() * max_length
	knob_pos = center + vector
	pos_vector = vector / maxf(max_length, 1.0)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var gate_r: float = max_length + 14.0

	# Chunky 8-way octagonal arcade gate housing
	var oct: PackedVector2Array = PackedVector2Array()
	for i in 9:
		var ang: float = (TAU / 8.0) * float(i) + PI / 8.0
		oct.append(center + Vector2.from_angle(ang) * gate_r)

	# Hard offset drop shadow
	var oct_shadow: PackedVector2Array = PackedVector2Array()
	for p in oct:
		oct_shadow.append(p + Vector2(4.0, 4.0))
	draw_colored_polygon(oct_shadow, Color(0.0, 0.0, 0.0, 0.45))

	draw_colored_polygon(oct, Color(INK.r, INK.g, INK.b, 0.86))
	draw_polyline(oct, CREAM if active_touch_index != -1 else Color(CREAM.r, CREAM.g, CREAM.b, 0.72), 3.0, false)

	# Recessed cross gate grooves
	draw_line(center + Vector2(-gate_r + 16.0, 0.0), center + Vector2(gate_r - 16.0, 0.0), Color(0.28, 0.23, 0.19, 0.8), 6.0, false)
	draw_line(center + Vector2(0.0, -gate_r + 16.0), center + Vector2(0.0, gate_r - 16.0), Color(0.28, 0.23, 0.19, 0.8), 6.0, false)
	draw_circle(center, 11.0, Color(0.22, 0.17, 0.14, 1.0))

	# Steel joystick shaft
	draw_line(center, knob_pos, INK, 12.0, false)
	draw_line(center, knob_pos, STEEL, 6.0, false)

	# Cherry-red arcade cabinet ball-top with hard ink rim & square specular highlight
	draw_circle(knob_pos + Vector2(3.0, 3.0), 26.0, Color(0.0, 0.0, 0.0, 0.48))
	draw_circle(knob_pos, 26.0, INK)
	draw_circle(knob_pos, 22.5, DARK_RED)
	draw_circle(knob_pos + Vector2(-2.0, -2.5), 18.5, RED)
	draw_rect(Rect2(knob_pos + Vector2(-11.0, -11.0), Vector2(8.0, 8.0)), CREAM)
	draw_rect(Rect2(knob_pos + Vector2(-3.0, -14.0), Vector2(4.0, 4.0)), CREAM)
