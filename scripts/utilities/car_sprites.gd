class_name CarSprites
extends RefCounted

const CarSpritesProScript: GDScript = preload("res://scripts/utilities/car_sprites_pro.gd")
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const TIRE: Color = Color(0.133, 0.110, 0.102, 1.0)
const TIRE_HI: Color = Color(0.247, 0.220, 0.208, 1.0)
const GLASS: Color = Color(0.180, 0.278, 0.353, 1.0)
const GLASS_HI: Color = Color(0.494, 0.659, 0.776, 1.0)
const HEADLIGHT: Color = Color(1.000, 0.910, 0.482, 1.0)
const TAIL: Color = Color(0.922, 0.239, 0.180, 1.0)
const CHROME: Color = Color(0.796, 0.792, 0.761, 1.0)
const TRIM: Color = Color(0.173, 0.149, 0.141, 1.0)

static var _cache: Dictionary = {}


static func get_sprite(car_id: String) -> ImageTexture:
	if _cache.has(car_id):
		return _cache[car_id]
	var tex: ImageTexture
	match car_id:
		"buggy":
			tex = _build_buggy()
		"muscle":
			tex = _build_muscle()
		"armored":
			tex = _build_armored()
		"formula":
			tex = _build_formula()
		"drift_jdm", "police", "monster", "supercar", "hyper":
			tex = CarSpritesProScript.call("build_sprite", car_id) as ImageTexture
		_:
			tex = _build_rally()
	_cache[car_id] = tex
	return tex


static func _build_rally() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".....######..........######.....",
		"...##ttuttt##########ttuttt##...",
		"..#kkhhhhhhhhhhhhhhhhhhhhhhkk#..",
		".#skhrrrrrrrrrrrrrrrrrrrrrhhk#..",
		"#bkhrrhhwwwhhhhhhhhwwwwlrrkky#..",
		"#skhrrrwwwwlhhhhhhwwwwllrrkyc#..",
		"#kkrrrrwwrhhhhhhhhhrrwwlrrkky##.",
		"#skrrccccccccccccccccccccccrry#.",
		"#kkrrrhhrrrrrrrrrrrrrrrrrrhrry#.",
		"#kkrrrddrrrrrrrrrrrrrrrrrrdrry#.",
		"#skrrccccccccccccccccccccccrry#.",
		"#kkddddwwrddhhhhhhrddwwlddkky##.",
		"#skddddwwwwlddddddwwwwllddkyc#..",
		"#bkdddhhwwwddddddddwwwwlddkky#..",
		".#skdddddddddddddddddddddddkk#..",
		"..#kkddddddddddddddddddddddkk#..",
		"...##ttuttt##########ttuttt##...",
		".....######..........######.....",
	])
	var pal: Dictionary = {
		"h": Color(0.929, 0.329, 0.251), "r": Color(0.820, 0.200, 0.149),
		"d": Color(0.569, 0.118, 0.086), "c": CREAM,
		"k": TRIM, "s": CHROME, "b": TAIL, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI, "t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_buggy() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"..#######..............######...",
		".#ttututt#............#ttutut#..",
		".#tututut#............#tututu#..",
		"..##k###.#..########..#.##k##...",
		"...#sk###.###hhhhhh###.###k#....",
		"..#skss##hhggkkkkkkgghh##gy#....",
		".#skkks#hgggkwwwwwlkgcgg#gyy#...",
		".#kkss#hgogkwwlllwlkggcgg#cy##..",
		".#ksss#hgggkwwlllwlkgcccgggy##..",
		".#ksss#dgggkwwlllwlkggccgggy##..",
		".#kkss#dgogkwwlllwlkggcgg#cy##..",
		".#skkks#dgggkwwwwwlkgcgg#gyy#...",
		"..#skss##ddggkkkkkkggdd##gy#....",
		"...#sk###.###dddddd###.###k#....",
		"..##k###.#..########..#.##k##...",
		".#tututut#............#tututu#..",
		".#ttututt#............#ttutut#..",
		"..#######..............######...",
	])
	var pal: Dictionary = {
		"h": Color(0.478, 0.722, 0.369), "g": Color(0.325, 0.565, 0.275),
		"d": Color(0.188, 0.365, 0.165), "o": Color(0.839, 0.651, 0.298),
		"k": TRIM, "s": CHROME, "c": CREAM, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI, "t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_muscle() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".....######..........######.....",
		"...##ttuttt##########ttuttt##...",
		"..#kkhhhhhhhhhhhhhhhhhhhhhhkk#..",
		".#kkbbbbbbbbbbbbbbbbbbbbbbbbk#..",
		"#bkhbbkwkwkbbbbbbbbbwwlbbbbbky#.",
		"#skbbbbkwkbbbbbbbbbbwwlbbbbycy#.",
		"#kkggrrggggggggggggggssggggyyy##",
		"#kkbbbkwkwbbbbbbbbbbssslbbbbyy#.",
		"#kkbbbkwkwbbbbbbbbbbscslbbbbyy#.",
		"#kkbbbkwkwbbbbbbbbbbscslbbbbyy#.",
		"#kkbbbkwkwbbbbbbbbbbssslbbbbyy#.",
		"#kkggrrggggggggggggggssggggyyy##",
		"#skbbbbkwkddddddddddwwldddbycy#.",
		"#bkdbbkwkwkdddddddddwwldddddky#.",
		".#kkddddddddddddddddddddddddk#..",
		"..#kkddddddddddddddddddddddkk#..",
		"...##ttuttt##########ttuttt##...",
		".....######..........######.....",
	])
	var pal: Dictionary = {
		"h": Color(0.388, 0.384, 0.424), "b": Color(0.243, 0.239, 0.267),
		"d": Color(0.153, 0.145, 0.165), "g": Color(0.949, 0.788, 0.161),
		"s": CHROME, "c": CREAM, "k": TRIM, "r": TAIL, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI, "t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_armored() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"..######..######....######......",
		".#ttutut##ttutut####ttutut#.....",
		"#khhhhhhhhhhhhhhhhhhhhhhhhks#...",
		"#kbdbbbbbbbbbbbaabbbbbbbbbbys#..",
		"#kbdkk#bbb#bbbbaalbbwwlbbbbbs##.",
		"#kbdk#kbbb#bbbbalbbbwwlbbbbys#s#",
		"#kbn#tt#bb#bbbaalbbbwwlbbbbbs#s#",
		"#kbn#ut#bb#bbbaalbbbwwlbbbbbs#s#",
		"#kbn#ut#bb#bbbaalbbbwwlbbbbbs#s#",
		"#kbn#tt#bb#bbbaalbbbwwlbbbbbs#s#",
		"#kbdk#kbbb#bbbbalbbbwwlbbbbys#s#",
		"#kbdkk#bbb#bbbbaalbbwwlbbbbbs##.",
		"#kbddddddddddddaadddwwlddddys#..",
		"#kddddddddddddddddddddddddkks#..",
		".#kddddddddd#dddd#ddddddddks#...",
		".#ttutut##ttutut####ttutut#.....",
		"..######..######....######......",
		"................................",
	])
	var pal: Dictionary = {
		"h": Color(0.322, 0.588, 0.808), "b": Color(0.184, 0.431, 0.651),
		"d": Color(0.114, 0.275, 0.427), "n": Color(0.678, 0.569, 0.396),
		"a": Color(0.910, 0.416, 0.090), "s": CHROME, "k": TRIM,
		"y": HEADLIGHT, "w": GLASS, "l": GLASS_HI, "t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_formula() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"..######..............#####.###.",
		".#ttutut#............#ttutu#cc#.",
		".#tututu#...######...#tutut#rc#.",
		"#krrr###..##ccrrcc##..###r#rrc#.",
		"#kcc#..####ccrrrrcc####..##rcc#.",
		"#krr#.##kkhhrrmmrrhkk##..#rrrc#.",
		"#kcc###kkhrrrwwwwrrrhkk###rryc#.",
		"#krr###kkrrrwyylwwrrrrr###rrrc##",
		"#kcc###kkrrrwyylwwrrrrr###rrrc##",
		"#krr###kkrrrwyylwwrrrrr###rrrc##",
		"#kcc###kkdrrrwwwwrrrdkk###rryc#.",
		"#krr#.##kkddrrkkrrdkk##..#rrrc#.",
		"#kcc#..####ccrrrrcc####..##rcc#.",
		"#krrr###..##ccrrcc##..###r#rrc#.",
		".#tututu#...######...#tutut#rc#.",
		".#ttutut#............#ttutu#cc#.",
		"..######..............#####.###.",
		"................................",
	])
	var pal: Dictionary = {
		"h": Color(0.933, 0.337, 0.255), "r": Color(0.831, 0.204, 0.153),
		"d": Color(0.569, 0.122, 0.090), "c": CREAM,
		"m": Color(0.184, 0.165, 0.157), "k": TRIM,
		"y": Color(0.961, 0.808, 0.184), "w": GLASS, "l": GLASS_HI,
		"t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)
