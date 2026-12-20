extends BaseMissile

# We need a timer to feed into our math
var time_passed: float = 0.0 

func _ready() -> void:
	super()
	speed = 460.0 # Faster than Starter
	steering_speed = 3.5 

# By writing _process here, we completely overwrite the Parent's movement, 
# allowing us to add our custom wiggle math!
func _process(delta: float) -> void:
	if target != null:
		time_passed += delta
		
		# 1. Find the direct angle to the player
		var direction_to_player = global_position.direction_to(target.global_position)
		var base_angle = direction_to_player.angle()
		
		# 2. THE WIGGLE MATH
		# sin() creates a smooth wave that goes back and forth over time.
		# Multiply time_passed (5.0) for wiggle speed. Multiply the outside (0.8) for wiggle width.
		var swerve_offset = sin(time_passed * 5.0) * 0.8 
		
		# 3. Add the wiggle to the base angle
		var target_angle = base_angle + swerve_offset
		
		# 4. Steer and move!
		rotation = lerp_angle(rotation, target_angle, steering_speed * delta)
		var forward_direction = transform.x
		position += forward_direction * speed * delta
