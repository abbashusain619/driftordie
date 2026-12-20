class_name BaseMissile
extends Area2D

@export var missile_name: String = "Missile"
@export var speed: float = 420.0
@export var turn_rate: float = 2.1
@export var fuel_time: float = 18.0
@export var missile_color: Color = Color(1.0, 0.3, 0.3, 1.0)
@export var score_value: int = 100
@export var threat_group: StringName = &"missile"

@onready var fuel_timer: Timer = $FuelTimer
@onready var exhaust_particles: CPUParticles2D = $CPUParticles2D

var target: Node2D = null
var is_dying: bool = false
var is_destroyed: bool = false
var arm_timer: float = 0.25
var launched: bool = true


func _ready() -> void:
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
	exhaust_particles.color = Color(missile_color.r, missile_color.g, missile_color.b, 0.72)
	exhaust_particles.emitting = launched


func _physics_process(delta: float) -> void:
	if not launched or is_destroyed:
		return

	if arm_timer > 0.0:
		arm_timer = maxf(arm_timer - delta, 0.0)

	if not is_dying and is_instance_valid(target):
		_steer_toward_target(delta)

	position += transform.x * speed * delta


func _steer_toward_target(delta: float) -> void:
	var direction_to_target: Vector2 = global_position.direction_to(target.global_position)
	var target_angle: float = direction_to_target.angle()
	var angle_diff: float = wrapf(target_angle - rotation, -PI, PI)
	rotation += clampf(angle_diff, -turn_rate * delta, turn_rate * delta)


func _draw() -> void:
	var alpha: float = 1.0 if not is_dying else 0.7
	var col: Color = Color(missile_color.r, missile_color.g, missile_color.b, alpha)
	var core_col: Color = Color(0.06, 0.06, 0.12, alpha)

	var body: PackedVector2Array = PackedVector2Array([
		Vector2(13.0, 0.0),
		Vector2(-4.0, -5.5),
		Vector2(-11.0, -6.5),
		Vector2(-8.0, 0.0),
		Vector2(-11.0, 6.5),
		Vector2(-4.0, 5.5),
	])
	draw_colored_polygon(body, core_col)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, col, 2.0, true)

	# Bright core stripe & glowing nose tip
	draw_line(Vector2(-6.0, 0.0), Vector2(8.0, 0.0), Color(1.0, 1.0, 1.0, 0.85 * alpha), 1.6, true)
	draw_circle(Vector2(10.5, 0.0), 2.3, Color(1.0, 0.96, 0.9, 0.95 * alpha))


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
		if body.has_method("handle_hazard_hit"):
			body.call("handle_hazard_hit", missile_name.to_upper())
		_destroy_silently()
	elif body.is_in_group("obstacle"):
		if body.has_method("flash_hit"):
			body.call("flash_hit", missile_color)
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
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.85)
	tween.tween_property(self, "modulate:a", 0.0, 0.85)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)


func detonate_by_emp() -> void:
	if is_destroyed:
		return
	GameEvents.missile_destroyed.emit(global_position, missile_color, "emp", score_value)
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
