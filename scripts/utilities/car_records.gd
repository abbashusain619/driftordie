extends RefCounted

const SECTION_CAR_RECORDS: String = "car_records"
const MIN_BEST_TIME: float = 10.0
const BEST_TAG_NONE: String = ""
const BEST_TAG_OVERALL: String = "NEW BEST"
const BEST_TAG_CLEAN: String = "CLEAN PB"

var _records: Dictionary = {}


func clear() -> void:
	_records.clear()


func get_record(car_id: String) -> Dictionary:
	var cid: String = car_id if CarCatalog.is_valid_id(car_id) else CarCatalog.DEFAULT_CAR_ID
	if not _records.has(cid):
		return {"best_time": 0.0, "clean_best_time": 0.0, "best_score": 0, "runs": 0}
	var src: Dictionary = _records[cid] as Dictionary
	return {
		"best_time": float(src.get("best_time", 0.0)),
		"clean_best_time": float(src.get("clean_best_time", 0.0)),
		"best_score": int(src.get("best_score", 0)),
		"runs": int(src.get("runs", 0)),
	}


func get_all_records() -> Dictionary:
	var out: Dictionary = {}
	for cid in CarCatalog.get_all_ids():
		out[cid] = get_record(cid)
	return out


func record_run(car_id: String, score: int, survival_time: float, is_clean: bool) -> Dictionary:
	var cid: String = car_id if CarCatalog.is_valid_id(car_id) else CarCatalog.DEFAULT_CAR_ID
	var safe_time: float = maxf(survival_time, 0.0) if is_finite(survival_time) else 0.0
	var safe_score: int = maxi(score, 0)
	var prev: Dictionary = get_record(cid)
	var prev_best: float = float(prev["best_time"])
	var prev_clean: float = float(prev["clean_best_time"])
	var prev_score: int = int(prev["best_score"])
	var prev_runs: int = int(prev["runs"])

	var beat_overall: bool = false
	var beat_clean: bool = false
	var time_best_tag: String = BEST_TAG_NONE
	var next_best: float = prev_best
	var next_clean: float = prev_clean
	if safe_time > MIN_BEST_TIME:
		var new_sec: int = int(floor(safe_time))
		var prev_best_sec: int = int(floor(prev_best))
		var prev_clean_sec: int = int(floor(prev_clean))
		beat_overall = new_sec > prev_best_sec
		beat_clean = is_clean and new_sec > prev_clean_sec
		time_best_tag = BEST_TAG_OVERALL if beat_overall else (BEST_TAG_CLEAN if beat_clean else BEST_TAG_NONE)
		next_best = maxf(prev_best, safe_time)
		next_clean = maxf(prev_clean, safe_time) if is_clean else prev_clean
	_records[cid] = {
		"best_time": next_best,
		"clean_best_time": next_clean,
		"best_score": maxi(prev_score, safe_score),
		"runs": prev_runs + 1,
	}
	return {
		"car_id": cid,
		"prev_best_time": prev_best,
		"prev_clean_best_time": prev_clean,
		"best_time": next_best,
		"clean_best_time": next_clean,
		"beat_overall_time": beat_overall,
		"beat_clean_time": beat_clean,
		"time_best_tag": time_best_tag,
	}


func load_from_config(config: ConfigFile) -> void:
	_records.clear()
	for cid in CarCatalog.get_all_ids():
		var best_t: float = _read_non_neg_float(config, "%s_best_time" % cid)
		var clean_t: float = _read_non_neg_float(config, "%s_clean_best_time" % cid)
		var best_s: int = _read_non_neg_int(config, "%s_best_score" % cid)
		var runs: int = _read_non_neg_int(config, "%s_runs" % cid)
		best_t = maxf(best_t, clean_t)
		if best_t > 0.0 or clean_t > 0.0 or best_s > 0 or runs > 0:
			_records[cid] = {
				"best_time": best_t,
				"clean_best_time": clean_t,
				"best_score": best_s,
				"runs": runs,
			}


func save_to_config(config: ConfigFile) -> void:
	for cid in CarCatalog.get_all_ids():
		if not _records.has(cid):
			continue
		var rec: Dictionary = _records[cid] as Dictionary
		var best_t: float = float(rec.get("best_time", 0.0))
		var clean_t: float = float(rec.get("clean_best_time", 0.0))
		var best_s: int = int(rec.get("best_score", 0))
		var runs: int = int(rec.get("runs", 0))
		if best_t > 0.0 or clean_t > 0.0 or best_s > 0 or runs > 0:
			config.set_value(SECTION_CAR_RECORDS, "%s_best_time" % cid, best_t)
			config.set_value(SECTION_CAR_RECORDS, "%s_clean_best_time" % cid, clean_t)
			config.set_value(SECTION_CAR_RECORDS, "%s_best_score" % cid, best_s)
			config.set_value(SECTION_CAR_RECORDS, "%s_runs" % cid, runs)


func _read_non_neg_float(config: ConfigFile, key: String) -> float:
	var val: Variant = config.get_value(SECTION_CAR_RECORDS, key, 0.0)
	var t: int = typeof(val)
	if t != TYPE_INT and t != TYPE_FLOAT:
		return 0.0
	var f: float = float(val)
	return maxf(f, 0.0) if is_finite(f) else 0.0


func _read_non_neg_int(config: ConfigFile, key: String) -> int:
	var val: Variant = config.get_value(SECTION_CAR_RECORDS, key, 0)
	var t: int = typeof(val)
	if t != TYPE_INT and t != TYPE_FLOAT:
		return 0
	return maxi(int(val), 0)


static func format_garage_best(rec: Dictionary) -> Dictionary:
	var best_t: float = maxf(float(rec.get("best_time", 0.0)), 0.0)
	var clean_t: float = maxf(float(rec.get("clean_best_time", 0.0)), 0.0)
	var best_sec: int = int(floor(best_t))
	var clean_sec: int = int(floor(clean_t))
	if best_t <= 0.0:
		return {"text": "BEST --:--", "color": UIThemeHelper.COL_MUTED}
	if clean_t > 0.0 and clean_sec >= best_sec:
		return {"text": "BEST %s  (CLEAN)" % UIThemeHelper.format_time(clean_t), "color": UIThemeHelper.COL_GREEN}
	if clean_t > 0.0:
		return {"text": "CLEAN %s  |  ANY %s" % [UIThemeHelper.format_time(clean_t), UIThemeHelper.format_time(best_t)], "color": UIThemeHelper.COL_GOLD}
	return {"text": "BEST %s  (ANY)" % UIThemeHelper.format_time(best_t), "color": UIThemeHelper.COL_GOLD}
