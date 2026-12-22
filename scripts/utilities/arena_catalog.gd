class_name ArenaCatalog
extends RefCounted

const DEFAULT_ARENA_ID: String = "desert"
const ARENA_ORDER: Array = ["desert", "tarmac", "ice"]


static func get_all_ids() -> PackedStringArray:
	return PackedStringArray(ARENA_ORDER)


static func is_valid_id(arena_id: String) -> bool:
	return arena_id in ARENA_ORDER


static func get_next_id(current_id: String) -> String:
	var idx: int = ARENA_ORDER.find(current_id)
	if idx < 0:
		return DEFAULT_ARENA_ID
	return str(ARENA_ORDER[(idx + 1) % ARENA_ORDER.size()])


static func get_prev_id(current_id: String) -> String:
	var idx: int = ARENA_ORDER.find(current_id)
	if idx < 0:
		return DEFAULT_ARENA_ID
	return str(ARENA_ORDER[posmod(idx - 1, ARENA_ORDER.size())])


static func get_arena(arena_id: String) -> Dictionary:
	match arena_id:
		"tarmac":
			return {
				"id": "tarmac",
				"name": "TARMAC",
				"price": 250,
				"shader_mode": 1,
				"accent": Color(0.910, 0.416, 0.090, 1.0),
				"trail_color": Color(0.086, 0.086, 0.106, 0.72),
				"boost_trail_color": Color(0.910, 0.416, 0.090, 0.74),
				"dust_color": Color(0.784, 0.804, 0.835, 0.72),
				"shadow_color": Color(0.06, 0.06, 0.08, 0.48),
			}
		"ice":
			return {
				"id": "ice",
				"name": "ICE FLATS",
				"price": 500,
				"shader_mode": 2,
				"accent": Color(0.686, 0.878, 0.976, 1.0),
				"trail_color": Color(0.329, 0.478, 0.600, 0.58),
				"boost_trail_color": Color(0.910, 0.416, 0.090, 0.65),
				"dust_color": Color(0.922, 0.965, 0.992, 0.82),
				"shadow_color": Color(0.14, 0.22, 0.31, 0.42),
			}
		_:
			return {
				"id": "desert",
				"name": "DESERT",
				"price": 0,
				"shader_mode": 0,
				"accent": Color(0.949, 0.788, 0.161, 1.0),
				"trail_color": Color(0.290, 0.216, 0.157, 0.58),
				"boost_trail_color": Color(0.478, 0.231, 0.118, 0.62),
				"dust_color": Color(0.902, 0.824, 0.659, 0.78),
				"shadow_color": Color(0.16, 0.11, 0.07, 0.44),
			}
