extends Node2D

const WARNING_DURATION: float = 0.65
const LASER_LENGTH: float = 2600.0

var obstacle_manager: Node2D = null
var _warning_timer: float = WARNING_DURATION
var _warning_active: bool = true
var _pattern: int = 0
var _last_blink_phase: int = -1


func _is_pos_clear(world_pos: Vector2) -> bool:
	if obstacle_manager == null:
		return true
	return bool(obstacle_manager.call("is_position_clear", world_pos, 52.0))


func _nudge_clear_backward(child: Node2D) -> void:
	for _step in 3:
		if _is_pos_clear(child.global_position):
			return
		child.global_position -= child.global_transform.x * 110.0


func _ready() -> void:
	var target: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if target == null:
		queue_free()
		return

	_pattern = randi() % 3
	var spawn_dist: float = _compute_offscreen_dist() + 140.0
	var index: int = 0

	match _pattern:
		0:
			# Pattern 0: The Chaotic Web (omnidirectional)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					var spawn_pos: Vector2 = target.global_position + Vector2.from_angle(randf() * TAU) * spawn_dist
					for _attempt in 8:
						var candidate: Vector2 = target.global_position + Vector2.from_angle(randf() * TAU) * spawn_dist
						if _is_pos_clear(candidate):
							spawn_pos = candidate
							break
					var aim_offset: Vector2 = Vector2(randf_range(-220.0, 220.0), randf_range(-220.0, 220.0))
					child.global_position = spawn_pos
					child.look_at(target.global_position + aim_offset)
					child.reset_physics_interpolation()
		1:
			# Pattern 1: The Parallel Wall
			look_at(target.global_position)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					child.position = Vector2(0.0, float(index - 2) * 110.0)
					child.rotation = 0.0
					_nudge_clear_backward(child)
					child.reset_physics_interpolation()
					index += 1
		2:
			# Pattern 2: The Shotgun Fan
			look_at(target.global_position)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					var ang: float = deg_to_rad(float(index - 2) * 14.0)
					child.position = Vector2.from_angle(ang) * 48.0
					child.rotation = ang
					_nudge_clear_backward(child)
					child.reset_physics_interpolation()
					index += 1

	AudioManager.play("warning")
	queue_redraw()


func _compute_offscreen_dist() -> float:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var cam: Camera2D = get_viewport().get_camera_2d()
	var zoom_val: float = cam.zoom.x if cam != null else 1.0
	return (vp_size / maxf(zoom_val, 0.01)).length() * 0.5


func _physics_process(delta: float) -> void:
	if _warning_active:
		_warning_timer -= delta
		var blink_phase: int = int((WARNING_DURATION - _warning_timer) * 16.0) % 2
		if blink_phase != _last_blink_phase:
			_last_blink_phase = blink_phase
			queue_redraw()
		if _warning_timer <= 0.0:
			_warning_active = false
			for child in get_children():
				if child.is_in_group("barrage_missile") and child.has_method("launch"):
					child.call("launch")
			queue_redraw()

	if get_child_count() == 0:
		queue_free()


func cancel_warning_in_radius(origin: Vector2, radius: float, cause: String = "emp") -> void:
	if not _warning_active:
		return
	var remaining: int = 0
	for child in get_children():
		if not child.is_in_group("barrage_missile") or not (child is BaseMissile):
			continue
		var missile: BaseMissile = child as BaseMissile
		if missile.is_destroyed or missile.is_dying:
			continue
		var start_p: Vector2 = missile.global_position
		var end_p: Vector2 = start_p + missile.global_transform.x * LASER_LENGTH
		var closest_pt: Vector2 = Geometry2D.get_closest_point_to_segment(origin, start_p, end_p)
		if closest_pt.distance_to(origin) <= radius:
			var emit_pos: Vector2 = start_p if start_p.distance_to(origin) <= radius else closest_pt
			GameEvents.missile_destroyed.emit(emit_pos, missile.missile_color, cause, missile.score_value)
			missile.call("_destroy_silently")
		else:
			remaining += 1
	if remaining == 0:
		_warning_active = false
		queue_redraw()


func _draw() -> void:
	if not _warning_active:
		return

	# Classic sharp blinking dashed red-and-cream arcade danger stripes
	var blink_phase: int = int((WARNING_DURATION - _warning_timer) * 16.0)
	if blink_phase % 2 == 1:
		return

	var ink_col: Color = Color(0.106, 0.078, 0.071, 0.72)
	var red_col: Color = Color(0.851, 0.220, 0.161, 0.92)
	var cream_col: Color = Color(0.961, 0.914, 0.800, 0.92)
	var dash_len: float = 28.0
	var step_len: float = 52.0

	for child in get_children():
		if child.is_in_group("barrage_missile"):
			var dir: Vector2 = child.global_transform.x
			var dist: float = 0.0
			var idx: int = 0
			while dist < LASER_LENGTH:
				var p0: Vector2 = to_local(child.global_position + dir * dist)
				var p1: Vector2 = to_local(child.global_position + dir * minf(dist + dash_len, LASER_LENGTH))
				draw_line(p0, p1, ink_col, 7.0, false)
				draw_line(p0, p1, red_col if idx % 2 == 0 else cream_col, 4.0, false)
				dist += step_len
				idx += 1
