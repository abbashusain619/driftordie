extends BaseMissile

const SWERVE_FREQ: float = 5.2
const SWERVE_AMP: float = 0.55

var time_passed: float = 0.0


func _ready() -> void:
	time_passed = randf() * 10.0
	super()


func _steer_toward_target(delta: float) -> void:
	time_passed += delta
	var base_angle: float = global_position.direction_to(target.global_position).angle()
	var swerve_offset: float = sin(time_passed * SWERVE_FREQ) * SWERVE_AMP
	var target_angle: float = base_angle + swerve_offset
	var angle_diff: float = wrapf(target_angle - rotation, -PI, PI)
	rotation += clampf(angle_diff, -turn_rate * delta, turn_rate * delta)
