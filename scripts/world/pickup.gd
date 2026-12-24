extends Area2D

enum Type { SHIELD, EMP, BOOST }

const EMP_RADIUS: float = 780.0
const BOOST_DURATION: float = 4.2
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

var pickup_type: Type = Type.SHIELD
var age: float = 0.0

var _collected: bool = false
var _pulse_time: float = 0.0
var _last_bob_y: float = -999.0
var _last_blink: int = -1


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pulse_time = randf() * TAU
	queue_redraw()


func setup(type_val: Type) -> void:
	pickup_type = type_val
	_last_bob_y = -999.0
	_last_blink = -1
	queue_redraw()


func get_pickup_color() -> Color:
	match pickup_type:
		Type.SHIELD:
			return Color(0.184, 0.431, 0.651, 1.0)
		Type.EMP:
			return Color(0.949, 0.788, 0.161, 1.0)
		Type.BOOST:
			return Color(0.851, 0.220, 0.161, 1.0)
	return CREAM


func _physics_process(delta: float) -> void:
	age += delta
	_pulse_time += delta
	var bob_y: float = round(sin(_pulse_time * 6.0) * 3.0)
	var blink: int = int(_pulse_time * 6.0) % 2
	if bob_y != _last_bob_y or blink != _last_blink:
		_last_bob_y = bob_y
		_last_blink = blink
		queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player") or not bool(body.get("is_active")):
		return
	_collected = true
	set_deferred("monitoring", false)

	var col: Color = get_pickup_color()
	var label_text: String = ""
	var bonus_points: int = 0

	match pickup_type:
		Type.SHIELD:
			var granted: bool = false
			if body.has_method("grant_shield"):
				granted = bool(body.call("grant_shield"))
			if granted:
				label_text = "SHIELD"
			else:
				label_text = "SHIELD +250"
				bonus_points = 250
		Type.EMP:
			GameEvents.emp_triggered.emit(global_position, EMP_RADIUS)
			label_text = "ZAP BOMB!"
		Type.BOOST:
			if body.has_method("grant_boost"):
				body.call("grant_boost", BOOST_DURATION)
			label_text = "TURBO x2!"

	GameEvents.pickup_collected.emit(global_position, int(pickup_type), label_text, col, bonus_points)
	queue_free()


func _draw() -> void:
	var bob_y: float = round(sin(_pulse_time * 6.0) * 3.0)
	var tex: ImageTexture = PixelSprites.get_pickup_sprite(int(pickup_type))
	var draw_size: Vector2 = Vector2(tex.get_width(), tex.get_height()) * 2.6
	var half: Vector2 = draw_size * 0.5

	# Grounded dark-ink elliptical shadow
	draw_rect(Rect2(-16.0, 14.0, 32.0, 8.0), Color(INK.r, INK.g, INK.b, 0.36))

	# Blinking crisp cream arcade corner brackets
	if int(_pulse_time * 6.0) % 2 == 0:
		var c: float = 22.0
		var ln: float = 8.0
		draw_line(Vector2(-c, -c + bob_y), Vector2(-c + ln, -c + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(-c, -c + bob_y), Vector2(-c, -c + ln + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(c, -c + bob_y), Vector2(c - ln, -c + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(c, -c + bob_y), Vector2(c, -c + ln + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(-c, c + bob_y), Vector2(-c + ln, c + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(-c, c + bob_y), Vector2(-c, c - ln + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(c, c + bob_y), Vector2(c - ln, c + bob_y), CREAM, 3.0, false)
		draw_line(Vector2(c, c + bob_y), Vector2(c, c - ln + bob_y), CREAM, 3.0, false)

	draw_texture_rect(tex, Rect2(-half + Vector2(0.0, bob_y), draw_size), false, Color.WHITE)
