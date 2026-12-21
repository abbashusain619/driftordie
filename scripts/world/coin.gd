extends Area2D

const COIN_SCALE: float = 2.4
const MAGNET_RADIUS: float = 105.0
const MAGNET_SPEED: float = 480.0
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)

var value: int = 1
var age: float = 0.0
var magnet_target: Node2D = null

var _pop_vel: Vector2 = Vector2.ZERO
var _collected: bool = false
var _spin_time: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spin_time = randf() * 2.0
	queue_redraw()


func setup(p_value: int = 1, p_pop_vel: Vector2 = Vector2.ZERO, p_magnet_target: Node2D = null) -> void:
	value = maxi(p_value, 1)
	_pop_vel = p_pop_vel
	magnet_target = p_magnet_target
	queue_redraw()


func _physics_process(delta: float) -> void:
	age += delta
	_spin_time += delta
	if _pop_vel.length_squared() > 4.0:
		global_position += _pop_vel * delta
		_pop_vel *= exp(-7.5 * delta)
	else:
		_pop_vel = Vector2.ZERO

	if not _collected and magnet_target != null and is_instance_valid(magnet_target) and bool(magnet_target.get("is_active")):
		var to_player: Vector2 = magnet_target.global_position - global_position
		var dist: float = to_player.length()
		if dist > 0.01 and dist <= MAGNET_RADIUS:
			var pull_ratio: float = clampf(1.0 - (dist / MAGNET_RADIUS) * 0.45, 0.55, 1.0)
			global_position += (to_player / dist) * minf(MAGNET_SPEED * pull_ratio * delta, dist)

	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player") or not bool(body.get("is_active")):
		return
	_collected = true
	set_deferred("monitoring", false)
	GameEvents.coin_collected.emit(global_position, value)
	queue_free()


func _draw() -> void:
	var frame: int = int(_spin_time * 10.0) % 4
	var bob_y: float = round(sin(_spin_time * 7.0) * 2.0)
	var tex: ImageTexture = PixelSprites.get_coin_frame(frame)
	var draw_size: Vector2 = Vector2(tex.get_width(), tex.get_height()) * COIN_SCALE
	var half: Vector2 = draw_size * 0.5

	draw_rect(Rect2(-9.0, 11.0, 18.0, 5.0), Color(INK.r, INK.g, INK.b, 0.36))
	draw_texture_rect(tex, Rect2(-half + Vector2(0.0, bob_y), draw_size), false, Color.WHITE)
