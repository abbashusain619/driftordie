extends Node2D

const PickupScene: PackedScene = preload("res://scenes/world/pickup.tscn")

const MAX_ACTIVE_PICKUPS: int = 2
const FIRST_SPAWN_DELAY: float = 7.0
const MIN_SPAWN_INTERVAL: float = 11.0
const MAX_SPAWN_INTERVAL: float = 15.0
const MIN_SPAWN_DIST: float = 640.0
const MAX_SPAWN_DIST: float = 1020.0
const DESPAWN_DIST: float = 2200.0
const MAX_PICKUP_AGE: float = 26.0
const OBSTACLE_CLEARANCE: float = 110.0

var player: Node2D = null
var obstacle_manager: Node2D = null
var is_active: bool = false

var _spawn_timer: float = FIRST_SPAWN_DELAY


func reset_for_run() -> void:
	clear_all()
	_spawn_timer = FIRST_SPAWN_DELAY
	is_active = true


func stop() -> void:
	is_active = false


func resume() -> void:
	is_active = true


func clear_all() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _physics_process(delta: float) -> void:
	if not is_active or player == null or not is_instance_valid(player):
		return

	# Despawn stale or distant pickups
	for child in get_children():
		if is_instance_valid(child):
			var dist: float = child.global_position.distance_to(player.global_position)
			var age: float = float(child.get("age"))
			if dist > DESPAWN_DIST or age > MAX_PICKUP_AGE:
				child.queue_free()

	if get_child_count() >= MAX_ACTIVE_PICKUPS:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_try_spawn_pickup()
		_spawn_timer = randf_range(MIN_SPAWN_INTERVAL, MAX_SPAWN_INTERVAL)


func _try_spawn_pickup() -> void:
	var forward_angle: float = player.rotation
	var chosen_pos: Vector2 = Vector2.ZERO
	var found: bool = false

	for attempt in 12:
		var spread: float = 1.25 if attempt < 8 else PI
		var angle: float = forward_angle + randf_range(-spread, spread)
		var dist: float = randf_range(MIN_SPAWN_DIST, MAX_SPAWN_DIST)
		var candidate: Vector2 = player.global_position + Vector2.from_angle(angle) * dist
		if obstacle_manager == null or bool(obstacle_manager.call("is_position_clear", candidate, OBSTACLE_CLEARANCE)):
			chosen_pos = candidate
			found = true
			break

	if not found:
		return

	var pickup: Area2D = PickupScene.instantiate() as Area2D
	pickup.global_position = chosen_pos
	add_child(pickup)
	var pick_type: int = randi() % 3
	pickup.call("setup", pick_type)
