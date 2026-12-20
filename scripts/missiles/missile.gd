class_name BaseMissile
extends Area2D

@export var fuel_time: float = 20.0 # Our new default 20-second lifetime
@onready var fuel_timer = $FuelTimer # Grabs the timer node

var speed: float = 420.0 # Slightly faster than the car's max speed (400)
var steering_speed: float = 2.5
var target: Node2D = null

func _ready() -> void:
	# 1. Find the player when the missile spawns
	target = get_tree().get_first_node_in_group("player")
	
	# 2. Set the timer to this specific missile's fuel_time, then start it!
	if fuel_timer != null:
		fuel_timer.wait_time = fuel_time
		fuel_timer.start()

func _process(delta: float) -> void:
	# 2. Make sure the target actually exists
	if target != null:
		
		# 3. Calculate exactly where the player is relative to the missile
		var direction_to_player = global_position.direction_to(target.global_position)
		var target_angle = direction_to_player.angle()
		
		# 4. Smoothly turn the steering wheel towards that angle
		rotation = lerp_angle(rotation, target_angle, steering_speed * delta)
		
		# 5. Move forward based on where the nose is CURRENTLY pointing
		var forward_direction = transform.x
		position += forward_direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	# This will print: "MissileSpeedDemon destroyed player!"
	print(name, " destroyed ", body.name, "!")
	
	# Instantly reload the current world (Game Over / Restart)
	get_tree().reload_current_scene() 
	
	queue_free() # Destroys the missile

func _on_fuel_timer_timeout() -> void:
	# 1. Break the steering! It will just drift forward in a straight line now.
	target = null 
	
	# 2. Turn off the collision so the player doesn't die touching a "dead" missile
	set_deferred("monitoring", false) 
	
	# 3. Create a Tween to animate the missile shrinking
	var tween = create_tween()
	
	# Smoothly change the missile's scale to (0, 0) over 1.0 second
	tween.tween_property(self, "scale", Vector2.ZERO, 1.0)
	
	# When the animation is completely finished, delete the missile
	tween.tween_callback(queue_free)


func _on_area_entered(area: Area2D) -> void:
	# Check if the Area we just touched is a missile OR a mini_missile
	if area.is_in_group("missile") or area.is_in_group("mini_missile"):
		# This will print: "MissileV1 and MissileV2 destroyed each other!"
		print(name, " and ", area.name, " destroyed each other!")
		
		# We will add an explosion visual effect right here later!

		# Destroy this missile (Now properly indented inside the if statement!)
		queue_free()
