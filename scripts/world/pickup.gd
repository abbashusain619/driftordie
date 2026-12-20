extends Area2D

enum Type { SHIELD, EMP, BOOST }

const EMP_RADIUS: float = 780.0
const BOOST_DURATION: float = 4.2

var pickup_type: Type = Type.SHIELD
var age: float = 0.0

var _collected: bool = false
var _pulse_time: float = 0.0


func _ready() -> void:
	_pulse_time = randf() * TAU
	queue_redraw()


func setup(type_val: Type) -> void:
	pickup_type = type_val
	queue_redraw()


func get_pickup_color() -> Color:
	match pickup_type:
		Type.SHIELD:
			return Color(0.16, 0.94, 1.0, 1.0)
		Type.EMP:
			return Color(0.76, 0.42, 1.0, 1.0)
		Type.BOOST:
			return Color(1.0, 0.84, 0.2, 1.0)
	return Color.WHITE


func _physics_process(delta: float) -> void:
	age += delta
	_pulse_time += delta
	var bob: float = 1.0 + sin(_pulse_time * 5.0) * 0.09
	scale = Vector2(bob, bob)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)

	var col: Color = get_pickup_color()
	var label_text: String = ""

	match pickup_type:
		Type.SHIELD:
			var granted: bool = false
			if body.has_method("grant_shield"):
				granted = bool(body.call("grant_shield"))
			label_text = "SHIELD" if granted else "SHIELD +250"
		Type.EMP:
			GameEvents.emp_triggered.emit(global_position, EMP_RADIUS)
			label_text = "EMP PULSE"
		Type.BOOST:
			if body.has_method("grant_boost"):
				body.call("grant_boost", BOOST_DURATION)
			label_text = "BOOST x2"

	GameEvents.pickup_collected.emit(global_position, int(pickup_type), label_text, col)
	queue_free()


func _draw() -> void:
	var col: Color = get_pickup_color()
	var aura_alpha: float = 0.20 + 0.10 * sin(_pulse_time * 6.0)
	draw_circle(Vector2.ZERO, 28.0, Color(col.r, col.g, col.b, aura_alpha))
	draw_circle(Vector2.ZERO, 21.0, Color(0.04, 0.06, 0.14, 0.92))
	draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 28, col, 2.6, true)

	match pickup_type:
		Type.SHIELD:
			var hex: PackedVector2Array = PackedVector2Array()
			for i in 7:
				hex.append(Vector2.from_angle((TAU / 6.0) * float(i) - PI * 0.5) * 11.5)
			draw_polyline(hex, col, 2.4, true)
			draw_circle(Vector2.ZERO, 4.0, Color(1.0, 1.0, 1.0, 0.9))
		Type.EMP:
			var bolt: PackedVector2Array = PackedVector2Array([
				Vector2(2.0, -11.0),
				Vector2(-6.5, 1.0),
				Vector2(0.0, 1.0),
				Vector2(-2.5, 11.0),
				Vector2(6.5, -1.5),
				Vector2(0.0, -1.5),
			])
			draw_colored_polygon(bolt, col)
		Type.BOOST:
			var left_chev: PackedVector2Array = PackedVector2Array([
				Vector2(-8.0, 6.0),
				Vector2(0.0, -4.0),
				Vector2(8.0, 6.0),
			])
			var top_chev: PackedVector2Array = PackedVector2Array([
				Vector2(-8.0, -1.0),
				Vector2(0.0, -11.0),
				Vector2(8.0, -1.0),
			])
			draw_polyline(left_chev, col, 2.6, true)
			draw_polyline(top_chev, Color(1.0, 0.96, 0.72, 0.95), 2.6, true)
