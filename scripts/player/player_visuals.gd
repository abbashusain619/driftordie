extends Node2D

const CAR_SCALE: float = 1.5
const SHADOW_WORLD_OFFSET: Vector2 = Vector2(4.0, 5.0)
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)
const ORANGE: Color = Color(0.910, 0.416, 0.090, 1.0)
const BLUE: Color = Color(0.184, 0.431, 0.647, 1.0)

var _car_id: String = CarCatalog.DEFAULT_CAR_ID
var _cached_tex: ImageTexture = null
var _is_active: bool = false
var _has_shield: bool = false
var _boost_timer: float = 0.0
var _boost_ratio: float = 0.0
var _invuln_timer: float = 0.0
var _pulse_time: float = 0.0
var _last_drawn_rot: float = 999.0
var _last_active: bool = false
var _last_shield: bool = false
var _last_boosting: bool = false
var _last_flicker: int = -1
var _last_lit: int = -1
var _last_invuln_blink: int = -1


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cached_tex = CarCatalog.get_sprite(_car_id)


func set_car_id(car_id: String) -> void:
	_car_id = car_id
	_cached_tex = CarCatalog.get_sprite(_car_id)
	queue_redraw()


func update_state(
	is_active: bool,
	has_shield: bool,
	boost_timer: float,
	boost_ratio: float,
	invuln_timer: float,
	pulse_time: float
) -> void:
	_is_active = is_active
	_has_shield = has_shield
	_boost_timer = boost_timer
	_boost_ratio = boost_ratio
	_invuln_timer = invuln_timer
	_pulse_time = pulse_time

	var parent_node: Node2D = get_parent() as Node2D
	var parent_rot: float = parent_node.rotation if parent_node != null else 0.0
	var boosting: bool = boost_timer > 0.0
	var flicker: int = int(pulse_time * 24.0) % 3 if (boosting and is_active) else -1
	var lit: int = int(ceil(boost_ratio * 8.0)) if boosting else -1
	var invuln_blink: int = (int(invuln_timer * 14.0) % 2) if invuln_timer > 0.0 else -1

	var dirty: bool = has_shield
	if not dirty:
		dirty = (
			is_active != _last_active
			or has_shield != _last_shield
			or boosting != _last_boosting
			or flicker != _last_flicker
			or lit != _last_lit
			or invuln_blink != _last_invuln_blink
			or absf(parent_rot - _last_drawn_rot) > 0.015
		)
	if dirty:
		_last_active = is_active
		_last_shield = has_shield
		_last_boosting = boosting
		_last_flicker = flicker
		_last_lit = lit
		_last_invuln_blink = invuln_blink
		_last_drawn_rot = parent_rot
		queue_redraw()


func _draw() -> void:
	var blink_alpha: float = 1.0
	if _invuln_timer > 0.0:
		blink_alpha = 0.40 if int(_invuln_timer * 14.0) % 2 == 0 else 1.0

	if _cached_tex == null:
		_cached_tex = CarCatalog.get_sprite(_car_id)
	var tex: ImageTexture = _cached_tex
	var draw_size: Vector2 = Vector2(tex.get_width(), tex.get_height()) * CAR_SCALE
	var half: Vector2 = draw_size * 0.5
	var parent_node: Node2D = get_parent() as Node2D
	var parent_rot: float = parent_node.rotation if parent_node != null else 0.0

	# Grounded hard world-space drop shadow
	var shadow_off: Vector2 = SHADOW_WORLD_OFFSET.rotated(-parent_rot)
	draw_texture_rect(tex, Rect2(-half + shadow_off, draw_size), false, Color(0.106, 0.078, 0.060, 0.40 * blink_alpha))

	# Chunky stepped pixel exhaust flame during boost
	if _boost_timer > 0.0 and _is_active:
		var flicker: int = int(_pulse_time * 24.0) % 3
		var flame_len: float = 14.0 + float(flicker) * 5.0
		draw_rect(Rect2(-half.x - flame_len - 2.0, -7.0, flame_len + 4.0, 14.0), Color(INK.r, INK.g, INK.b, blink_alpha))
		draw_rect(Rect2(-half.x - flame_len, -5.0, flame_len, 10.0), Color(ORANGE.r, ORANGE.g, ORANGE.b, blink_alpha))
		draw_rect(Rect2(-half.x - flame_len * 0.65, -3.0, flame_len * 0.65, 6.0), Color(GOLD.r, GOLD.g, GOLD.b, blink_alpha))
		draw_rect(Rect2(-half.x - flame_len * 0.35, -2.0, flame_len * 0.35, 4.0), Color(CREAM.r, CREAM.g, CREAM.b, blink_alpha))

	# Handcrafted pixel-art rally coupe
	draw_texture_rect(tex, Rect2(-half, draw_size), false, Color(1.0, 1.0, 1.0, blink_alpha))

	# Segmented gold boost meter blocks around car
	if _boost_timer > 0.0:
		var segs: int = 8
		var lit: int = int(ceil(_boost_ratio * float(segs)))
		for i in lit:
			var a0: float = -PI * 0.5 + (TAU / float(segs)) * float(i) + 0.08
			var a1: float = a0 + (TAU / float(segs)) - 0.16
			draw_arc(Vector2.ZERO, 29.0, a0, a1, 4, Color(INK.r, INK.g, INK.b, 0.9), 5.0, false)
			draw_arc(Vector2.ZERO, 29.0, a0, a1, 4, GOLD, 2.5, false)

	# Chunky rotating arcade shield brackets
	if _has_shield:
		var spin: float = _pulse_time * 2.2
		var r: float = 32.0
		for i in 4:
			var a0: float = spin + float(i) * PI * 0.5 - 0.42
			var a1: float = a0 + 0.84
			draw_arc(Vector2.ZERO, r, a0, a1, 6, INK, 6.0, false)
			draw_arc(Vector2.ZERO, r, a0, a1, 6, BLUE, 3.5, false)
			draw_arc(Vector2.ZERO, r, a0 + 0.18, a1 - 0.18, 3, CREAM, 1.5, false)
