extends Node2D

var _origin: Vector2 = Vector2.ZERO
var _max_radius: float = 780.0
var _duration: float = 0.50
var _elapsed: float = 0.0
var _current_radius: float = 0.0


func setup(origin: Vector2, max_radius: float = 780.0, duration: float = 0.50) -> void:
	_origin = origin
	global_position = origin
	_max_radius = maxf(max_radius, 100.0)
	_duration = maxf(duration, 0.2)
	_elapsed = 0.0
	_current_radius = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var ease_out: float = 1.0 - pow(1.0 - t, 2.2)
	_current_radius = _max_radius * ease_out

	_sweep_missiles()
	queue_redraw()

	if t >= 1.0:
		queue_free()


func _sweep_missiles() -> void:
	var groups: Array[String] = ["missile", "mini_missile", "barrage_missile"]
	for group_name in groups:
		var nodes: Array[Node] = get_tree().get_nodes_in_group(group_name)
		for node in nodes:
			if node is BaseMissile and is_instance_valid(node):
				var missile: BaseMissile = node as BaseMissile
				if missile.global_position.distance_to(_origin) <= _current_radius:
					missile.detonate_by_emp()


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var alpha: float = 1.0 - t
	var outer_col: Color = Color(0.68, 0.36, 1.0, alpha * 0.92)
	var inner_col: Color = Color(0.18, 0.96, 1.0, alpha * 0.85)
	var fill_col: Color = Color(0.45, 0.28, 1.0, alpha * 0.14)

	draw_circle(Vector2.ZERO, _current_radius, fill_col)
	draw_arc(Vector2.ZERO, _current_radius, 0.0, TAU, 72, outer_col, maxf(2.0, (1.0 - t) * 14.0), true)
	draw_arc(Vector2.ZERO, maxf(0.0, _current_radius - 26.0), 0.0, TAU, 64, inner_col, maxf(1.5, (1.0 - t) * 6.0), true)
