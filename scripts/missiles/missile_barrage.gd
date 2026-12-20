extends BaseMissile

func _ready() -> void:
	# We don't call super() here because we DO NOT want it to find the player!
	# We are stripping its targeting brain entirely.
	remove_from_group("missile")
	add_to_group("barrage_missile")
	
	speed = 850.0 # Blindingly fast so you can't outrun it
	fuel_time = 6.0 # They cross the screen and die quickly
	
	if fuel_timer != null:
		fuel_timer.wait_time = fuel_time
		fuel_timer.start()

func _process(delta: float) -> void:
	# No lerp_angle, no steering. Just pure, unadulterated forward momentum.
	var forward_direction = transform.x
	position += forward_direction * speed * delta
