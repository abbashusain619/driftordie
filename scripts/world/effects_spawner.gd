class_name EffectsSpawner
extends RefCounted

const ExplosionScene: PackedScene = preload("res://scenes/effects/explosion.tscn")
const EmpRingScene: PackedScene = preload("res://scenes/effects/emp_ring.tscn")
const FloatingTextScene: PackedScene = preload("res://scenes/effects/floating_text.tscn")

var under_layer: Node2D = null
var over_layer: Node2D = null


func _init(p_under_layer: Node2D, p_over_layer: Node2D) -> void:
	under_layer = p_under_layer
	over_layer = p_over_layer


func clear_all() -> void:
	if under_layer != null:
		for child in under_layer.get_children():
			under_layer.remove_child(child)
			child.queue_free()
	if over_layer != null:
		for child in over_layer.get_children():
			over_layer.remove_child(child)
			child.queue_free()


func spawn_explosion(world_pos: Vector2, color: Color, max_radius: float, duration: float, run_while_paused: bool = false) -> void:
	if over_layer == null:
		return
	var boom: Node2D = ExplosionScene.instantiate() as Node2D
	boom.global_position = world_pos
	boom.call("setup", color, max_radius, duration, run_while_paused)
	over_layer.add_child(boom)


func spawn_floating_text(world_pos: Vector2, text: String, color: Color, font_size: int) -> void:
	if over_layer == null:
		return
	var ft: Node2D = FloatingTextScene.instantiate() as Node2D
	ft.global_position = world_pos
	over_layer.add_child(ft)
	ft.call("setup", text, color, font_size)


func spawn_emp_ring(origin: Vector2, radius: float, duration: float = 0.50, cause: String = "emp") -> void:
	if over_layer == null:
		return
	var ring: Node2D = EmpRingScene.instantiate() as Node2D
	over_layer.add_child(ring)
	ring.call("setup", origin, radius, duration, cause)


func play_kill_feedback(pos: Vector2, explosion_color: Color, label_txt: String, text_color: Color, radius: float, duration: float, font_size: int, combo: int, shake: float, vibrate_ms: int, pitch_base: float, pitch_step: float) -> void:
	spawn_explosion(pos, explosion_color, radius, duration)
	spawn_floating_text(pos, label_txt, text_color, font_size)
	AudioManager.play("combo_kill", pitch_base + float(combo) * pitch_step)
	AudioManager.play("explosion", 1.02, -4.0)
	AudioManager.vibrate(vibrate_ms)
	GameEvents.camera_shake_requested.emit(shake)


func play_emp_feedback(origin: Vector2, radius: float, cause: String = "emp") -> void:
	spawn_emp_ring(origin, radius, 0.50, cause)
	AudioManager.play("emp")
	AudioManager.vibrate(55)
	GameEvents.camera_shake_requested.emit(0.42)


func play_pickup_feedback(pos: Vector2, label_txt: String, color: Color) -> void:
	spawn_floating_text(pos, label_txt, color, 22)
	AudioManager.play("pickup")
	AudioManager.vibrate(20)


func play_coin_feedback(pos: Vector2, amount: int) -> void:
	spawn_floating_text(pos, "+%d" % amount, UIThemeHelper.COL_GOLD, 18)
	AudioManager.play("coin", randf_range(0.96, 1.08))
	AudioManager.vibrate(12)


func play_death_feedback(pos: Vector2) -> void:
	spawn_explosion(pos, UIThemeHelper.COL_RED, 110.0, 0.55, true)
	AudioManager.play("player_crash")
	AudioManager.vibrate(95)
	GameEvents.camera_shake_requested.emit(0.85)
