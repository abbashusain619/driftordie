extends Control

var pos_vector: Vector2 = Vector2.ZERO
var knob_pos: Vector2 = Vector2.ZERO
var max_length: float = 58.0
var active_touch_index: int = -1


func _ready() -> void:
	knob_pos = size * 0.5
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and active_touch_index == -1:
		knob_pos = size * 0.5
		queue_redraw()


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
	var base_alpha: float = 0.34 if active_touch_index != -1 else 0.16
	var ring_col: Color = Color(0.10, 0.92, 1.0, 0.85 if active_touch_index != -1 else 0.45)

	# Outer neon base circle
	draw_circle(center, max_length + 14.0, Color(0.03, 0.06, 0.14, 0.50))
	draw_arc(center, max_length + 14.0, 0.0, TAU, 48, ring_col, 2.4, true)
	draw_arc(center, max_length * 0.55, 0.0, TAU, 36, Color(0.10, 0.92, 1.0, base_alpha), 1.4, true)

	# Subtle directional ticks
	for i in 4:
		var dir: Vector2 = Vector2.from_angle(float(i) * PI * 0.5)
		draw_line(center + dir * (max_length + 2.0), center + dir * (max_length + 11.0), ring_col, 1.8, true)

	# Vector tether
	if pos_vector.length() > 0.08:
		draw_line(center, knob_pos, Color(0.10, 0.92, 1.0, 0.55), 3.0, true)

	# Glowing thumb knob
	var knob_col: Color = Color(0.14, 0.96, 1.0, 0.92) if active_touch_index != -1 else Color(0.65, 0.95, 1.0, 0.65)
	draw_circle(knob_pos, 26.0, Color(0.04, 0.14, 0.24, 0.88))
	draw_arc(knob_pos, 26.0, 0.0, TAU, 32, knob_col, 2.8, true)
	draw_circle(knob_pos, 9.0, Color(knob_col.r, knob_col.g, knob_col.b, 0.85))
