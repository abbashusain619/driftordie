extends Node2D

func _ready() -> void:
	var target = get_tree().get_first_node_in_group("player")
	if target == null:
		return
		
	# Roll a random number between 0 and 2
	var pattern = randi() % 3
	var index = 0
	
	match pattern:
		0:
			# PATTERN 0: The Chaotic Web (Omnidirectional)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					var random_angle = randf() * TAU 
					var spawn_pos = target.global_position + Vector2(cos(random_angle), sin(random_angle)) * 1200.0
					var aim_offset = Vector2(randf_range(-400, 400), randf_range(-400, 400))
					
					child.global_position = spawn_pos
					child.look_at(target.global_position + aim_offset)
					
		1:
			# PATTERN 1: The Parallel Wall
			# We aim the manager at the player first so the wall faces the right way
			look_at(target.global_position)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					# Spacing them 120 pixels apart
					child.position = Vector2(0, (index - 2) * 120.0)
					index += 1
					
		2:
			# PATTERN 2: The Shotgun Fan
			look_at(target.global_position)
			for child in get_children():
				if child.is_in_group("barrage_missile"):
					# Fanning them out in 15-degree increments
					child.rotation_degrees = (index - 2) * 15.0
					index += 1

func _process(_delta: float) -> void:
	if get_child_count() == 0:
		queue_free()
