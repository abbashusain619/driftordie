extends Node2D

const WARNING_DURATION: float = 0.65
const LASER_LENGTH: float = 2600.0

var _warning_timer: float = WARNING_DURATION
var _warning_active: bool = true
var _pattern: int = 0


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
					var random_angle: float = randf() * TAU
					var spawn_pos: Vector2 = target.global_position + Vector2.from_angle(random_angle) * spawn_dist
					var aim_offset: Vector2 = Vector2(randf_range(-220.0, 220.0), randf_range(-220.0, 220.0))
					child.global_position = spawn_pos
					child.look_at(target.global_position + aim_offset)
		1:
			# Pattern 1: The Parallel Wall
			look_at(target.global_position)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					child.position = Vector2(0.0, float(index - 2) * 110.0)
					child.rotation = 0.0
					index += 1
		2:
			# Pattern 2: The Shotgun Fan
			look_at(target.global_position)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					var ang: float = deg_to_rad(float(index - 2) * 14.0)
					child.position = Vector2.from_angle(ang) * 48.0
					child.rotation = ang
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
		queue_redraw()
		if _warning_timer <= 0.0:
			_warning_active = false
			for child in get_children():
				if child.is_in_group("barrage_missile") and child.has_method("launch"):
					child.call("launch")
			queue_redraw()

	if get_child_count() == 0:
		queue_free()


func _draw() -> void:
	if not _warning_active:
		return

	var pulse: float = 0.5 + 0.5 * sin((WARNING_DURATION - _warning_timer) * 32.0)
	var line_col: Color = Color(1.0, 0.16, 0.52, 0.35 + pulse * 0.55)
	var core_col: Color = Color(1.0, 0.85, 0.92, 0.25 + pulse * 0.45)

	for child in get_children():
		if child.is_in_group("barrage_missile"):
			var start_local: Vector2 = to_local(child.global_position)
			var end_world: Vector2 = child.global_position + child.global_transform.x * LASER_LENGTH
			var end_local: Vector2 = to_local(end_world)
			draw_line(start_local, end_local, line_col, 3.2, true)
			draw_line(start_local, end_local, core_col, 1.2, true)
