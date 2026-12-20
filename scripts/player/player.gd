extends CharacterBody2D

@onready var left_skid_particles = $LeftSkid
@onready var right_skid_particles = $RightSkid

var acceleration: float = 800.0 
var max_speed: float = 400.0
var steering_speed: float = 3.0
var traction: float = 5.0 

# We deleted the friction variable entirely because we never stop!

func _physics_process(delta: float) -> void:
	var turn = Input.get_axis("ui_left", "ui_right")

	# 1. Steering (always active now)
	rotation += turn * steering_speed * delta

	# 2. Constant Forward Acceleration
	var forward_direction = transform.x
	velocity += forward_direction * acceleration * delta
	velocity = velocity.limit_length(max_speed)

	# --- Drifting & Traction ---
	var current_speed = velocity.length()

	if velocity.dot(forward_direction) < 0:
		current_speed = -current_speed

	var intended_velocity = forward_direction * current_speed
	velocity = velocity.lerp(intended_velocity, traction * delta)

	# --- Visuals ---
	var is_skidding = abs(turn) > 0.1 and current_speed > 100
	left_skid_particles.emitting = is_skidding
	right_skid_particles.emitting = is_skidding

	move_and_slide()
