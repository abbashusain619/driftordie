extends Control

const EDGE_PAD_X: float = 28.0
const EDGE_PAD_TOP: float = 104.0
const EDGE_PAD_BOTTOM: float = 34.0
const MAX_PICKUP_DIST: float = 1500.0
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

var _pulse_time: float = 0.0
var _safe_insets: Dictionary = {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_insets = UIThemeHelper.get_safe_insets(size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_safe_insets = UIThemeHelper.get_safe_insets(size)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	_pulse_time += delta
	queue_redraw()


func _draw() -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return

	var canvas_xform: Transform2D = get_viewport().get_canvas_transform()
	var insets: Dictionary = _safe_insets
	var vp_rect: Rect2 = Rect2(Vector2.ZERO, size)
	var min_x: float = EDGE_PAD_X + float(insets["left"])
	var max_x: float = maxf(min_x + 10.0, size.x - EDGE_PAD_X - float(insets["right"]))
	var min_y: float = EDGE_PAD_TOP + float(insets["top"])
	var max_y: float = maxf(min_y + 10.0, size.y - EDGE_PAD_BOTTOM - float(insets["bottom"]))
	var center: Vector2 = size * 0.5
	var cam_world: Vector2 = canvas_xform.affine_inverse() * center

	# Off-screen missile arrows
	var groups: Array[String] = ["missile", "mini_missile", "barrage_missile"]
	for group_name in groups:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is BaseMissile and is_instance_valid(node):
				var missile: BaseMissile = node as BaseMissile
				if missile.is_destroyed or missile.is_dying or not missile.visible:
					continue
				var screen_pos: Vector2 = canvas_xform * missile.global_position
				if vp_rect.grow(-8.0).has_point(screen_pos):
					continue
				var dist: float = missile.global_position.distance_to(cam_world)
				var marker: Vector2 = _clamp_to_edge(center, screen_pos, min_x, max_x, min_y, max_y)
				var dir: Vector2 = (screen_pos - center).normalized()
				_draw_arrow(marker, dir, missile.missile_color, dist)

	# Off-screen pickup squares
	for node in get_tree().get_nodes_in_group("pickup"):
		if is_instance_valid(node) and node is Node2D:
			var pickup: Node2D = node as Node2D
			var dist: float = pickup.global_position.distance_to(cam_world)
			if dist > MAX_PICKUP_DIST:
				continue
			var screen_pos: Vector2 = canvas_xform * pickup.global_position
			if vp_rect.grow(-8.0).has_point(screen_pos):
				continue
			var marker: Vector2 = _clamp_to_edge(center, screen_pos, min_x, max_x, min_y, max_y)
			var col: Color = pickup.call("get_pickup_color") if pickup.has_method("get_pickup_color") else CREAM
			_draw_pickup_box(marker, col)


func _clamp_to_edge(center: Vector2, screen_pos: Vector2, min_x: float, max_x: float, min_y: float, max_y: float) -> Vector2:
	var delta: Vector2 = screen_pos - center
	if delta.length_squared() < 0.001:
		return Vector2(center.x, min_y)

	var t_vals: Array[float] = []
	if delta.x > 0.001:
		t_vals.append((max_x - center.x) / delta.x)
	elif delta.x < -0.001:
		t_vals.append((min_x - center.x) / delta.x)
	if delta.y > 0.001:
		t_vals.append((max_y - center.y) / delta.y)
	elif delta.y < -0.001:
		t_vals.append((min_y - center.y) / delta.y)

	var best_t: float = 1.0
	for t in t_vals:
		if t > 0.0 and t < best_t:
			best_t = t

	var pt: Vector2 = center + delta * best_t
	return Vector2(clampf(pt.x, min_x, max_x), clampf(pt.y, min_y, max_y))


func _draw_arrow(pos: Vector2, dir: Vector2, color: Color, dist: float) -> void:
	var urgency: float = clampf(1.0 - (dist - 320.0) / 700.0, 0.0, 1.0)
	if urgency > 0.65 and int(_pulse_time * 14.0) % 2 == 1:
		color = CREAM
	var sz: float = 12.0 + urgency * 4.0
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	var tip: Vector2 = pos + dir * sz
	var left: Vector2 = pos - dir * (sz * 0.68) + perp * (sz * 0.78)
	var right: Vector2 = pos - dir * (sz * 0.68) - perp * (sz * 0.78)
	var poly: PackedVector2Array = PackedVector2Array([tip, left, right])
	draw_colored_polygon(poly, color)
	poly.append(tip)
	draw_polyline(poly, INK, 3.0, false)
	draw_rect(Rect2(pos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), CREAM)


func _draw_pickup_box(pos: Vector2, color: Color) -> void:
	var blink: bool = int(_pulse_time * 8.0) % 2 == 0
	var rect: Rect2 = Rect2(pos - Vector2(8.0, 8.0), Vector2(16.0, 16.0))
	draw_rect(rect, color)
	draw_rect(rect, INK, false, 3.0)
	if blink:
		draw_rect(Rect2(pos - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), CREAM)
