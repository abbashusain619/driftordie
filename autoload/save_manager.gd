extends Node

const SAVE_PATH: String = "user://save_data.cfg"
const CONTROL_TOUCH_HALVES: String = "touch_halves"
const CONTROL_ANALOG_STICK: String = "analog_stick"

const _SECTION_STATS: String = "stats"
const _SECTION_SETTINGS: String = "settings"

var high_score: int = 0
var best_time: float = 0.0
var total_kills: int = 0
var best_combo: int = 1

var control_mode: String = CONTROL_TOUCH_HALVES
var sfx_enabled: bool = true
var sfx_volume: float = 0.85
var screen_shake_enabled: bool = true
var haptics_enabled: bool = true


func _ready() -> void:
	load_data()


func load_data() -> void:
	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(SAVE_PATH)
	if err != OK:
		return

	high_score = maxi(_read_int(config, _SECTION_STATS, "high_score", 0), 0)
	best_time = maxf(_read_float(config, _SECTION_STATS, "best_time", 0.0), 0.0)
	total_kills = maxi(_read_int(config, _SECTION_STATS, "total_kills", 0), 0)
	best_combo = maxi(_read_int(config, _SECTION_STATS, "best_combo", 1), 1)

	var raw_mode_val: Variant = config.get_value(_SECTION_SETTINGS, "control_mode", CONTROL_TOUCH_HALVES)
	var raw_mode: String = raw_mode_val if typeof(raw_mode_val) == TYPE_STRING else CONTROL_TOUCH_HALVES
	if raw_mode == CONTROL_TOUCH_HALVES or raw_mode == CONTROL_ANALOG_STICK:
		control_mode = raw_mode
	else:
		control_mode = CONTROL_TOUCH_HALVES

	sfx_enabled = _read_bool(config, _SECTION_SETTINGS, "sfx_enabled", true)
	sfx_volume = clampf(_read_float(config, _SECTION_SETTINGS, "sfx_volume", 0.85), 0.0, 1.0)
	screen_shake_enabled = _read_bool(config, _SECTION_SETTINGS, "screen_shake_enabled", true)
	haptics_enabled = _read_bool(config, _SECTION_SETTINGS, "haptics_enabled", true)


func _read_int(config: ConfigFile, section: String, key: String, fallback: int) -> int:
	var val: Variant = config.get_value(section, key, fallback)
	var t: int = typeof(val)
	if t == TYPE_INT or t == TYPE_FLOAT:
		return int(val)
	return fallback


func _read_float(config: ConfigFile, section: String, key: String, fallback: float) -> float:
	var val: Variant = config.get_value(section, key, fallback)
	var t: int = typeof(val)
	if t == TYPE_INT or t == TYPE_FLOAT:
		return float(val)
	return fallback


func _read_bool(config: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var val: Variant = config.get_value(section, key, fallback)
	if typeof(val) == TYPE_BOOL:
		return bool(val)
	return fallback


func save_data() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(_SECTION_STATS, "high_score", high_score)
	config.set_value(_SECTION_STATS, "best_time", best_time)
	config.set_value(_SECTION_STATS, "total_kills", total_kills)
	config.set_value(_SECTION_STATS, "best_combo", best_combo)

	config.set_value(_SECTION_SETTINGS, "control_mode", control_mode)
	config.set_value(_SECTION_SETTINGS, "sfx_enabled", sfx_enabled)
	config.set_value(_SECTION_SETTINGS, "sfx_volume", sfx_volume)
	config.set_value(_SECTION_SETTINGS, "screen_shake_enabled", screen_shake_enabled)
	config.set_value(_SECTION_SETTINGS, "haptics_enabled", haptics_enabled)
	config.save(SAVE_PATH)


func record_run(score: int, survival_time: float, kills: int, max_combo: int) -> bool:
	var is_new_best: bool = score > high_score
	if is_new_best:
		high_score = maxi(score, 0)
	if survival_time > best_time:
		best_time = maxf(survival_time, 0.0)
	total_kills += maxi(kills, 0)
	if max_combo > best_combo:
		best_combo = maxi(max_combo, 1)
	save_data()
	return is_new_best


func set_control_mode(mode: String) -> void:
	if mode != CONTROL_TOUCH_HALVES and mode != CONTROL_ANALOG_STICK:
		return
	control_mode = mode
	save_data()
	GameEvents.control_mode_changed.emit(control_mode)
	GameEvents.settings_changed.emit()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	save_data()
	GameEvents.settings_changed.emit()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = clampf(volume, 0.0, 1.0)
	save_data()
	GameEvents.settings_changed.emit()


func set_screen_shake_enabled(enabled: bool) -> void:
	screen_shake_enabled = enabled
	save_data()
	GameEvents.settings_changed.emit()


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	save_data()
	GameEvents.settings_changed.emit()


func reset_stats() -> void:
	high_score = 0
	best_time = 0.0
	total_kills = 0
	best_combo = 1
	save_data()
	GameEvents.settings_changed.emit()
