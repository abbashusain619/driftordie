extends Node2D

# --- NEW GAME DIRECTOR VARIABLES ---
var survival_time: float = 0.0
var max_missiles: int = 3 # The baseline limit

# Preload all your weapons (Make sure these paths match your FileSystem exactly)
var standard = preload("res://scenes/missiles/missile.tscn")
var v1 = preload("res://scenes/missiles/missile_v1.tscn")
var v2 = preload("res://scenes/missiles/missile_v_2.tscn")
var speed_demon = preload("res://scenes/missiles/missile_speed_demon.tscn")
var swarm = preload("res://scenes/missiles/swarm_manager.tscn")
var barrage = preload("res://scenes/missiles/barrage_manager.tscn")
# -----------------------------------

@onready var spawner_timer = $Timer 

func _ready() -> void:
	# Wait 5 seconds to let the player deal with the lone Starter Missile
	await get_tree().create_timer(5.0).timeout

	# 5 seconds have passed! Turn on the factory!
	spawner_timer.start()

func _process(delta: float) -> void:
	# Keep the master clock ticking
	survival_time += delta
	
	# At 90s, we crank the on-screen limit for pure chaos
	if survival_time >= 90.0:
		max_missiles = 5 

# The Director decides what to spawn based on the clock
func get_next_hazard() -> PackedScene:
	var pool: Array = []
	
	if survival_time < 30.0:
		# 0 to 30s: The Warmup
		pool = [v1]
		
	elif survival_time < 60.0:
		# 30 to 60s: The Escalation
		pool = [v1, v2]
		
	elif survival_time < 90.0:
		# 60 to 90s: New Threats Introduced (V1 is diluted in the pool)
		pool = [speed_demon, swarm, barrage, v2, v2, v1] 
		
	else:
		# 90s+: PURE CHAOS. V1 is completely gone.
		pool = [speed_demon, speed_demon, swarm, swarm, barrage, barrage, v2]
		
	return pool.pick_random()

func _on_timer_timeout() -> void:
	# 1. Find the player in the world
	var player = get_tree().get_first_node_in_group("player")
	
	# Safety check: If the player is destroyed, stop making missiles!
	if player == null:
		return
		
	# 2. Check the dynamic missile limit instead of a hardcoded 3
	var current_missiles = get_tree().get_nodes_in_group("missile").size()
	if current_missiles >= max_missiles:
		return
	
	# 3. Ask the Game Director what blueprint to use!
	var random_missile_blueprint = get_next_hazard()
	var new_missile = random_missile_blueprint.instantiate()
	
	# 4. The Spawn Math
	var random_angle = randf() * TAU 
	var spawn_distance = randf_range(800.0, 1200.0) 
	var spawn_offset = Vector2.from_angle(random_angle) * spawn_distance
	
	new_missile.global_position = player.global_position + spawn_offset
	add_child(new_missile)
