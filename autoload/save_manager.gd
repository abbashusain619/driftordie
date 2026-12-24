extends Node

const SAVE_PATH: String = "user://save_data.dat"
const SAVE_TMP_PATH: String = "user://save_data.dat.tmp"
const LEGACY_SAVE_PATH: String = "user://save_data.cfg"
const LEGACY_SAVE_TMP_PATH: String = "user://save_data.cfg.tmp"
const CONTROL_TOUCH_HALVES: String = "touch_halves"
const CONTROL_ANALOG_STICK: String = "analog_stick"
const CarRecords = preload("res://scripts/utilities/car_records.gd")
const SecurityConfig = preload("res://scripts/services/security_config.gd")
const SecurityGuard = preload("res://scripts/services/security_guard.gd")
const SaveCrypto = preload("res://scripts/services/save_crypto.gd")
const MAX_STORED_TOKENS: int = 64
const _S_STATS: String = "stats"
const _S_SETTINGS: String = "settings"
const _S_GARAGE: String = "garage"
const _S_SHOP: String = "shop"

var high_score: int = 0
var best_time: float = 0.0
var total_kills: int = 0
var best_combo: int = 1
var total_coins_earned: int = 0
var selected_car: String = CarCatalog.DEFAULT_CAR_ID
var unlocked_cars: PackedStringArray = PackedStringArray([CarCatalog.DEFAULT_CAR_ID])
var selected_arena: String = ArenaCatalog.DEFAULT_ARENA_ID
var unlocked_arenas: PackedStringArray = PackedStringArray([ArenaCatalog.DEFAULT_ARENA_ID])
var ads_removed: bool = false
var control_mode: String = CONTROL_TOUCH_HALVES
var sfx_enabled: bool = true
var sfx_volume: float = 0.85
var screen_shake_enabled: bool = true
var haptics_enabled: bool = true
var head_start_shield_armed: bool = false
var tamper_detected: bool = false
var _mem_mask: int = 0
var _mem_salt: int = 0
var _coins_xor: int = 0
var _coins_tag: int = 0
var _coins_dirty: bool = false
var _settings_dirty: bool = false
var _processed_token_hashes: PackedStringArray = PackedStringArray()
var _shop_ad_timestamps: PackedInt64Array = PackedInt64Array()
var _car_records: RefCounted = CarRecords.new()
var _cached_master_key: PackedByteArray = PackedByteArray()

var coins: int:
	get: return _get_coins()
	set(value): _set_coins(value, true)

func _init() -> void:
	var rnd: PackedByteArray = Crypto.new().generate_random_bytes(8)
	_mem_mask = rnd.decode_u32(0) & 0x7FFFFFFF
	_mem_salt = rnd.decode_u32(4) & 0x7FFFFFFF
	_set_coins(0, false)

func _ready() -> void:
	load_data()

func _compute_mem_tag(val: int) -> int:
	return ((val * 1103515245 + _mem_salt) ^ (_mem_mask >> 1)) & 0x7FFFFFFF

func _set_coins(val: int, sync_earned: bool) -> void:
	var clamped: int = clampi(val, 0, SecurityConfig.MAX_COINS)
	_coins_xor = clamped ^ _mem_mask
	_coins_tag = _compute_mem_tag(clamped)
	if sync_earned:
		total_coins_earned = maxi(total_coins_earned, clamped)

func _get_coins() -> int:
	var val: int = _coins_xor ^ _mem_mask
	if val < 0 or val > SecurityConfig.MAX_COINS or _coins_tag != _compute_mem_tag(val):
		tamper_detected = true
		_set_coins(0, false)
		return 0
	return val

func _get_master_key() -> PackedByteArray:
	if _cached_master_key.size() != SaveCrypto.KEY_SIZE:
		_cached_master_key = SaveCrypto.derive_master_key(SecurityGuard.get_device_key_hex())
	return _cached_master_key

func _reset_all_to_defaults() -> void:
	high_score = 0; best_time = 0.0; total_kills = 0; best_combo = 1
	total_coins_earned = 0; _set_coins(0, false)
	selected_car = CarCatalog.DEFAULT_CAR_ID; unlocked_cars = PackedStringArray([CarCatalog.DEFAULT_CAR_ID])
	selected_arena = ArenaCatalog.DEFAULT_ARENA_ID; unlocked_arenas = PackedStringArray([ArenaCatalog.DEFAULT_ARENA_ID])
	ads_removed = false; control_mode = CONTROL_TOUCH_HALVES
	sfx_enabled = true; sfx_volume = 0.85; screen_shake_enabled = true; haptics_enabled = true
	head_start_shield_armed = false
	_processed_token_hashes = PackedStringArray(); _shop_ad_timestamps = PackedInt64Array()
	_car_records.clear(); _coins_dirty = false; _settings_dirty = false

func load_data() -> void:
	tamper_detected = false
	if FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_TMP_PATH):
		var config: ConfigFile = _load_encrypted_config()
		if config == null:
			tamper_detected = true; _reset_all_to_defaults(); return
		_apply_config(config, false)
		return
	if FileAccess.file_exists(LEGACY_SAVE_PATH) or FileAccess.file_exists(LEGACY_SAVE_TMP_PATH):
		var legacy: ConfigFile = ConfigFile.new()
		var err: Error = legacy.load(LEGACY_SAVE_PATH)
		if err != OK: err = legacy.load(LEGACY_SAVE_TMP_PATH)
		if err != OK: _reset_all_to_defaults(); return
		_apply_config(legacy, true)
		save_data()
		_remove_file(LEGACY_SAVE_PATH); _remove_file(LEGACY_SAVE_TMP_PATH)
		return
	_car_records.clear()

func _load_encrypted_config() -> ConfigFile:
	var key: PackedByteArray = _get_master_key()
	for path in [SAVE_PATH, SAVE_TMP_PATH]:
		if not FileAccess.file_exists(path): continue
		var res: Dictionary = SaveCrypto.unseal(FileAccess.get_file_as_bytes(path), key)
		if not bool(res["ok"]): continue
		var cfg: ConfigFile = ConfigFile.new()
		if cfg.parse(str(res["text"])) == OK: return cfg
	return null

func _apply_config(config: ConfigFile, is_legacy: bool) -> void:
	high_score = maxi(_read_int(config, _S_STATS, "high_score", 0), 0)
	best_time = maxf(_read_float(config, _S_STATS, "best_time", 0.0), 0.0)
	total_kills = maxi(_read_int(config, _S_STATS, "total_kills", 0), 0)
	best_combo = maxi(_read_int(config, _S_STATS, "best_combo", 1), 1)
	var loaded_coins: int = clampi(_read_int(config, _S_STATS, "coins", 0), 0, SecurityConfig.MAX_COINS)
	var loaded_earned: int = clampi(_read_int(config, _S_STATS, "total_coins_earned", 0), 0, SecurityConfig.MAX_COINS)
	if is_legacy:
		loaded_coins = mini(loaded_coins, SecurityConfig.LEGACY_MIGRATION_MAX_COINS)
		loaded_earned = mini(maxi(loaded_earned, loaded_coins), SecurityConfig.MAX_COINS)
	elif loaded_earned > 0:
		loaded_coins = mini(loaded_coins, loaded_earned)
	total_coins_earned = loaded_earned
	_set_coins(loaded_coins, false)
	unlocked_cars = _read_str_list(config, _S_GARAGE, "unlocked_cars", CarCatalog.DEFAULT_CAR_ID, CarCatalog.is_valid_id)
	var cid: String = _read_str(config, _S_GARAGE, "selected_car", CarCatalog.DEFAULT_CAR_ID)
	selected_car = cid if (CarCatalog.is_valid_id(cid) and cid in unlocked_cars) else CarCatalog.DEFAULT_CAR_ID
	var mode: String = _read_str(config, _S_SETTINGS, "control_mode", CONTROL_TOUCH_HALVES)
	control_mode = mode if (mode == CONTROL_TOUCH_HALVES or mode == CONTROL_ANALOG_STICK) else CONTROL_TOUCH_HALVES
	unlocked_arenas = _read_str_list(config, _S_SETTINGS, "unlocked_arenas", ArenaCatalog.DEFAULT_ARENA_ID, ArenaCatalog.is_valid_id)
	var aid: String = _read_str(config, _S_SETTINGS, "selected_arena", ArenaCatalog.DEFAULT_ARENA_ID)
	selected_arena = aid if (ArenaCatalog.is_valid_id(aid) and aid in unlocked_arenas) else ArenaCatalog.DEFAULT_ARENA_ID
	ads_removed = false if is_legacy else _read_bool(config, _S_SHOP, "ads_removed", false)
	_processed_token_hashes = _read_raw_str_array(config, _S_SHOP, "processed_tokens", MAX_STORED_TOKENS) if not is_legacy else PackedStringArray()
	_shop_ad_timestamps = _read_int64_array(config, _S_SHOP, "shop_ad_timestamps") if not is_legacy else PackedInt64Array()
	sfx_enabled = _read_bool(config, _S_SETTINGS, "sfx_enabled", true)
	sfx_volume = clampf(_read_float(config, _S_SETTINGS, "sfx_volume", 0.85), 0.0, 1.0)
	screen_shake_enabled = _read_bool(config, _S_SETTINGS, "screen_shake_enabled", true)
	haptics_enabled = _read_bool(config, _S_SETTINGS, "haptics_enabled", true)
	_car_records.load_from_config(config)
	_coins_dirty = false; _settings_dirty = false

func _read_str_list(config: ConfigFile, s: String, k: String, def_id: String, validator: Callable) -> PackedStringArray:
	var raw: Variant = config.get_value(s, k, PackedStringArray([def_id]))
	var out: PackedStringArray = PackedStringArray([def_id])
	if typeof(raw) == TYPE_PACKED_STRING_ARRAY or typeof(raw) == TYPE_ARRAY:
		for item in raw:
			if typeof(item) == TYPE_STRING and bool(validator.call(str(item))) and not (str(item) in out): out.append(str(item))
	return out

func _read_raw_str_array(config: ConfigFile, s: String, k: String, cap: int) -> PackedStringArray:
	var raw: Variant = config.get_value(s, k, PackedStringArray())
	var out: PackedStringArray = PackedStringArray()
	if typeof(raw) == TYPE_PACKED_STRING_ARRAY or typeof(raw) == TYPE_ARRAY:
		for item in raw:
			if typeof(item) == TYPE_STRING and not str(item).is_empty() and not (str(item) in out): out.append(str(item))
	return out.slice(out.size() - cap, out.size()) if out.size() > cap else out

func _read_int64_array(config: ConfigFile, s: String, k: String) -> PackedInt64Array:
	var raw: Variant = config.get_value(s, k, PackedInt64Array())
	var out: PackedInt64Array = PackedInt64Array()
	if typeof(raw) == TYPE_PACKED_INT64_ARRAY or typeof(raw) == TYPE_ARRAY:
		for item in raw:
			if typeof(item) == TYPE_INT or typeof(item) == TYPE_FLOAT: out.append(int(item))
	return out

func _read_str(config: ConfigFile, s: String, k: String, fb: String) -> String:
	var v: Variant = config.get_value(s, k, fb)
	return str(v) if typeof(v) == TYPE_STRING else fb

func _read_int(config: ConfigFile, s: String, k: String, fb: int) -> int:
	var v: Variant = config.get_value(s, k, fb)
	return int(v) if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) else fb

func _read_float(config: ConfigFile, s: String, k: String, fb: float) -> float:
	var v: Variant = config.get_value(s, k, fb)
	return float(v) if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) else fb

func _read_bool(config: ConfigFile, s: String, k: String, fb: bool) -> bool:
	var v: Variant = config.get_value(s, k, fb)
	return bool(v) if typeof(v) == TYPE_BOOL else fb

func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func save_data() -> bool:
	if not SecurityGuard.is_integrity_valid():
		tamper_detected = true; return false
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(_S_STATS, "high_score", high_score); cfg.set_value(_S_STATS, "best_time", best_time)
	cfg.set_value(_S_STATS, "total_kills", total_kills); cfg.set_value(_S_STATS, "best_combo", best_combo)
	cfg.set_value(_S_STATS, "coins", _get_coins()); cfg.set_value(_S_STATS, "total_coins_earned", total_coins_earned)
	cfg.set_value(_S_GARAGE, "selected_car", selected_car); cfg.set_value(_S_GARAGE, "unlocked_cars", unlocked_cars)
	cfg.set_value(_S_SETTINGS, "control_mode", control_mode)
	cfg.set_value(_S_SETTINGS, "selected_arena", selected_arena); cfg.set_value(_S_SETTINGS, "unlocked_arenas", unlocked_arenas)
	cfg.set_value(_S_SETTINGS, "sfx_enabled", sfx_enabled); cfg.set_value(_S_SETTINGS, "sfx_volume", sfx_volume)
	cfg.set_value(_S_SETTINGS, "screen_shake_enabled", screen_shake_enabled); cfg.set_value(_S_SETTINGS, "haptics_enabled", haptics_enabled)
	cfg.set_value(_S_SHOP, "ads_removed", ads_removed)
	cfg.set_value(_S_SHOP, "processed_tokens", _processed_token_hashes)
	cfg.set_value(_S_SHOP, "shop_ad_timestamps", _shop_ad_timestamps)
	_car_records.save_to_config(cfg)
	var blob: PackedByteArray = SaveCrypto.seal(cfg.encode_to_text(), _get_master_key())
	if blob.is_empty(): push_error("SaveManager: failed to encrypt save payload"); return false
	if not _write_bytes(SAVE_TMP_PATH, blob): push_error("SaveManager: failed to save temp file"); return false
	var rename_err: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_TMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	if rename_err != OK and not _write_bytes(SAVE_PATH, blob):
		push_error("SaveManager: failed to commit save file (%d)" % rename_err); return false
	_coins_dirty = false; _settings_dirty = false
	return true

func _write_bytes(path: String, data: PackedByteArray) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null: return false
	f.store_buffer(data); var err: Error = f.get_error(); f.close()
	return err == OK

func add_coins(amount: int, save_immediately: bool = false) -> bool:
	var gain: int = maxi(amount, 0)
	if gain <= 0: return false
	var prev_coins: int = _get_coins(); var prev_earned: int = total_coins_earned; var prev_dirty: bool = _coins_dirty
	_set_coins(prev_coins + gain, false); total_coins_earned = clampi(prev_earned + gain, 0, SecurityConfig.MAX_COINS)
	_coins_dirty = true
	if save_immediately and not save_data():
		_set_coins(prev_coins, false); total_coins_earned = prev_earned; _coins_dirty = prev_dirty; return false
	GameEvents.wallet_changed.emit(_get_coins()); return true

func spend_coins(amount: int, save_immediately: bool = true) -> bool:
	var cur: int = _get_coins()
	if amount <= 0 or cur < amount: return false
	var prev_dirty: bool = _coins_dirty
	_set_coins(cur - amount, false); _coins_dirty = true
	if save_immediately and not save_data():
		_set_coins(cur, false); _coins_dirty = prev_dirty; return false
	GameEvents.wallet_changed.emit(_get_coins()); return true

func has_processed_purchase_token(token: String) -> bool:
	return not token.is_empty() and SaveCrypto.hash_token(token) in _processed_token_hashes

func record_processed_purchase_token(token: String, save_immediately: bool = true) -> bool:
	if token.is_empty(): return false
	var h: String = SaveCrypto.hash_token(token)
	if h in _processed_token_hashes: return true
	var prev: PackedStringArray = _processed_token_hashes.duplicate()
	_processed_token_hashes.append(h)
	if _processed_token_hashes.size() > MAX_STORED_TOKENS:
		_processed_token_hashes = _processed_token_hashes.slice(_processed_token_hashes.size() - MAX_STORED_TOKENS, _processed_token_hashes.size())
	if save_immediately and not save_data(): _processed_token_hashes = prev; return false
	return true

func grant_purchased_coins(token: String, amount: int) -> bool:
	if token.is_empty() or amount <= 0 or has_processed_purchase_token(token): return false
	var prev_coins: int = _get_coins(); var prev_earned: int = total_coins_earned
	var prev_dirty: bool = _coins_dirty; var prev_tokens: PackedStringArray = _processed_token_hashes.duplicate()
	_set_coins(prev_coins + amount, false); total_coins_earned = clampi(prev_earned + amount, 0, SecurityConfig.MAX_COINS)
	_coins_dirty = true; _processed_token_hashes.append(SaveCrypto.hash_token(token))
	if _processed_token_hashes.size() > MAX_STORED_TOKENS:
		_processed_token_hashes = _processed_token_hashes.slice(_processed_token_hashes.size() - MAX_STORED_TOKENS, _processed_token_hashes.size())
	if not save_data():
		_set_coins(prev_coins, false); total_coins_earned = prev_earned
		_coins_dirty = prev_dirty; _processed_token_hashes = prev_tokens; return false
	GameEvents.wallet_changed.emit(_get_coins()); return true

func get_shop_ad_status(now_unix: int = -1) -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system()) if now_unix < 0 else now_unix
	var kept: PackedInt64Array = PackedInt64Array()
	var latest: int = 0
	for ts in _shop_ad_timestamps:
		if ts <= now + 60 and now - ts < SecurityConfig.SHOP_AD_WINDOW_SEC:
			kept.append(ts); if ts > latest: latest = ts
	_shop_ad_timestamps = kept
	var cd: int = maxi(0, SecurityConfig.SHOP_AD_COOLDOWN_SEC - (now - latest)) if latest > 0 else 0
	var used: int = kept.size()
	return {"allowed": used < SecurityConfig.SHOP_AD_DAILY_LIMIT and cd == 0, "cooldown_remaining": cd, "used_today": used, "daily_limit": SecurityConfig.SHOP_AD_DAILY_LIMIT}

func record_shop_ad_reward(now_unix: int = -1) -> bool:
	var now: int = int(Time.get_unix_time_from_system()) if now_unix < 0 else now_unix
	get_shop_ad_status(now)
	var prev: PackedInt64Array = _shop_ad_timestamps.duplicate()
	_shop_ad_timestamps.append(now)
	if not save_data(): _shop_ad_timestamps = prev; return false
	return true

func flush_pending() -> void:
	if _coins_dirty or _settings_dirty: save_data()
func flush_coins() -> void: flush_pending()
func is_car_unlocked(car_id: String) -> bool: return car_id in unlocked_cars
func has_affordable_locked_car() -> bool:
	var cur: int = _get_coins()
	for cid in CarCatalog.get_all_ids():
		if not is_car_unlocked(cid) and cur >= int(CarCatalog.get_car(cid)["price"]): return true
	return false
func select_car(car_id: String) -> bool:
	if not CarCatalog.is_valid_id(car_id) or not is_car_unlocked(car_id): return false
	selected_car = car_id; save_data()
	GameEvents.car_selected.emit(selected_car); GameEvents.settings_changed.emit(); return true
func buy_car(car_id: String) -> bool:
	if not CarCatalog.is_valid_id(car_id) or is_car_unlocked(car_id): return false
	var price: int = int(CarCatalog.get_car(car_id)["price"]); var cur: int = _get_coins()
	if cur < price: return false
	var prev_unlocked: PackedStringArray = unlocked_cars.duplicate(); var prev_sel: String = selected_car
	_set_coins(cur - price, false); unlocked_cars.append(car_id); selected_car = car_id
	if not save_data(): _set_coins(cur, false); unlocked_cars = prev_unlocked; selected_car = prev_sel; return false
	GameEvents.car_selected.emit(selected_car); GameEvents.wallet_changed.emit(_get_coins()); GameEvents.settings_changed.emit(); return true
func is_arena_unlocked(arena_id: String) -> bool: return arena_id in unlocked_arenas
func set_selected_arena(arena_id: String) -> bool:
	if not ArenaCatalog.is_valid_id(arena_id) or not is_arena_unlocked(arena_id): return false
	selected_arena = arena_id; save_data()
	GameEvents.arena_selected.emit(selected_arena); GameEvents.settings_changed.emit(); return true
func buy_arena(arena_id: String) -> bool:
	if not ArenaCatalog.is_valid_id(arena_id) or is_arena_unlocked(arena_id): return false
	var price: int = int(ArenaCatalog.get_arena(arena_id)["price"]); var cur: int = _get_coins()
	if cur < price: return false
	var prev_unlocked: PackedStringArray = unlocked_arenas.duplicate(); var prev_sel: String = selected_arena
	_set_coins(cur - price, false); unlocked_arenas.append(arena_id); selected_arena = arena_id
	if not save_data(): _set_coins(cur, false); unlocked_arenas = prev_unlocked; selected_arena = prev_sel; return false
	GameEvents.arena_selected.emit(selected_arena); GameEvents.wallet_changed.emit(_get_coins()); GameEvents.settings_changed.emit(); return true
func set_ads_removed(removed: bool) -> bool:
	var prev: bool = ads_removed; ads_removed = removed
	if not save_data(): ads_removed = prev; return false
	GameEvents.settings_changed.emit(); return true
func get_car_record(car_id: String) -> Dictionary: return _car_records.get_record(car_id)
func get_all_car_records() -> Dictionary: return _car_records.get_all_records()
func clear_car_records() -> void: _car_records.clear()
func record_run_detailed(score: int, survival_time: float, kills: int, max_combo: int, car_id: String = "", is_clean: bool = true) -> Dictionary:
	var is_new_best: bool = score > high_score
	if is_new_best: high_score = maxi(score, 0)
	if survival_time > best_time: best_time = maxf(survival_time, 0.0)
	total_kills += maxi(kills, 0)
	if max_combo > best_combo: best_combo = maxi(max_combo, 1)
	var car_res: Dictionary = _car_records.record_run(selected_car if car_id.is_empty() else car_id, score, survival_time, is_clean)
	save_data(); return {"is_new_best": is_new_best, "car_record": car_res}
func record_run(score: int, survival_time: float, kills: int, max_combo: int, car_id: String = "", is_clean: bool = true) -> bool:
	return bool(record_run_detailed(score, survival_time, kills, max_combo, car_id, is_clean)["is_new_best"])
func set_control_mode(mode: String) -> void:
	if mode != CONTROL_TOUCH_HALVES and mode != CONTROL_ANALOG_STICK: return
	control_mode = mode; save_data(); GameEvents.control_mode_changed.emit(control_mode); GameEvents.settings_changed.emit()
func set_sfx_enabled(enabled: bool) -> void: sfx_enabled = enabled; save_data(); GameEvents.settings_changed.emit()
func set_sfx_volume(volume: float, save_immediately: bool = true) -> void:
	sfx_volume = clampf(volume, 0.0, 1.0); _settings_dirty = true
	if save_immediately: save_data()
	GameEvents.settings_changed.emit()
func set_screen_shake_enabled(enabled: bool) -> void: screen_shake_enabled = enabled; save_data(); GameEvents.settings_changed.emit()
func set_haptics_enabled(enabled: bool) -> void: haptics_enabled = enabled; save_data(); GameEvents.settings_changed.emit()
func reset_stats() -> void:
	high_score = 0; best_time = 0.0; total_kills = 0; best_combo = 1
	_car_records.clear(); save_data(); GameEvents.settings_changed.emit()
