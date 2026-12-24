extends CharacterBody2D

const DriftTrailScript: GDScript = preload("res://scripts/effects/drift_trail.gd")
const BOOST_STEERING_MULT: float = 1.25
const SKID_LATERAL_THRESHOLD: float = 65.0
const SHIELD_SHOCKWAVE_RADIUS: float = 170.0
const REVIVE_CLEAR_RADIUS: float = 650.0
const ATTRACT_SPEED: float = 335.0
const ATTRACT_RADIUS: float = 120.0
const ATTRACT_ACCEL: float = 900.0
const ATTRACT_STEER: float = 3.8
const ATTRACT_GRIP: float = 4.2
@onready var visuals: Node2D = $Visuals
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var left_skid_particles: CPUParticles2D = $LeftSkid
@onready var right_skid_particles: CPUParticles2D = $RightSkid
@onready var game_camera: Camera2D = $Camera2D
var effects_under_layer: Node2D = null
var obstacle_manager: Node2D = null
var touch_steer_input: float = 0.0
var analog_vector: Vector2 = Vector2.ZERO
var is_active: bool = false
var is_attract_mode: bool = false
var has_shield: bool = false
var boost_timer: float = 0.0
var invuln_timer: float = 0.0
var _pulse_time: float = 0.0
var _left_trail: Line2D = null
var _right_trail: Line2D = null
var _is_skidding: bool = false
var _boost_duration: float = 4.2
var _accel: float = 900.0
var _base_max_speed: float = 400.0
var _boost_max_speed: float = 540.0
var _base_steer_speed: float = 3.8
var _base_grip: float = 4.2
var _boost_grip: float = 5.6
var _starts_with_shield: bool = false
var _trail_color: Color = Color(0.290, 0.216, 0.157, 0.58)
var _boost_trail_color: Color = Color(0.478, 0.231, 0.118, 0.62)
func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	left_skid_particles.emitting = false
	right_skid_particles.emitting = false
	apply_car_config(SaveManager.selected_car)
	apply_arena_theme(SaveManager.selected_arena)
func apply_arena_theme(arena_id: String) -> void:
	var cfg: Dictionary = ArenaCatalog.get_arena(arena_id)
	_trail_color = cfg["trail_color"]
	_boost_trail_color = cfg["boost_trail_color"]
	if left_skid_particles != null: left_skid_particles.color = cfg["dust_color"]
	if right_skid_particles != null: right_skid_particles.color = cfg["dust_color"]
	_detach_trails()
func apply_car_config(car_id: String) -> void:
	var cfg: Dictionary = CarCatalog.get_car(car_id)
	_accel = float(cfg["accel"])
	_base_max_speed = float(cfg["max_speed"])
	_boost_max_speed = float(cfg["boost_speed"])
	_base_steer_speed = float(cfg["steer"])
	_base_grip = float(cfg["grip"])
	_boost_grip = float(cfg["boost_grip"])
	_starts_with_shield = bool(cfg["starts_with_shield"])
	if visuals != null and visuals.has_method("set_car_id"):
		visuals.call("set_car_id", str(cfg["id"]))
	_sync_visuals()
func _physics_process(delta: float) -> void:
	_pulse_time += delta
	if is_attract_mode:
		_step_attract_drift(delta)
		return
	if not is_active:
		velocity = Vector2.ZERO
		left_skid_particles.emitting = false
		right_skid_particles.emitting = false
		_detach_trails()
		_sync_visuals()
		return
	boost_timer = maxf(boost_timer - delta, 0.0)
	invuln_timer = maxf(invuln_timer - delta, 0.0)
	var boosting: bool = boost_timer > 0.0
	var max_spd: float = _boost_max_speed if boosting else _base_max_speed
	var steer_spd: float = _base_steer_speed * (BOOST_STEERING_MULT if boosting else 1.0)
	var grip: float = _boost_grip if boosting else _base_grip
	var lat: float = _step_drift_physics(delta, _compute_turn_input(), max_spd, _accel, steer_spd, grip)
	if get_slide_collision_count() > 0:
		handle_hazard_hit("OBSTACLE", get_slide_collision(0).get_normal())
		if not is_active:
			return
	_update_drift_effects(absf(lat) > SKID_LATERAL_THRESHOLD)
	_sync_visuals()
func _step_drift_physics(delta: float, turn: float, max_spd: float, accel: float, steer_spd: float, grip: float) -> float:
	rotation += turn * steer_spd * delta
	var forward: Vector2 = transform.x
	var right: Vector2 = transform.y
	var forward_speed: float = minf(maxf(velocity.dot(forward), 0.0) + accel * delta, max_spd)
	var lateral_speed: float = velocity.dot(right) * exp(-grip * delta)
	velocity = (forward * forward_speed + right * lateral_speed).limit_length(max_spd)
	move_and_slide()
	return lateral_speed
func _sync_visuals() -> void:
	if visuals != null and visuals.has_method("update_state"):
		visuals.call("update_state", is_active, has_shield, boost_timer, get_boost_ratio(), invuln_timer, _pulse_time)
func _compute_turn_input() -> float:
	var key_turn: float = Input.get_axis("steer_left", "steer_right")
	if absf(key_turn) > 0.01:
		return clampf(key_turn, -1.0, 1.0)
	if SaveManager.control_mode == SaveManager.CONTROL_ANALOG_STICK:
		if analog_vector.length() > 0.15:
			return clampf(wrapf(analog_vector.angle() - rotation, -PI, PI) / 0.6, -1.0, 1.0)
		return 0.0
	return clampf(touch_steer_input, -1.0, 1.0)
func _update_drift_effects(should_skid: bool) -> void:
	left_skid_particles.emitting = should_skid
	right_skid_particles.emitting = should_skid
	AudioManager.set_skid_active(is_active and should_skid, boost_timer > 0.0)
	if should_skid and effects_under_layer != null:
		if not _is_skidding or _left_trail == null or _right_trail == null:
			_start_trails()
		if _left_trail != null and _right_trail != null:
			_left_trail.append_world_point(to_global(Vector2(-15.0, -7.5)))
			_right_trail.append_world_point(to_global(Vector2(-15.0, 7.5)))
	elif _is_skidding:
		_detach_trails()
	_is_skidding = should_skid
func _start_trails() -> void:
	_detach_trails()
	if effects_under_layer == null:
		return
	_left_trail = DriftTrailScript.new() as Line2D
	_right_trail = DriftTrailScript.new() as Line2D
	var trail_col: Color = _boost_trail_color if boost_timer > 0.0 else _trail_color
	_left_trail.call("setup", trail_col)
	_right_trail.call("setup", trail_col)
	effects_under_layer.add_child(_left_trail)
	effects_under_layer.add_child(_right_trail)
func _detach_trails() -> void:
	if is_instance_valid(_left_trail): _left_trail.call("finish_and_fade")
	if is_instance_valid(_right_trail): _right_trail.call("finish_and_fade")
	_left_trail = null; _right_trail = null; _is_skidding = false
func grant_shield() -> bool:
	if has_shield: return false
	has_shield = true; _sync_visuals(); return true
func grant_boost(duration: float = 4.2) -> void:
	_boost_duration = maxf(duration, 1.0)
	boost_timer = _boost_duration
	_sync_visuals()
func is_boosting() -> bool: return boost_timer > 0.0
func get_boost_ratio() -> float: return clampf(boost_timer / _boost_duration, 0.0, 1.0) if _boost_duration > 0.0 else 0.0
func get_base_max_speed() -> float: return _base_max_speed
func handle_hazard_hit(cause: String, bounce_normal: Vector2 = Vector2.ZERO) -> void:
	if not is_active:
		return
	if invuln_timer > 0.0:
		if bounce_normal != Vector2.ZERO:
			var push_dir: Vector2 = bounce_normal.normalized()
			velocity = velocity.slide(bounce_normal) + push_dir * _base_max_speed * 0.45
			global_position += push_dir * 6.0
		return
	if has_shield:
		has_shield = false
		invuln_timer = 1.25
		if bounce_normal != Vector2.ZERO:
			var push_dir: Vector2 = bounce_normal.normalized()
			velocity = push_dir * _base_max_speed * 0.85
			global_position += push_dir * 8.0
		_clear_nearby_missiles(SHIELD_SHOCKWAVE_RADIUS)
		GameEvents.shield_broken.emit(global_position)
		GameEvents.camera_shake_requested.emit(0.45)
		AudioManager.play("shield_break")
		AudioManager.vibrate(45)
		_sync_visuals()
		return
	is_active = false
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	left_skid_particles.emitting = false
	right_skid_particles.emitting = false
	AudioManager.set_skid_active(false)
	_detach_trails()
	visible = false
	GameEvents.player_died.emit(cause)
func _clear_nearby_missiles(radius: float, cause: String = "emp") -> void:
	for group_name in ["missile", "mini_missile", "barrage_missile"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is BaseMissile and is_instance_valid(node):
				var m: BaseMissile = node as BaseMissile
				if m.launched and not m.is_destroyed and not m.is_dying and m.global_position.distance_to(global_position) <= radius:
					m.detonate_by_emp(cause)
func _step_attract_drift(delta: float) -> void:
	var radial_dir: Vector2 = global_position.normalized() if global_position.length_squared() > 1.0 else Vector2.RIGHT
	var tangent_dir: Vector2 = Vector2(-radial_dir.y, radial_dir.x)
	var radial_err: float = clampf((global_position.length() - ATTRACT_RADIUS) / 110.0, -0.75, 0.75)
	var desired_dir: Vector2 = (tangent_dir - radial_dir * radial_err).normalized()
	var turn: float = clampf(wrapf(desired_dir.angle() - rotation, -PI, PI) / 0.55, -1.0, 1.0)
	var lat: float = _step_drift_physics(delta, turn, ATTRACT_SPEED, ATTRACT_ACCEL, ATTRACT_STEER, ATTRACT_GRIP)
	_update_drift_effects(absf(lat) > SKID_LATERAL_THRESHOLD)
	_sync_visuals()
func _find_safe_revive_pos(push_back: bool) -> Vector2:
	if obstacle_manager == null: return global_position - transform.x * 28.0 if push_back else global_position
	var origin: Vector2 = global_position
	if not push_back and bool(obstacle_manager.call("is_position_clear", origin, 44.0)): return origin
	if push_back and bool(obstacle_manager.call("is_position_clear", origin - transform.x * 36.0, 44.0)): return origin - transform.x * 36.0
	for r in [48.0, 88.0, 128.0]:
		for i in 8:
			var cand: Vector2 = origin + Vector2.from_angle(rotation + PI + float(i) * (TAU / 8.0)) * r
			if bool(obstacle_manager.call("is_position_clear", cand, 44.0)): return cand
	return origin - transform.x * 28.0 if push_back else origin

func revive_in_place(push_back: bool = false) -> void:
	_detach_trails()
	global_position = _find_safe_revive_pos(push_back)
	reset_physics_interpolation()
	collision_shape.set_deferred("disabled", false)
	is_active = true
	visible = true
	has_shield = false
	invuln_timer = 2.6
	velocity = transform.x * (_base_max_speed * 0.65)
	_clear_nearby_missiles(REVIVE_CLEAR_RADIUS, "revive_clear")
	GameEvents.revive_emp_triggered.emit(global_position, REVIVE_CLEAR_RADIUS)
	_sync_visuals()
func start_attract_demo() -> void:
	_reset_common(Vector2(ATTRACT_RADIUS, 0.0), PI * 0.5, false)
	is_attract_mode = true
	velocity = Vector2(0.0, 320.0)
	if game_camera != null and game_camera.has_method("snap_to_attract_origin"):
		game_camera.call("snap_to_attract_origin", Vector2(ATTRACT_RADIUS, 0.0))
func reset_for_run(start_pos: Vector2, start_rotation: float = -PI / 2.0) -> void:
	_reset_common(start_pos, start_rotation, true)
	has_shield = _starts_with_shield
	velocity = transform.x * 240.0
	_sync_visuals()
func _reset_common(start_pos: Vector2, start_rotation: float, active_flag: bool) -> void:
	_detach_trails()
	AudioManager.set_skid_active(false)
	collision_shape.disabled = false
	collision_shape.set_deferred("disabled", false)
	is_attract_mode = false
	global_position = start_pos
	rotation = start_rotation
	reset_physics_interpolation()
	touch_steer_input = 0.0
	analog_vector = Vector2.ZERO
	has_shield = false
	boost_timer = 0.0
	invuln_timer = 0.0
	is_active = active_flag
	visible = true
	left_skid_particles.emitting = false
	right_skid_particles.emitting = false
	if game_camera != null and game_camera.has_method("reset_camera"):
		game_camera.call("reset_camera", start_pos)
	_sync_visuals()
