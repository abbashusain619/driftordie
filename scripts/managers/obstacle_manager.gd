extends Node2D

const ObstacleScene: PackedScene = preload("res://scenes/world/obstacle.tscn")

const CHUNK_SIZE: float = 720.0
const ACTIVE_RADIUS: int = 2
const SAFE_ORIGIN_RADIUS: float = 400.0
const MIN_SEPARATION: float = 250.0
const CHUNK_MARGIN: float = 78.0
const CHUNKS_PER_TICK: int = 2

var target: Node2D = null
var active_arena: String = ArenaCatalog.DEFAULT_ARENA_ID
var _run_seed: int = 1
var _chunks: Dictionary = {}
var _pending_chunks: Array[Vector2i] = []
var _last_chunk: Vector2i = Vector2i(999999, 999999)


func reset(new_seed: int) -> void:
	clear_all()
	_run_seed = new_seed
	_last_chunk = Vector2i(999999, 999999)
	_ensure_chunks_around(Vector2.ZERO, true)


func clear_all() -> void:
	for key in _chunks.keys():
		var list: Array = _chunks[key]
		for obs in list:
			if is_instance_valid(obs):
				if obs.get_parent() == self:
					remove_child(obs)
				obs.queue_free()
	_chunks.clear()
	_pending_chunks.clear()
	_last_chunk = Vector2i(999999, 999999)


func refresh_theme(arena_id: String = "") -> void:
	if arena_id != "" and ArenaCatalog.is_valid_id(arena_id):
		active_arena = arena_id
	for key in _chunks.keys():
		var list: Array = _chunks[key]
		for obs in list:
			if is_instance_valid(obs):
				obs.set("theme_arena", active_arena)
				obs.queue_redraw()


func _physics_process(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var current_chunk: Vector2i = _world_to_chunk(target.global_position)
	if current_chunk != _last_chunk:
		_ensure_chunks_around(target.global_position, false)
	_drain_pending_chunks(CHUNKS_PER_TICK)


func _world_to_chunk(world_pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(world_pos.x / CHUNK_SIZE)), int(floor(world_pos.y / CHUNK_SIZE)))


func _ensure_chunks_around(world_pos: Vector2, immediate: bool = true) -> void:
	var center: Vector2i = _world_to_chunk(world_pos)
	_last_chunk = center

	var to_remove: Array[Vector2i] = []
	for key in _chunks.keys():
		var coord: Vector2i = key
		if absi(coord.x - center.x) > ACTIVE_RADIUS + 1 or absi(coord.y - center.y) > ACTIVE_RADIUS + 1:
			to_remove.append(coord)

	for coord in to_remove:
		var list: Array = _chunks[coord]
		for obs in list:
			if is_instance_valid(obs):
				obs.queue_free()
		_chunks.erase(coord)

	if not _pending_chunks.is_empty():
		var kept: Array[Vector2i] = []
		for coord in _pending_chunks:
			if absi(coord.x - center.x) <= ACTIVE_RADIUS and absi(coord.y - center.y) <= ACTIVE_RADIUS and not _chunks.has(coord):
				kept.append(coord)
		_pending_chunks = kept

	for dx in range(-ACTIVE_RADIUS, ACTIVE_RADIUS + 1):
		for dy in range(-ACTIVE_RADIUS, ACTIVE_RADIUS + 1):
			var coord: Vector2i = Vector2i(center.x + dx, center.y + dy)
			if not _chunks.has(coord):
				if immediate:
					_generate_chunk(coord)
				elif not (coord in _pending_chunks):
					_pending_chunks.append(coord)


func _drain_pending_chunks(budget: int) -> void:
	var built: int = 0
	while built < budget and not _pending_chunks.is_empty():
		var coord: Vector2i = _pending_chunks.pop_front()
		if _chunks.has(coord):
			continue
		if absi(coord.x - _last_chunk.x) > ACTIVE_RADIUS or absi(coord.y - _last_chunk.y) > ACTIVE_RADIUS:
			continue
		_generate_chunk(coord)
		built += 1


func _generate_chunk(coord: Vector2i) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var hash_val: int = (_run_seed * 73856093) ^ (coord.x * 19349663) ^ (coord.y * 83492791)
	rng.seed = hash_val

	var origin: Vector2 = Vector2(float(coord.x) * CHUNK_SIZE, float(coord.y) * CHUNK_SIZE)
	var target_count: int = rng.randi_range(1, 2)
	var placed: Array = []

	for _attempt in range(target_count * 6):
		if placed.size() >= target_count:
			break
		var variant: int = rng.randi() % ObstacleSprites.VARIANT_COUNT
		var obs_radius: float = ObstacleSprites.get_bounding_radius(variant)
		var candidate: Vector2 = origin + Vector2(
			rng.randf_range(CHUNK_MARGIN, CHUNK_SIZE - CHUNK_MARGIN),
			rng.randf_range(CHUNK_MARGIN, CHUNK_SIZE - CHUNK_MARGIN)
		)
		if candidate.length() < SAFE_ORIGIN_RADIUS + obs_radius:
			continue
		if not _is_far_from_placed(candidate, placed, MIN_SEPARATION):
			continue
		if not is_position_clear(candidate, obs_radius + MIN_SEPARATION * 0.55):
			continue

		var angle: float = 0.0
		if variant == 1:
			angle = float(rng.randi_range(0, 7)) * (PI / 4.0)
		elif variant == 2:
			angle = float(rng.randi_range(0, 11)) * (PI / 6.0)

		var obs: StaticBody2D = ObstacleScene.instantiate() as StaticBody2D
		obs.position = candidate
		obs.set("theme_arena", active_arena)
		obs.call("setup", variant, angle)
		add_child(obs)
		placed.append(obs)

	_chunks[coord] = placed


func _is_far_from_placed(pos: Vector2, placed: Array, min_dist: float) -> bool:
	for obs in placed:
		if is_instance_valid(obs) and obs.global_position.distance_to(pos) < min_dist:
			return false
	return true


func is_position_clear(world_pos: Vector2, clearance: float = 80.0) -> bool:
	var center: Vector2i = _world_to_chunk(world_pos)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var coord: Vector2i = Vector2i(center.x + dx, center.y + dy)
			if not _chunks.has(coord):
				continue
			var list: Array = _chunks[coord]
			for obs in list:
				if is_instance_valid(obs):
					var r: float = float(obs.get("radius"))
					if obs.global_position.distance_to(world_pos) < r + clearance:
						return false
	return true
