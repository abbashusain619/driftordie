extends Node2D

@onready var sparks: CPUParticles2D = $Sparks

var _color: Color = Color(1.0, 0.55, 0.2, 1.0)
var _max_radius: float = 54.0
var _duration: float = 0.38
var _elapsed: float = 0.0
var _spark_angles: PackedFloat32Array = PackedFloat32Array()
var _spark_lengths: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var count: int = 10
	for i in count:
		var base_angle: float = (TAU / float(count)) * float(i)
		_spark_angles.append(base_angle + randf_range(-0.18, 0.18))
		_spark_lengths.append(randf_range(0.65, 1.15))
	_configure_particles()
	queue_redraw()


func setup(color: Color, max_radius: float = 54.0, duration: float = 0.38) -> void:
	_color = color
	_max_radius = maxf(max_radius, 12.0)
	_duration = maxf(duration, 0.12)
	if is_node_ready():
		_configure_particles()
	queue_redraw()


func _configure_particles() -> void:
	if sparks == null:
		return
	sparks.color = _color
	sparks.lifetime = _duration * 1.1
	sparks.initial_velocity_min = _max_radius * 2.2
	sparks.initial_velocity_max = _max_radius * 4.5
	sparks.one_shot = true
	sparks.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= _duration + 0.16:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
	var alpha: float = 1.0 - t
	var radius: float = _max_radius * ease_out

	# Expanding neon flash fill
	if t < 0.45:
		var core_alpha: float = (1.0 - t / 0.45) * 0.55
		draw_circle(Vector2.ZERO, radius * 0.65, Color(1.0, 1.0, 1.0, core_alpha))
		draw_circle(Vector2.ZERO, radius * 0.85, Color(_color.r, _color.g, _color.b, core_alpha * 0.65))

	# Outer expanding shockwave ring
	var ring_width: float = maxf(1.2, (1.0 - t) * 7.5)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(_color.r, _color.g, _color.b, alpha * 0.95), ring_width, true)
	draw_arc(Vector2.ZERO, radius * 0.72, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, alpha * 0.65), maxf(1.0, ring_width * 0.4), true)

	# Radial spark streaks
	for i in _spark_angles.size():
		var dir: Vector2 = Vector2.from_angle(_spark_angles[i])
		var outer: float = radius * (0.9 + _spark_lengths[i] * 0.48)
		var inner: float = maxf(0.0, outer - (1.0 - t) * _max_radius * 0.48)
		draw_line(dir * inner, dir * outer, Color(_color.r, _color.g, _color.b, alpha), maxf(1.0, (1.0 - t) * 2.8), true)
