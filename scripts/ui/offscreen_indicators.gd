extends Control

const EDGE_PAD_X: float = 28.0
const EDGE_PAD_TOP: float = 104.0
const EDGE_PAD_BOTTOM: float = 34.0
const MAX_PICKUP_DIST: float = 1500.0

var _pulse_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_pulse_time += delta
	queue_redraw()


func _draw() -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return

	var canvas_xform: Transform2D = get_viewport().get_canvas_transform()
	var vp_rect: Rect2 = Rect2(Vector2.ZERO, size)
	var min_x: float = EDGE_PAD_X
	var max_x: float = maxf(min_x + 10.0, size.x - EDGE_PAD_X)
	var min_y: float = EDGE_PAD_TOP
	var max_y: float = maxf(min_y + 10.0, size.y - EDGE_PAD_BOTTOM)
	var center: Vector2 = size * 0.5
	var cam_world: Vector2 = cam.get_screen_center_position()

	# Off-screen missile chevrons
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
				_draw_chevron(marker, dir, missile.missile_color, dist)

	# Off-screen pickup diamonds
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
			var col: Color = pickup.call("get_pickup_color") if pickup.has_method("get_pickup_color") else Color.CYAN
			_draw_diamond(marker, col)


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


func _draw_chevron(pos: Vector2, dir: Vector2, color: Color, dist: float) -> void:
	var urgency: float = clampf(1.0 - (dist - 320.0) / 700.0, 0.0, 1.0)
	var pulse: float = 1.0 + sin(_pulse_time * (6.0 + urgency * 10.0)) * (0.08 + urgency * 0.14)
	var sz: float = (11.0 + urgency * 5.0) * pulse
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	var tip: Vector2 = pos + dir * sz
	var left: Vector2 = pos - dir * (sz * 0.6) + perp * (sz * 0.72)
	var right: Vector2 = pos - dir * (sz * 0.6) - perp * (sz * 0.72)
	var back: Vector2 = pos - dir * (sz * 0.22)

	var poly: PackedVector2Array = PackedVector2Array([tip, left, back, right])
	draw_colored_polygon(poly, Color(color.r, color.g, color.b, 0.88))
	poly.append(tip)
	draw_polyline(poly, Color(1.0, 1.0, 1.0, 0.75 + urgency * 0.25), 1.6, true)


func _draw_diamond(pos: Vector2, color: Color) -> void:
	var pulse: float = 1.0 + sin(_pulse_time * 5.0) * 0.1
	var r: float = 9.0 * pulse
	var poly: PackedVector2Array = PackedVector2Array([
		pos + Vector2(0.0, -r),
		pos + Vector2(r, 0.0),
		pos + Vector2(0.0, r),
		pos + Vector2(-r, 0.0),
	])
	draw_colored_polygon(poly, Color(color.r, color.g, color.b, 0.28))
	poly.append(poly[0])
	draw_polyline(poly, Color(color.r, color.g, color.b, 0.92), 2.0, true)
