extends Node2D

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)
const ORANGE: Color = Color(0.910, 0.416, 0.090, 1.0)

var _origin: Vector2 = Vector2.ZERO
var _max_radius: float = 780.0
var _duration: float = 0.50
var _elapsed: float = 0.0
var _current_radius: float = 0.0
var _cause: String = "emp"


func setup(origin: Vector2, max_radius: float = 780.0, duration: float = 0.50, cause: String = "emp") -> void:
	_origin = origin
	global_position = origin
	_max_radius = maxf(max_radius, 100.0)
	_duration = maxf(duration, 0.2)
	_cause = cause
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
			if not is_instance_valid(node):
				continue
			if group_name == "missile" and node.has_method("cancel_warning_in_radius"):
				node.call("cancel_warning_in_radius", _origin, _current_radius, _cause)
			elif node is BaseMissile:
				var missile: BaseMissile = node as BaseMissile
				if not missile.launched or missile.is_destroyed or missile.is_dying:
					continue
				if missile.global_position.distance_to(_origin) <= _current_radius:
					missile.detonate_by_emp(_cause)


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var alpha: float = 1.0 if t < 0.7 else (1.0 - (t - 0.7) / 0.3)

	# Solid chunky double arcade blast ring (ink -> gold/orange -> cream)
	draw_arc(Vector2.ZERO, _current_radius, 0.0, TAU, 48, Color(INK.r, INK.g, INK.b, alpha * 0.9), 18.0, false)
	draw_arc(Vector2.ZERO, _current_radius, 0.0, TAU, 48, Color(GOLD.r, GOLD.g, GOLD.b, alpha), 12.0, false)
	draw_arc(Vector2.ZERO, _current_radius, 0.0, TAU, 48, Color(CREAM.r, CREAM.g, CREAM.b, alpha), 4.0, false)
	var inner_r: float = maxf(0.0, _current_radius - 30.0)
	if inner_r > 8.0:
		draw_arc(Vector2.ZERO, inner_r, 0.0, TAU, 40, Color(ORANGE.r, ORANGE.g, ORANGE.b, alpha * 0.9), 6.0, false)
