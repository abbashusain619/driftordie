extends Control

const TOP_HUD_SAFE_Y: float = 110.0
const HINT_DURATION: float = 3.5
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)

var steer_axis: float = 0.0
var is_enabled: bool = false
var pause_rect_provider: Control = null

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
	if not is_enabled or get_tree().paused:
		return
	if _hint_timer > 0.0:
		_hint_timer = maxf(_hint_timer - delta, 0.0)
		queue_redraw()


func _is_over_pause_button(local_pos: Vector2) -> bool:
	if pause_rect_provider != null and pause_rect_provider.has_method("get_pause_rect"):
		var rect: Rect2 = pause_rect_provider.call("get_pause_rect")
		if rect.size != Vector2.ZERO:
			return rect.grow(12.0).has_point(local_pos)
	var safe_top: float = TOP_HUD_SAFE_Y + float(UIThemeHelper.get_safe_insets(size)["top"])
	return local_pos.y < safe_top and local_pos.x > size.x - 100.0


func _unhandled_input(event: InputEvent) -> void:
	if not is_enabled:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed and not _is_over_pause_button(local_pos):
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

	# Subtle blocky cream edge tick when actively holding left or right
	if steer_axis < -0.5:
		draw_rect(Rect2(0.0, size.y * 0.5 - 64.0, 10.0, 128.0), INK)
		draw_rect(Rect2(0.0, size.y * 0.5 - 60.0, 6.0, 120.0), GOLD)
	elif steer_axis > 0.5:
		draw_rect(Rect2(size.x - 10.0, size.y * 0.5 - 64.0, 10.0, 128.0), INK)
		draw_rect(Rect2(size.x - 6.0, size.y * 0.5 - 60.0, 6.0, 120.0), GOLD)

	if _hint_timer <= 0.0:
		return

	# Blinking classic arcade [ < L ] | [ R > ] tags fading out after run start
	if _hint_timer < 1.2 and int(_hint_timer * 10.0) % 2 == 1:
		return

	var bottom_inset: float = float(UIThemeHelper.get_safe_insets(size)["bottom"])
	var mid_y: float = size.y - 106.0 - bottom_inset
	var mid_x: float = size.x * 0.5
	var tag_size: Vector2 = Vector2(102.0, 40.0)
	var left_rect: Rect2 = Rect2(Vector2(mid_x - 144.0, mid_y - 20.0), tag_size)
	var right_rect: Rect2 = Rect2(Vector2(mid_x + 42.0, mid_y - 20.0), tag_size)
	var font: Font = UIThemeHelper.get_retro_font()

	_draw_tag(left_rect, "< L", font)
	_draw_tag(right_rect, "R >", font)


func _draw_tag(rect: Rect2, label: String, font: Font) -> void:
	draw_rect(Rect2(rect.position + Vector2(3.0, 3.0), rect.size), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(rect, INK)
	draw_rect(rect, CREAM, false, 3.0)
	if font != null:
		draw_string(font, rect.position + Vector2(0.0, 27.0), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, CREAM)
