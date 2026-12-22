extends Camera2D

const LOOK_AHEAD_FACTOR: float = 0.22
const MAX_LOOK_AHEAD: float = 110.0
const BOOST_LOOK_AHEAD: float = 150.0
const LOOK_AHEAD_SMOOTH: float = 5.0
const NORMAL_ZOOM: float = 0.86
const BOOST_ZOOM: float = 0.74
const ZOOM_SMOOTH: float = 4.5
const SHAKE_DECAY: float = 2.4
const MAX_SHAKE_OFFSET: float = 22.0

var _target_look: Vector2 = Vector2.ZERO
var _current_look: Vector2 = Vector2.ZERO
var _trauma: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	ignore_rotation = true
	zoom = Vector2(NORMAL_ZOOM, NORMAL_ZOOM)
	_shake_rng.randomize()
	GameEvents.camera_shake_requested.connect(_on_shake_requested)


func _physics_process(delta: float) -> void:
	var parent_body: CharacterBody2D = get_parent() as CharacterBody2D
	if parent_body != null and parent_body.get("is_attract_mode") == true:
		_current_look = Vector2.ZERO
		_target_look = Vector2.ZERO
		_trauma = 0.0
		zoom = Vector2(NORMAL_ZOOM, NORMAL_ZOOM)
		offset = -parent_body.global_position
		return
	var boosting: bool = false
	if parent_body != null and parent_body.get("is_active") == true:
		boosting = bool(parent_body.call("is_boosting"))
		var max_look: float = BOOST_LOOK_AHEAD if boosting else MAX_LOOK_AHEAD
		_target_look = (parent_body.velocity * LOOK_AHEAD_FACTOR).limit_length(max_look)
	else:
		_target_look = Vector2.ZERO

	var target_zoom: float = BOOST_ZOOM if boosting else NORMAL_ZOOM
	var zoom_alpha: float = 1.0 - exp(-ZOOM_SMOOTH * delta)
	var next_zoom: float = lerpf(zoom.x, target_zoom, zoom_alpha)
	zoom = Vector2(next_zoom, next_zoom)

	var alpha: float = 1.0 - exp(-LOOK_AHEAD_SMOOTH * delta)
	_current_look = _current_look.lerp(_target_look, alpha)

	var shake_offset: Vector2 = Vector2.ZERO
	if _trauma > 0.0:
		_trauma = maxf(_trauma - SHAKE_DECAY * delta, 0.0)
		if SaveManager.screen_shake_enabled:
			var amount: float = _trauma * _trauma
			shake_offset = Vector2(
				_shake_rng.randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET * amount,
				_shake_rng.randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET * amount
			)

	offset = _current_look + shake_offset


func reset_camera(world_pos: Vector2) -> void:
	_target_look = Vector2.ZERO
	_current_look = Vector2.ZERO
	_trauma = 0.0
	zoom = Vector2(NORMAL_ZOOM, NORMAL_ZOOM)
	offset = Vector2.ZERO
	global_position = world_pos
	reset_smoothing()


func snap_to_attract_origin(player_pos: Vector2) -> void:
	_target_look = Vector2.ZERO
	_current_look = Vector2.ZERO
	_trauma = 0.0
	zoom = Vector2(NORMAL_ZOOM, NORMAL_ZOOM)
	offset = -player_pos
	reset_smoothing()


func _on_shake_requested(intensity: float) -> void:
	if not SaveManager.screen_shake_enabled:
		return
	_trauma = clampf(_trauma + intensity, 0.0, 1.0)
