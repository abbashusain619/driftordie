extends Node2D

@onready var sparks: CPUParticles2D = $Sparks

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(1.000, 0.969, 0.839, 1.0)
const GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)
const ORANGE: Color = Color(0.910, 0.416, 0.090, 1.0)
const RED: Color = Color(0.722, 0.161, 0.118, 1.0)
const SMOKE: Color = Color(0.361, 0.314, 0.282, 1.0)

var _max_radius: float = 54.0
var _duration: float = 0.42
var _elapsed: float = 0.0
var _puff_offsets: Array[Vector2] = []
var _puff_scales: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var count: int = 6
	for i in count:
		var ang: float = (TAU / float(count)) * float(i) + randf_range(-0.35, 0.35)
		_puff_offsets.append(Vector2.from_angle(ang) * randf_range(0.28, 0.56))
		_puff_scales.append(randf_range(0.38, 0.58))
	_configure_particles()
	queue_redraw()


func setup(_color: Color, max_radius: float = 54.0, duration: float = 0.42) -> void:
	_max_radius = maxf(max_radius, 18.0)
	_duration = maxf(duration, 0.18)
	if is_node_ready():
		_configure_particles()
	queue_redraw()


func _configure_particles() -> void:
	if sparks == null:
		return
	sparks.color = ORANGE
	sparks.lifetime = _duration * 0.95
	sparks.initial_velocity_min = _max_radius * 2.0
	sparks.initial_velocity_max = _max_radius * 4.2
	sparks.scale_amount_min = 3.0
	sparks.scale_amount_max = 6.0
	sparks.one_shot = true
	sparks.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= _duration + 0.14:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var expand: float = 1.0 - pow(1.0 - t, 2.2)

	# Classic stepped color progression: cream -> gold -> orange -> red -> dark smoke
	var fill_col: Color = CREAM
	if t > 0.72:
		fill_col = SMOKE
	elif t > 0.50:
		fill_col = RED
	elif t > 0.28:
		fill_col = ORANGE
	elif t > 0.12:
		fill_col = GOLD

	var alpha: float = 1.0 if t < 0.75 else (1.0 - (t - 0.75) / 0.25)
	fill_col.a = alpha
	var rim_col: Color = Color(INK.r, INK.g, INK.b, alpha)

	var core_r: float = _max_radius * (0.45 + 0.35 * expand) * (1.0 - maxf(0.0, t - 0.65) * 0.9)

	# Outer ink outlines drawn first so puffs merge into one chunky comic/arcade cloud
	draw_circle(Vector2.ZERO, core_r + 3.0, rim_col)
	for i in _puff_offsets.size():
		var p: Vector2 = _puff_offsets[i] * (_max_radius * expand)
		var pr: float = _max_radius * _puff_scales[i] * (0.55 + 0.45 * expand) * (1.0 - maxf(0.0, t - 0.65) * 0.85)
		draw_circle(p, pr + 3.0, rim_col)

	draw_circle(Vector2.ZERO, core_r, fill_col)
	for i in _puff_offsets.size():
		var p: Vector2 = _puff_offsets[i] * (_max_radius * expand)
		var pr: float = _max_radius * _puff_scales[i] * (0.55 + 0.45 * expand) * (1.0 - maxf(0.0, t - 0.65) * 0.85)
		draw_circle(p, pr, fill_col)

	# Hot center highlight square during opening frames
	if t < 0.35:
		var sq: float = _max_radius * (0.38 - t * 0.6)
		draw_rect(Rect2(-sq, -sq, sq * 2.0, sq * 2.0), CREAM)
