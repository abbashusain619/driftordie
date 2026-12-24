class_name BaseMissile
extends Area2D

const REF_CAR_SPEED: float = 400.0
const SPEED_RELIEF_SPAN: float = 160.0
const MAX_SPEED_RELIEF: float = 0.60
const MIN_BASE_CLOSING_GAP: float = 12.0
const MIN_EFFECTIVE_CLOSING_GAP: float = 10.0

@export var missile_name: String = "Missile"
@export var speed: float = 420.0
@export var turn_rate: float = 2.1
@export var fuel_time: float = 18.0
@export var missile_color: Color = Color(1.0, 0.3, 0.3, 1.0)
@export var score_value: int = 100
@export var threat_group: StringName = &"missile"
@export var scale_with_player_speed: bool = true
@export var closing_efficiency: float = 1.0

@onready var fuel_timer: Timer = $FuelTimer
@onready var exhaust_particles: CPUParticles2D = $CPUParticles2D

var target: Node2D = null
var is_dying: bool = false
var is_destroyed: bool = false
var arm_timer: float = 0.25
var launched: bool = true
var _base_scale_x: float = 1.0
var _last_drawn_rot: float = 999.0
var _cached_effective_speed: float = -1.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_base_scale_x = maxf(absf(scale.x), 0.01)
	if threat_group != &"missile" and is_in_group("missile"):
		remove_from_group("missile")
	if not is_in_group(threat_group):
		add_to_group(threat_group)

	target = get_tree().get_first_node_in_group("player") as Node2D
	_configure_exhaust()
	if launched and fuel_timer != null:
		fuel_timer.wait_time = fuel_time
		fuel_timer.start()
	queue_redraw()


func _configure_exhaust() -> void:
	if exhaust_particles == null:
		return
	exhaust_particles.color = Color(0.94, 0.90, 0.82, 0.78)
	exhaust_particles.emitting = launched


func _physics_process(delta: float) -> void:
	if not launched or is_destroyed:
		return

	if arm_timer > 0.0:
		arm_timer = maxf(arm_timer - delta, 0.0)

	if not is_dying and is_instance_valid(target) and bool(target.get("is_active")):
		_steer_toward_target(delta)

	var speed_mult: float = clampf(absf(scale.x) / _base_scale_x, 0.0, 1.0) if is_dying else 1.0
	position += Vector2.from_angle(rotation) * (get_effective_speed() * speed_mult) * delta
	if absf(global_rotation - _last_drawn_rot) > 0.02:
		queue_redraw()


static func compute_scaled_speed(base_speed: float, player_base_speed: float, efficiency: float = 1.0, enable_scaling: bool = true) -> float:
	if not enable_scaling or player_base_speed <= REF_CAR_SPEED:
		return base_speed
	var eff: float = clampf(efficiency, 0.25, 1.0)
	var base_eff_gap: float = maxf(base_speed * eff - REF_CAR_SPEED, MIN_BASE_CLOSING_GAP)
	var relief: float = clampf((player_base_speed - REF_CAR_SPEED) / SPEED_RELIEF_SPAN, 0.0, MAX_SPEED_RELIEF)
	var target_eff_gap: float = maxf(base_eff_gap * (1.0 - relief), MIN_EFFECTIVE_CLOSING_GAP)
	return maxf(base_speed, (player_base_speed + target_eff_gap) / eff)


func get_effective_speed() -> float:
	if not scale_with_player_speed:
		return speed
	if is_instance_valid(target) and target.has_method("get_base_max_speed"):
		var player_base: float = float(target.call("get_base_max_speed"))
		_cached_effective_speed = compute_scaled_speed(speed, player_base, closing_efficiency, true)
		return _cached_effective_speed
	if is_dying and _cached_effective_speed > 0.0:
		return _cached_effective_speed
	return speed


func _steer_toward_target(delta: float) -> void:
	var direction_to_target: Vector2 = global_position.direction_to(target.global_position)
	var target_angle: float = direction_to_target.angle()
	var angle_diff: float = wrapf(target_angle - rotation, -PI, PI)
	rotation += clampf(angle_diff, -turn_rate * delta, turn_rate * delta)


func _draw() -> void:
	_last_drawn_rot = global_rotation
	var alpha: float = 1.0 if not is_dying else 0.72
	var tex: ImageTexture = PixelSprites.get_missile_sprite(missile_color)
	var draw_size: Vector2 = Vector2(tex.get_width(), tex.get_height()) * 2.2
	var half: Vector2 = draw_size * 0.5
	var shadow_off: Vector2 = Vector2(4.0, 5.0).rotated(-global_rotation)
	draw_texture_rect(tex, Rect2(-half + shadow_off, draw_size), false, Color(0.106, 0.078, 0.060, 0.36 * alpha))
	draw_texture_rect(tex, Rect2(-half, draw_size), false, Color(1.0, 1.0, 1.0, alpha))


func _remove_from_threat_groups() -> void:
	if is_in_group("missile"):
		remove_from_group("missile")
	if is_in_group("mini_missile"):
		remove_from_group("mini_missile")
	if is_in_group("barrage_missile"):
		remove_from_group("barrage_missile")


func _on_body_entered(body: Node2D) -> void:
	if is_destroyed or is_dying or not launched:
		return

	if body.is_in_group("player"):
		if not bool(body.get("is_active")):
			return
		if body.has_method("handle_hazard_hit"):
			body.call("handle_hazard_hit", missile_name.to_upper())
		_destroy_silently()
	elif body.is_in_group("obstacle"):
		if body.has_method("flash_hit"):
			body.call("flash_hit", missile_color)
		if arm_timer <= 0.0:
			GameEvents.missile_destroyed.emit(global_position, missile_color, "obstacle", score_value)
		_destroy_silently()


func _on_area_entered(area: Area2D) -> void:
	if is_destroyed or is_dying or not launched or arm_timer > 0.0:
		return

	if area is BaseMissile:
		var other: BaseMissile = area as BaseMissile
		if other.is_destroyed or other.is_dying or not other.launched or other.arm_timer > 0.0:
			return
		var mid: Vector2 = global_position.lerp(other.global_position, 0.5)
		var combined_points: int = score_value + other.score_value
		var boom_color: Color = missile_color.lerp(other.missile_color, 0.5)
		_destroy_silently()
		other._destroy_silently()
		GameEvents.missile_collision_kill.emit(mid, boom_color, combined_points)


func _on_fuel_timer_timeout() -> void:
	if is_destroyed or is_dying:
		return
	is_dying = true
	target = null
	_remove_from_threat_groups()
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if exhaust_particles != null:
		exhaust_particles.emitting = false
	queue_redraw()

	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.85)
	tween.tween_property(self, "modulate:a", 0.0, 0.85)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)


func detonate_by_emp(cause: String = "emp") -> void:
	if is_destroyed or is_dying or not launched:
		return
	GameEvents.missile_destroyed.emit(global_position, missile_color, cause, score_value)
	_destroy_silently()


func _destroy_silently() -> void:
	if is_destroyed:
		return
	is_destroyed = true
	is_dying = true
	target = null
	_remove_from_threat_groups()
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if exhaust_particles != null:
		exhaust_particles.emitting = false
	queue_free()
