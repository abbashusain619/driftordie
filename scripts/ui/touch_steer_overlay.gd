extends Control

const TOP_HUD_SAFE_Y: float = 110.0
const HINT_DURATION: float = 3.5

var steer_axis: float = 0.0
var is_enabled: bool = false

var _active_touches: Dictionary = {}
var _touch_order: Array[int] = []
var _hint_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func start_run_hint() -> void:
	_hint_timer = HINT_DURATION
	queue_redraw()


func reset_input() -> void:
	_active_touches.clear()
	_touch_order.clear()
	steer_axis = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _hint_timer > 0.0:
		_hint_timer = maxf(_hint_timer - delta, 0.0)
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_enabled:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed and local_pos.y >= TOP_HUD_SAFE_Y:
			var side: float = -1.0 if local_pos.x < size.x * 0.5 else 1.0
			_active_touches[touch.index] = side
			_touch_order.erase(touch.index)
			_touch_order.append(touch.index)
			_refresh_axis()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if not touch.pressed and _active_touches.has(touch.index):
			_active_touches.erase(touch.index)
			_touch_order.erase(touch.index)
			_refresh_axis()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if is_enabled and _active_touches.has(drag.index):
			var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag.position
			var side: float = -1.0 if local_pos.x < size.x * 0.5 else 1.0
			if float(_active_touches[drag.index]) != side:
				_active_touches[drag.index] = side
				_refresh_axis()


func _refresh_axis() -> void:
	if _touch_order.is_empty():
		steer_axis = 0.0
	else:
		var latest_idx: int = _touch_order[_touch_order.size() - 1]
		steer_axis = float(_active_touches.get(latest_idx, 0.0))
	queue_redraw()


func _draw() -> void:
	if not is_enabled:
		return

	# Subtle active-side glow when holding left or right
	if steer_axis < -0.5:
		draw_rect(Rect2(0.0, 0.0, 14.0, size.y), Color(0.10, 0.92, 1.0, 0.22))
	elif steer_axis > 0.5:
		draw_rect(Rect2(size.x - 14.0, 0.0, 14.0, size.y), Color(0.10, 0.92, 1.0, 0.22))

	if _hint_timer <= 0.0:
		return

	var fade: float = clampf(_hint_timer / 1.2, 0.0, 1.0)
	var pulse: float = 0.55 + 0.45 * sin(_hint_timer * 7.0)
	var alpha: float = fade * pulse * 0.65
	var col: Color = Color(0.12, 0.92, 1.0, alpha)
	var mid_y: float = size.y - 120.0
	var mid_x: float = size.x * 0.5

	# Subtle vertical divider
	draw_line(Vector2(mid_x, size.y - 190.0), Vector2(mid_x, size.y - 50.0), Color(0.12, 0.92, 1.0, alpha * 0.45), 1.5, true)

	# Left chevron
	var left_c: Vector2 = Vector2(mid_x - 108.0, mid_y)
	draw_polyline(PackedVector2Array([left_c + Vector2(12, -16), left_c + Vector2(-8, 0), left_c + Vector2(12, 16)]), col, 3.0, true)

	# Right chevron
	var right_c: Vector2 = Vector2(mid_x + 108.0, mid_y)
	draw_polyline(PackedVector2Array([right_c + Vector2(-12, -16), right_c + Vector2(8, 0), right_c + Vector2(-12, 16)]), col, 3.0, true)

	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(mid_x - 148.0, mid_y + 38.0), "STEER", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 14, col)
		draw_string(font, Vector2(mid_x + 68.0, mid_y + 38.0), "STEER", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 14, col)
