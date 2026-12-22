class_name ObstacleThemes
extends RefCounted

const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)


static func get_crystal_cluster_rows() -> PackedStringArray:
	return PackedStringArray([
		".......##.............",
		"......#cl#...##.......",
		".....#cllg#.#cl#......",
		"....#cllgg##cllg#.....",
		"...#cclggg##clggd#....",
		"..#clllggg#clgggd#....",
		".#cllgggg#cllgggdd#...",
		".#clgggg##clggggdd#...",
		"#clgggdd#cllgggdd##...",
		"#lgggdd##clggggd#a#...",
		"#gggddd#clgggddd#ab#..",
		".#ggdd#cllggdddd#bms#.",
		".#gdd##lgggdddd##mss#.",
		"..#dd#cgggddd###.#ss#.",
		"..##d#lggddd#.#ab#.#..",
		"...###gggdd#.#amb#....",
		".....#dddd#..#bms#....",
		"......####...#bss#....",
		".......#a#....###.....",
		"......#amb#...........",
		"......#bss#...........",
		".......###............",
	])


static func get_tire_stack_rows() -> PackedStringArray:
	return PackedStringArray([
		".....######...........",
		"...##gggggg##.........",
		"..#ggttttttgg#..###...",
		".#gt##dddd##tg##oow#..",
		".#gt#d####d#tg#owww#..",
		"#gtt#d#..#d#tt#oosoo#.",
		"#gtt#d####d#tt##sss##.",
		"#gtt##dddd##tt#a###...",
		".#gtggttttggtg##bm#...",
		".#ggttttttttgg#.......",
		"..##tggggggtt##.###...",
		"..#gg######gg#.#oow#..",
		".#gt#d####d#tg#owww#..",
		".#gt#d#..#d#tg#oosoo#.",
		"#gtt#d####d#tt##sss##.",
		"#gtt##dddd##tt#..##...",
		"#gttggttttggtt#.......",
		".#ggttttttttgg#.#a#...",
		"..##ggttttgg##.#amb#..",
		"....########...#bmm#..",
		"................###...",
		"......................",
	])


static func get_palette(variant: int, arena_id: String) -> Dictionary:
	var v: int = posmod(variant, 5)
	if arena_id == "tarmac":
		return _tarmac_palette(v)
	elif arena_id == "ice":
		return _ice_palette(v)
	return _desert_palette(v)


static func _desert_palette(variant: int) -> Dictionary:
	match variant:
		0:
			return {
				"h": Color(0.902, 0.576, 0.361), "m": Color(0.788, 0.404, 0.235),
				"d": Color(0.561, 0.231, 0.129), "s": Color(0.369, 0.137, 0.075),
				"p": Color(0.722, 0.576, 0.384),
			}
		1:
			return {
				"l": Color(0.761, 0.725, 0.659), "m": Color(0.580, 0.549, 0.494),
				"d": Color(0.369, 0.341, 0.306), "y": Color(0.949, 0.788, 0.161),
				"k": Color(0.149, 0.125, 0.118), "r": Color(0.851, 0.220, 0.161),
				"c": CREAM,
			}
		2:
			return {
				"r": Color(0.651, 0.294, 0.165), "d": Color(0.431, 0.180, 0.102),
				"t": Color(0.373, 0.490, 0.463), "g": Color(0.549, 0.659, 0.627),
				"i": Color(0.141, 0.106, 0.094), "w": Color(0.180, 0.149, 0.137),
				"c": Color(0.851, 0.725, 0.494),
			}
		3:
			return {
				"l": Color(0.412, 0.671, 0.333), "g": Color(0.239, 0.478, 0.243),
				"d": Color(0.133, 0.290, 0.157), "r": Color(0.851, 0.220, 0.161),
				"y": Color(0.949, 0.788, 0.161), "a": Color(0.871, 0.816, 0.706),
				"b": Color(0.722, 0.643, 0.518), "m": Color(0.549, 0.471, 0.361),
				"s": Color(0.361, 0.302, 0.227),
			}
		_:
			return {
				"o": Color(0.231, 0.169, 0.125), "m": Color(0.278, 0.251, 0.227),
				"r": Color(0.851, 0.220, 0.161), "d": Color(0.561, 0.125, 0.086),
				"y": Color(0.949, 0.788, 0.161), "u": Color(0.710, 0.549, 0.086),
				"c": CREAM,
			}


static func _tarmac_palette(variant: int) -> Dictionary:
	match variant:
		0:
			# Concrete rubble mound
			return {
				"h": Color(0.761, 0.776, 0.796), "m": Color(0.569, 0.588, 0.616),
				"d": Color(0.388, 0.408, 0.435), "s": Color(0.239, 0.255, 0.278),
				"p": Color(0.651, 0.667, 0.690),
			}
		1:
			# Classic highway concrete barrier
			return {
				"l": Color(0.792, 0.804, 0.820), "m": Color(0.588, 0.604, 0.627),
				"d": Color(0.369, 0.384, 0.408), "y": Color(0.949, 0.788, 0.161),
				"k": Color(0.125, 0.129, 0.141), "r": Color(0.851, 0.220, 0.161),
				"c": CREAM,
			}
		2:
			# Wrecked street coupe hull
			return {
				"r": Color(0.329, 0.408, 0.502), "d": Color(0.196, 0.243, 0.306),
				"t": Color(0.427, 0.525, 0.561), "g": Color(0.631, 0.718, 0.745),
				"i": Color(0.118, 0.125, 0.141), "w": Color(0.133, 0.137, 0.153),
				"c": Color(0.910, 0.416, 0.090),
			}
		3:
			# Drift tire stack + orange/white traffic cones
			return {
				"t": Color(0.188, 0.196, 0.216), "g": Color(0.329, 0.341, 0.373),
				"d": Color(0.114, 0.118, 0.133), "o": Color(0.910, 0.416, 0.090),
				"s": Color(0.651, 0.239, 0.059), "w": CREAM,
				"a": Color(0.667, 0.682, 0.706), "b": Color(0.478, 0.494, 0.522),
				"m": Color(0.329, 0.345, 0.373),
			}
		_:
			# Street hazard & oil drums
			return {
				"o": Color(0.125, 0.129, 0.145), "m": Color(0.278, 0.290, 0.314),
				"r": Color(0.910, 0.416, 0.090), "d": Color(0.588, 0.220, 0.059),
				"y": Color(0.949, 0.788, 0.161), "u": Color(0.710, 0.549, 0.086),
				"c": CREAM,
			}


static func _ice_palette(variant: int) -> Dictionary:
	match variant:
		0:
			# Glacier boulder
			return {
				"h": Color(0.922, 0.965, 0.992), "m": Color(0.667, 0.824, 0.918),
				"d": Color(0.408, 0.600, 0.745), "s": Color(0.227, 0.380, 0.525),
				"p": Color(0.769, 0.882, 0.949),
			}
		1:
			# Red/white arctic barrier
			return {
				"l": Color(0.910, 0.953, 0.984), "m": Color(0.690, 0.788, 0.871),
				"d": Color(0.427, 0.537, 0.647), "y": Color(0.890, 0.278, 0.220),
				"k": Color(0.949, 0.976, 1.0), "r": Color(0.204, 0.510, 0.745),
				"c": Color(0.980, 0.992, 1.0),
			}
		2:
			# Frosted arctic wreck
			return {
				"r": Color(0.525, 0.659, 0.776), "d": Color(0.329, 0.451, 0.576),
				"t": Color(0.647, 0.847, 0.933), "g": Color(0.890, 0.961, 0.992),
				"i": Color(0.149, 0.216, 0.294), "w": Color(0.180, 0.239, 0.310),
				"c": Color(0.910, 0.416, 0.090),
			}
		3:
			# Ice spire cluster
			return {
				"c": Color(0.969, 0.992, 1.0), "l": Color(0.651, 0.902, 0.984),
				"g": Color(0.329, 0.686, 0.867), "d": Color(0.169, 0.431, 0.620),
				"a": Color(0.922, 0.965, 0.992), "b": Color(0.745, 0.847, 0.918),
				"m": Color(0.537, 0.667, 0.769), "s": Color(0.329, 0.451, 0.561),
			}
		_:
			# Cryo drums
			return {
				"o": Color(0.196, 0.294, 0.400), "m": Color(0.329, 0.451, 0.561),
				"r": Color(0.204, 0.549, 0.816), "d": Color(0.114, 0.329, 0.537),
				"y": Color(0.831, 0.949, 0.992), "u": Color(0.478, 0.725, 0.878),
				"c": Color(0.980, 0.992, 1.0),
			}
