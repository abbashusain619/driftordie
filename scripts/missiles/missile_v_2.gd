extends BaseMissile

func _ready() -> void:
	# 1. Call super() so the Parent script still finds the player and starts the timer!
	super() 
	
	# 2. Overwrite the default stats for V1
	speed = 470.0 # Faster!
	steering_speed = 4.0 # Tighter turning!
