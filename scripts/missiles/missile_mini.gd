extends BaseMissile

var time_passed: float = 0.0
var formation_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	fuel_time = 10.0
	speed = 500.0
	turn_rate = 3.0
	score_value = 75
	missile_color = Color(0.851, 0.306, 0.157, 1.0)
	threat_group = &"mini_missile"
	time_passed = randf() * 10.0
	super()


func _steer_toward_target(delta: float) -> void:
	time_passed += delta
	var swarm_target_pos: Vector2 = target.global_position + formation_offset
	var base_angle: float = global_position.direction_to(swarm_target_pos).angle()
	var swerve_offset: float = sin(time_passed * 10.0) * 0.65
	var target_angle: float = base_angle + swerve_offset
	var angle_diff: float = wrapf(target_angle - rotation, -PI, PI)
	rotation += clampf(angle_diff, -turn_rate * delta, turn_rate * delta)
