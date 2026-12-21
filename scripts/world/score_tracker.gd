class_name ScoreTracker
extends RefCounted

const COMBO_WINDOW: float = 4.5
const MAX_COMBO: int = 8
const SURVIVAL_PTS_PER_SEC: float = 10.0

var score_float: float = 0.0
var last_score_int: int = -1
var kills: int = 0
var run_coins: int = 0
var combo: int = 1
var max_combo: int = 1
var combo_timer: float = 0.0


func reset() -> void:
	score_float = 0.0
	last_score_int = -1
	kills = 0
	run_coins = 0
	combo = 1
	max_combo = 1
	combo_timer = 0.0


func tick(delta: float, is_boosting: bool) -> Dictionary:
	var rate_mult: float = 2.0 if is_boosting else 1.0
	score_float += delta * SURVIVAL_PTS_PER_SEC * rate_mult
	var score_int: int = get_score()
	var score_updated: bool = score_int != last_score_int
	if score_updated:
		last_score_int = score_int

	var combo_active: bool = false
	if combo_timer > 0.0:
		combo_timer = maxf(combo_timer - delta, 0.0)
		if combo_timer <= 0.0:
			combo = 1
		combo_active = true

	return {
		"score_changed": score_updated,
		"score": score_int,
		"combo_active": combo_active,
		"combo": combo,
		"combo_ratio": get_combo_ratio(),
	}


func record_combo_kill(base_points: int) -> int:
	kills += 1
	combo = mini(combo + 1, MAX_COMBO)
	max_combo = maxi(max_combo, combo)
	combo_timer = COMBO_WINDOW
	var pts: int = base_points * combo
	score_float += float(pts)
	return pts


func record_flat_kill(base_points: int) -> int:
	kills += 1
	score_float += float(base_points)
	return base_points


func add_bonus(points: int) -> void:
	score_float += float(maxi(points, 0))


func add_coins(amount: int) -> int:
	run_coins += maxi(amount, 0)
	return run_coins


func get_score() -> int:
	return int(floor(score_float))


func get_combo_ratio() -> float:
	if COMBO_WINDOW <= 0.0:
		return 0.0
	return clampf(combo_timer / COMBO_WINDOW, 0.0, 1.0)
