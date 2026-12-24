class_name CombatFeedback
extends RefCounted

var is_active: bool = false
var _score: ScoreTracker = null
var _effects: EffectsSpawner = null
var _coin_manager: Node2D = null
var _hud: Control = null


func _init(p_score: ScoreTracker, p_effects: EffectsSpawner, p_coin_manager: Node2D, p_hud: Control) -> void:
	_score = p_score
	_effects = p_effects
	_coin_manager = p_coin_manager
	_hud = p_hud
	GameEvents.missile_collision_kill.connect(_on_missile_collision_kill)
	GameEvents.missile_destroyed.connect(_on_missile_destroyed)
	GameEvents.pickup_collected.connect(_on_pickup_collected)
	GameEvents.coin_collected.connect(_on_coin_collected)
	GameEvents.shield_broken.connect(_on_shield_broken)
	GameEvents.emp_triggered.connect(_effects.play_emp_feedback)
	GameEvents.revive_emp_triggered.connect(_on_revive_emp_triggered)


func dispose() -> void:
	if GameEvents.missile_collision_kill.is_connected(_on_missile_collision_kill):
		GameEvents.missile_collision_kill.disconnect(_on_missile_collision_kill)
	if GameEvents.missile_destroyed.is_connected(_on_missile_destroyed):
		GameEvents.missile_destroyed.disconnect(_on_missile_destroyed)
	if GameEvents.pickup_collected.is_connected(_on_pickup_collected):
		GameEvents.pickup_collected.disconnect(_on_pickup_collected)
	if GameEvents.coin_collected.is_connected(_on_coin_collected):
		GameEvents.coin_collected.disconnect(_on_coin_collected)
	if GameEvents.shield_broken.is_connected(_on_shield_broken):
		GameEvents.shield_broken.disconnect(_on_shield_broken)
	if _effects != null and GameEvents.emp_triggered.is_connected(_effects.play_emp_feedback):
		GameEvents.emp_triggered.disconnect(_effects.play_emp_feedback)
	if GameEvents.revive_emp_triggered.is_connected(_on_revive_emp_triggered):
		GameEvents.revive_emp_triggered.disconnect(_on_revive_emp_triggered)


func _on_revive_emp_triggered(origin: Vector2, radius: float) -> void:
	_effects.play_emp_feedback(origin, radius, "revive_clear")


func _on_missile_collision_kill(pos: Vector2, color: Color, base_points: int) -> void:
	if not is_active:
		return
	var pts: int = _score.record_combo_kill(base_points)
	var label_txt: String = "+%d x%d!" % [pts, _score.combo] if _score.combo > 1 else "+%d" % pts
	_effects.play_kill_feedback(pos, color, label_txt, UIThemeHelper.COL_GOLD, 74.0, 0.44, 24, _score.combo, 0.32, 25, 0.95, 0.08)
	_coin_manager.call("spawn_kill_coins", pos, 3, false)


func _on_missile_destroyed(pos: Vector2, color: Color, cause: String, base_points: int) -> void:
	if not is_active:
		return
	if cause == "obstacle":
		var pts: int = _score.record_combo_kill(base_points)
		_effects.play_kill_feedback(pos, color, "BAIT +%d" % pts, UIThemeHelper.COL_GREEN, 52.0, 0.36, 22, _score.combo, 0.24, 22, 1.0, 0.06)
		_coin_manager.call("spawn_kill_coins", pos, 2, true)
		return
	_effects.spawn_explosion(pos, color, 52.0, 0.36)
	if cause == "emp":
		var pts: int = _score.record_flat_kill(base_points)
		_effects.spawn_floating_text(pos, "+%d" % pts, UIThemeHelper.COL_GOLD, 20)
		AudioManager.play("explosion", 1.25, -8.0)
	elif cause == "revive_clear":
		AudioManager.play("explosion", 1.25, -8.0)


func _on_pickup_collected(pos: Vector2, _type: int, label_txt: String, color: Color, bonus: int) -> void:
	if not is_active:
		return
	_score.add_bonus(bonus)
	_effects.play_pickup_feedback(pos, label_txt, color)


func _on_coin_collected(pos: Vector2, amount: int) -> void:
	if not is_active:
		return
	var run_total: int = _score.add_coins(amount)
	SaveManager.add_coins(amount)
	_hud.call("set_coins", run_total)
	_effects.play_coin_feedback(pos, amount)


func _on_shield_broken(pos: Vector2) -> void:
	if not is_active:
		return
	_effects.spawn_explosion(pos, UIThemeHelper.COL_BLUE, 110.0, 0.45)
