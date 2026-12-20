extends BaseMissile


func _ready() -> void:
	missile_name = "Barrage"
	speed = 820.0
	turn_rate = 0.0
	fuel_time = 5.0
	missile_color = Color(0.851, 0.220, 0.161, 1.0)
	score_value = 100
	threat_group = &"barrage_missile"
	launched = false
	visible = false
	monitoring = false
	monitorable = false
	super()


func _steer_toward_target(_delta: float) -> void:
	# Barrage missiles fly in a straight, unguided line.
	pass


func launch() -> void:
	if is_destroyed or launched:
		return
	launched = true
	arm_timer = 0.08
	visible = true
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	if exhaust_particles != null:
		exhaust_particles.emitting = true
	if fuel_timer != null:
		fuel_timer.wait_time = fuel_time
		fuel_timer.start()
	queue_redraw()
