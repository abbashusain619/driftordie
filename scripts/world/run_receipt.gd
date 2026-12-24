extends RefCounted

const POWERUP_HEAD_START_SHIELD: String = "head_start_shield"
const POWERUP_LABELS: Dictionary = {
	POWERUP_HEAD_START_SHIELD: "SHIELD",
}

var car_id: String = CarCatalog.DEFAULT_CAR_ID
var pre_powerups: PackedStringArray = PackedStringArray()


func start_run(selected_car_id: String) -> void:
	car_id = selected_car_id if CarCatalog.is_valid_id(selected_car_id) else CarCatalog.DEFAULT_CAR_ID
	pre_powerups = PackedStringArray()


func add_pre_powerup(powerup_id: String) -> void:
	var cleaned: String = powerup_id.strip_edges().to_lower()
	if cleaned.is_empty() or cleaned in pre_powerups:
		return
	pre_powerups.append(cleaned)


func is_clean_run(revives_used: int) -> bool:
	return maxi(revives_used, 0) == 0 and pre_powerups.is_empty()


func build_payload(time_best_tag: String = "") -> Dictionary:
	return {
		"car_id": car_id,
		"pre_powerups": pre_powerups.duplicate(),
		"time_best_tag": time_best_tag,
	}


static func sanitize_powerups(raw: Variant) -> PackedStringArray:
	var cleaned: PackedStringArray = PackedStringArray()
	if typeof(raw) != TYPE_PACKED_STRING_ARRAY and typeof(raw) != TYPE_ARRAY:
		return cleaned
	for item in raw:
		if typeof(item) == TYPE_STRING:
			var key: String = str(item).strip_edges().to_lower()
			if not key.is_empty() and not (key in cleaned):
				cleaned.append(key)
	return cleaned


static func format_powerup_tags(powerups: PackedStringArray) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for raw_id in powerups:
		var key: String = raw_id.strip_edges().to_lower()
		if key.is_empty():
			continue
		var label: String = str(POWERUP_LABELS[key]) if POWERUP_LABELS.has(key) else key.to_upper().replace("_", " ")
		parts.append("+%s" % label)
	return " ".join(parts)


static func format_run_tag(revives_used: int, powerups: PackedStringArray = PackedStringArray()) -> Dictionary:
	var revives: int = maxi(revives_used, 0)
	var p_tags: String = format_powerup_tags(powerups)
	if revives == 0 and p_tags.is_empty():
		return {"text": "CLEAN RUN", "color": UIThemeHelper.COL_GREEN}
	if revives == 0:
		return {"text": "ASSISTED  |  %s" % p_tags, "color": UIThemeHelper.COL_BLUE.lightened(0.32)}
	if p_tags.is_empty():
		return {"text": "REVIVED x%d" % revives, "color": UIThemeHelper.COL_GOLD}
	return {"text": "REVIVED x%d  |  %s" % [revives, p_tags], "color": UIThemeHelper.COL_GOLD}
