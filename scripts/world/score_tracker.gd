class_name ScoreTracker
extends RefCounted

const SecurityConfig = preload("res://scripts/services/security_config.gd")
const COMBO_WINDOW: float = 4.5
const MAX_COMBO: int = 8
const SURVIVAL_PTS_PER_SEC: float = 10.0
const MAX_SINGLE_COIN_GAIN: int = 25

var score_float: float = 0.0
var last_score_int: int = -1
var kills: int = 0
var combo: int = 1
var max_combo: int = 1
var combo_timer: float = 0.0

var _mem_mask: int = 0
var _mem_salt: int = 0
var _run_coins_xor: int = 0
var _run_coins_tag: int = 0
var _kills_shadow: int = 0
var _score_shadow_int: int = 0

var run_coins: int:
	get:
		return _get_run_coins()
	set(value):
		_set_run_coins(value)


func _init() -> void:
	var rnd: PackedByteArray = Crypto.new().generate_random_bytes(8)
	_mem_mask = rnd.decode_u32(0) & 0x7FFFFFFF
	_mem_salt = rnd.decode_u32(4) & 0x7FFFFFFF
	_kills_shadow = 0 ^ _mem_mask
	_sync_score_shadow()
	_set_run_coins(0)


func _compute_tag(val: int) -> int:
	return ((val * 1103515245 + _mem_salt) ^ (_mem_mask >> 1)) & 0x7FFFFFFF


func _set_run_coins(val: int) -> void:
	var clamped: int = clampi(val, 0, SecurityConfig.MAX_COINS)
	_run_coins_xor = clamped ^ _mem_mask
	_run_coins_tag = _compute_tag(clamped)


func _get_run_coins() -> int:
	var val: int = _run_coins_xor ^ _mem_mask
	if val < 0 or val > SecurityConfig.MAX_COINS or _run_coins_tag != _compute_tag(val):
		_set_run_coins(0)
		return 0
	return val


func _sync_score_shadow() -> void:
	_score_shadow_int = maxi(int(floor(score_float)), 0) ^ _mem_mask


func _verify_score_shadow() -> void:
	var expected: int = _score_shadow_int ^ _mem_mask
	var actual: int = int(floor(score_float))
	if not is_finite(score_float) or actual < 0 or actual != expected:
		score_float = float(maxi(expected, 0))


func _verify_kills_shadow() -> void:
	var expected: int = _kills_shadow ^ _mem_mask
	if kills != expected or kills < 0:
		kills = maxi(expected, 0)


func reset() -> void:
	score_float = 0.0
	_sync_score_shadow()
	last_score_int = -1
	kills = 0
	_kills_shadow = 0 ^ _mem_mask
	_set_run_coins(0)
	combo = 1
	max_combo = 1
	combo_timer = 0.0


func tick(delta: float, is_boosting: bool) -> Dictionary:
	_verify_score_shadow()
	var rate_mult: float = 2.0 if is_boosting else 1.0
	score_float += maxf(delta, 0.0) * SURVIVAL_PTS_PER_SEC * rate_mult
	_sync_score_shadow()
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
	_verify_kills_shadow()
	_verify_score_shadow()
	kills += 1
	_kills_shadow = kills ^ _mem_mask
	combo = mini(combo + 1, MAX_COMBO)
	max_combo = maxi(max_combo, combo)
	combo_timer = COMBO_WINDOW
	var pts: int = maxi(base_points, 0) * combo
	score_float += float(pts)
	_sync_score_shadow()
	return pts


func record_flat_kill(base_points: int) -> int:
	_verify_kills_shadow()
	_verify_score_shadow()
	kills += 1
	_kills_shadow = kills ^ _mem_mask
	var pts: int = maxi(base_points, 0)
	score_float += float(pts)
	_sync_score_shadow()
	return pts


func add_bonus(points: int) -> void:
	_verify_score_shadow()
	score_float += float(maxi(points, 0))
	_sync_score_shadow()


func add_coins(amount: int) -> int:
	var clamped: int = clampi(amount, 0, MAX_SINGLE_COIN_GAIN)
	var next_total: int = _get_run_coins() + clamped
	_set_run_coins(next_total)
	return _get_run_coins()


func get_score() -> int:
	_verify_score_shadow()
	return int(floor(score_float))


func get_combo_ratio() -> float:
	if COMBO_WINDOW <= 0.0:
		return 0.0
	return clampf(combo_timer / COMBO_WINDOW, 0.0, 1.0)
