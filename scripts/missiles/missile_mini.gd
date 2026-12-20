extends BaseMissile

var time_passed: float = 0.0 
var formation_offset: Vector2 = Vector2.ZERO # NEW: The variable the manager will inject

func _ready() -> void:
	super()
	speed = 600.0 # Cranked up so they are aggressive!
	steering_speed = 5.0 
	fuel_time = 10.0 
	
	remove_from_group("missile")
	add_to_group("mini_missile")
	
	# The Chaos Factor: Random starting point so they weave out of sync
	time_passed = randf() * 10.0 

func _process(delta: float) -> void:
	if target != null:
		time_passed += delta
		
		# --- THE MAGIC ---
		# Instead of targeting the player's center, they target their specific formation spot around the player!
		var swarm_target_pos = target.global_position + formation_offset
		
		var direction_to_player = global_position.direction_to(swarm_target_pos)
		var base_angle = direction_to_player.angle()
		
		# The Swerver math scaled for the mini bees (tighter wiggle)
		var swerve_offset = sin(time_passed * 10.0) * 0.7 
		var target_angle = base_angle + swerve_offset
		
		rotation = lerp_angle(rotation, target_angle, steering_speed * delta)
		var forward_direction = transform.x
		position += forward_direction * speed * delta
		
		
