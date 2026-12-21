extends Node

const StandardScene: PackedScene = preload("res://scenes/missiles/missile.tscn")
const V1Scene: PackedScene = preload("res://scenes/missiles/missile_v1.tscn")
const V2Scene: PackedScene = preload("res://scenes/missiles/missile_v_2.tscn")
const SwerverScene: PackedScene = preload("res://scenes/missiles/missile_swerver.tscn")
const SpeedDemonScene: PackedScene = preload("res://scenes/missiles/missile_speed_demon.tscn")
const SwarmScene: PackedScene = preload("res://scenes/missiles/swarm_manager.tscn")
const BarrageScene: PackedScene = preload("res://scenes/missiles/barrage_manager.tscn")

var player: Node2D = null
var missiles_root: Node2D = null
var obstacle_manager: Node2D = null

var survival_time: float = 0.0
var is_active: bool = false
var current_phase: String = "WAVE 1"

var _spawn_timer: float = 2.4
var _starter_spawned: bool = false


func reset_for_run() -> void:
	clear_missiles()
	survival_time = 0.0
	current_phase = "WAVE 1"
	_spawn_timer = 2.6
	_starter_spawned = false
	is_active = true
	GameEvents.phase_changed.emit(current_phase)


func stop() -> void:
	is_active = false


func resume() -> void:
	is_active = true
	_spawn_timer = maxf(_spawn_timer, 1.8)


func clear_missiles() -> void:
	if missiles_root == null:
		return
	for child in missiles_root.get_children():
		missiles_root.remove_child(child)
		child.queue_free()


func _physics_process(delta: float) -> void:
	if not is_active or player == null or not is_instance_valid(player) or missiles_root == null:
		return

	survival_time += delta

	if not _starter_spawned and survival_time >= 1.5:
		_starter_spawned = true
		_spawn_hazard(StandardScene)

	var phase_info: Dictionary = _get_phase_info()
	var phase_name: String = str(phase_info["name"])
	if phase_name != current_phase:
		current_phase = phase_name
		GameEvents.phase_changed.emit(current_phase)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var max_threats: int = int(phase_info["max_threats"])
		var active_count: int = get_tree().get_nodes_in_group("missile").size()
		if active_count < max_threats:
			var pool: Array = phase_info["pool"]
			var blueprint: PackedScene = pool.pick_random()
			_spawn_hazard(blueprint)
		_spawn_timer = float(phase_info["interval"])


func _get_phase_info() -> Dictionary:
	if survival_time < 15.0:
		return {
			"name": "WAVE 1",
			"max_threats": 2,
			"interval": 2.7,
			"pool": [V1Scene],
		}
	elif survival_time < 35.0:
		return {
			"name": "WAVE 2",
			"max_threats": 3,
			"interval": 2.3,
			"pool": [V1Scene, V2Scene, SwerverScene],
		}
	elif survival_time < 65.0:
		return {
			"name": "WAVE 3",
			"max_threats": 4,
			"interval": 2.0,
			"pool": [V2Scene, SwerverScene, SpeedDemonScene, SwarmScene],
		}
	elif survival_time < 95.0:
		return {
			"name": "WAVE 4",
			"max_threats": 5,
			"interval": 1.75,
			"pool": [SwerverScene, SpeedDemonScene, SwarmScene, BarrageScene, V2Scene],
		}
	var extra: int = int((survival_time - 95.0) / 35.0)
	return {
		"name": "MAX HEAT",
		"max_threats": mini(7, 5 + extra),
		"interval": 1.45,
		"pool": [SpeedDemonScene, SwarmScene, BarrageScene, SwerverScene],
	}


func _compute_offscreen_spawn_distance() -> float:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var cam: Camera2D = get_viewport().get_camera_2d()
	var zoom_val: float = cam.zoom.x if cam != null else 1.0
	var half_diag: float = (vp_size / maxf(zoom_val, 0.01)).length() * 0.5
	return half_diag + randf_range(120.0, 240.0)


func _spawn_hazard(blueprint: PackedScene) -> void:
	var spawn_pos: Vector2 = player.global_position + Vector2.from_angle(randf() * TAU) * _compute_offscreen_spawn_distance()
	for _attempt in 6:
		var candidate: Vector2 = player.global_position + Vector2.from_angle(randf() * TAU) * _compute_offscreen_spawn_distance()
		if obstacle_manager == null or bool(obstacle_manager.call("is_position_clear", candidate, 75.0)):
			spawn_pos = candidate
			break

	var hazard: Node2D = blueprint.instantiate() as Node2D
	hazard.global_position = spawn_pos
	if "obstacle_manager" in hazard:
		hazard.set("obstacle_manager", obstacle_manager)
	if hazard is BaseMissile:
		hazard.rotation = spawn_pos.direction_to(player.global_position).angle()
	missiles_root.add_child(hazard)
