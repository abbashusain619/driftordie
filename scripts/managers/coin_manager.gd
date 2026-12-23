extends Node2D

const CoinScene: PackedScene = preload("res://scenes/world/coin.tscn")

const MAX_ACTIVE_COINS: int = 30
const MAX_TRACK_COINS: int = 16
const FIRST_SPAWN_DELAY: float = 2.5
const MIN_SPAWN_INTERVAL: float = 4.5
const MAX_SPAWN_INTERVAL: float = 7.2
const MIN_SPAWN_DIST: float = 560.0
const MAX_SPAWN_DIST: float = 900.0
const DESPAWN_DIST: float = 1900.0
const MAX_COIN_AGE: float = 24.0
const OBSTACLE_CLEARANCE: float = 54.0
const ARC_SPACING: float = 42.0
const ARC_STEP_TURN: float = 0.20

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

	for child in get_children():
		if is_instance_valid(child):
			var dist: float = child.global_position.distance_to(player.global_position)
			var age: float = float(child.get("age"))
			if (not bool(child.get("auto_home")) and dist > DESPAWN_DIST) or age > MAX_COIN_AGE:
				child.queue_free()

	if get_child_count() >= MAX_TRACK_COINS:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_try_spawn_coin_arc()
		_spawn_timer = randf_range(MIN_SPAWN_INTERVAL, MAX_SPAWN_INTERVAL)


func _is_clear(pos: Vector2) -> bool:
	return obstacle_manager == null or bool(obstacle_manager.call("is_position_clear", pos, OBSTACLE_CLEARANCE))


func _try_spawn_coin_arc() -> void:
	var forward_angle: float = player.rotation
	for _attempt in 10:
		var angle: float = forward_angle + randf_range(-1.1, 1.1)
		var dist: float = randf_range(MIN_SPAWN_DIST, MAX_SPAWN_DIST)
		var anchor: Vector2 = player.global_position + Vector2.from_angle(angle) * dist
		if not _is_clear(anchor):
			continue
		var positions: Array[Vector2] = _build_arc_positions(anchor, angle)
		if positions.size() >= 2:
			for pos in positions:
				if get_child_count() >= MAX_ACTIVE_COINS:
					return
				_spawn_coin(pos, 1, Vector2.ZERO, false)
			return


func _build_arc_positions(anchor: Vector2, heading: float) -> Array[Vector2]:
	var count: int = 4 if randf() < 0.55 else 5
	var turn_sign: float = -1.0 if randf() < 0.5 else 1.0
	var cur_angle: float = heading + randf_range(-0.45, 0.45)
	var cur_pos: Vector2 = anchor
	var result: Array[Vector2] = []
	for _i in count:
		if _is_clear(cur_pos):
			result.append(cur_pos)
		cur_angle += ARC_STEP_TURN * turn_sign
		cur_pos += Vector2.from_angle(cur_angle) * ARC_SPACING
	return result


func spawn_kill_coins(world_pos: Vector2, count: int, bias_toward_player: bool = false) -> void:
	if not is_active:
		return
	call_deferred("_do_spawn_kill_coins", world_pos, count, bias_toward_player)


func _do_spawn_kill_coins(world_pos: Vector2, count: int, bias_toward_player: bool) -> void:
	if not is_active:
		return
	var budget: int = mini(count, maxi(MAX_ACTIVE_COINS - get_child_count(), 0))
	if budget <= 0:
		return

	var origin: Vector2 = world_pos
	var to_player: Vector2 = Vector2.UP
	if player != null and is_instance_valid(player):
		var delta_p: Vector2 = player.global_position - world_pos
		if delta_p.length_squared() > 1.0:
			to_player = delta_p.normalized()
	for _step in 4:
		if _is_clear(origin):
			break
		origin += to_player * 24.0

	var base_angle: float = to_player.angle() if bias_toward_player else randf() * TAU
	var spread: float = 1.1 if bias_toward_player else TAU
	for i in budget:
		var t: float = (float(i) / float(maxi(budget, 1))) - (0.5 if bias_toward_player else 0.0)
		var ang: float = base_angle + t * spread + randf_range(-0.22, 0.22)
		var speed: float = randf_range(115.0, 175.0)
		_spawn_coin(origin, 1, Vector2.from_angle(ang) * speed, true)


func _spawn_coin(pos: Vector2, val: int, pop_vel: Vector2, auto_home: bool = false) -> void:
	var coin: Area2D = CoinScene.instantiate() as Area2D
	coin.global_position = pos
	add_child(coin)
	coin.call("setup", val, pop_vel, player, auto_home)
