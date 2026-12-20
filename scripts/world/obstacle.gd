extends StaticBody2D

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var radius: float = 38.0
var _sides: int = 6
var _rot_speed: float = 0.25
var _angle: float = 0.0
var _flash_timer: float = 0.0
var _flash_color: Color = Color(1.0, 0.5, 0.2, 1.0)


func _ready() -> void:
	_apply_shape()
	queue_redraw()


func setup(obs_radius: float, sides: int = 6, rot_speed: float = 0.25) -> void:
	radius = clampf(obs_radius, 20.0, 72.0)
	_sides = sides if sides >= 6 else 6
	_rot_speed = rot_speed
	_angle = randf() * TAU
	if is_node_ready():
		_apply_shape()
	queue_redraw()


func _apply_shape() -> void:
	if collision_shape == null:
		return
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	collision_shape.shape = circle


func flash_hit(hit_color: Color) -> void:
	_flash_color = hit_color
	_flash_timer = 0.24
	queue_redraw()


func _physics_process(delta: float) -> void:
	_angle += _rot_speed * delta
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var outer: PackedVector2Array = PackedVector2Array()
	var inner: PackedVector2Array = PackedVector2Array()
	for i in _sides + 1:
		var ang: float = _angle + (TAU / float(_sides)) * float(i)
		var dir: Vector2 = Vector2.from_angle(ang)
		outer.append(dir * radius)
		inner.append(dir * (radius * 0.58))

	var base_fill: Color = Color(0.11, 0.04, 0.06, 0.96)
	var rim_col: Color = Color(1.0, 0.28, 0.20, 0.95)
	var glow_col: Color = Color(1.0, 0.25, 0.15, 0.18)

	if _flash_timer > 0.0:
		var f: float = _flash_timer / 0.24
		base_fill = base_fill.lerp(_flash_color, f * 0.6)
		rim_col = rim_col.lerp(Color.WHITE, f * 0.85)
		glow_col = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.42 * f)

	draw_circle(Vector2.ZERO, radius * 1.24, glow_col)
	draw_colored_polygon(outer, base_fill)
	draw_polyline(outer, rim_col, 3.0, true)
	draw_polyline(inner, Color(rim_col.r, rim_col.g, rim_col.b, 0.58), 1.8, true)

	# Radial hazard spokes
	for i in _sides:
		draw_line(inner[i], outer[i], Color(rim_col.r, rim_col.g, rim_col.b, 0.35), 1.4, true)

	# Center hazard beacon
	draw_circle(Vector2.ZERO, radius * 0.18, Color(rim_col.r, rim_col.g, rim_col.b, 0.72))
