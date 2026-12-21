class_name CarCatalog
extends RefCounted

const DEFAULT_CAR_ID: String = "rally"
const CAR_ORDER: PackedStringArray = PackedStringArray(["rally", "buggy", "muscle", "armored", "formula"])

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const TIRE: Color = Color(0.133, 0.110, 0.102, 1.0)
const GLASS: Color = Color(0.239, 0.349, 0.420, 1.0)
const GLASS_HI: Color = Color(0.525, 0.655, 0.741, 1.0)
const HEADLIGHT: Color = Color(1.000, 0.878, 0.400, 1.0)

static var _sprite_cache: Dictionary = {}


static func get_all_ids() -> PackedStringArray:
	return CAR_ORDER


static func is_valid_id(car_id: String) -> bool:
	return car_id in CAR_ORDER


static func get_car(car_id: String) -> Dictionary:
	match car_id:
		"buggy":
			return {
				"id": "buggy",
				"name": "DUNE BUGGY",
				"price": 75,
				"perk": "RAZOR TURNS + HIGH GRIP",
				"accent": Color(0.243, 0.537, 0.282, 1.0),
				"max_speed": 390.0,
				"boost_speed": 530.0,
				"accel": 1040.0,
				"steer": 4.65,
				"grip": 5.2,
				"boost_grip": 6.4,
				"starts_with_shield": false,
				"stat_speed": 3,
				"stat_turn": 5,
				"stat_grip": 5,
			}
		"muscle":
			return {
				"id": "muscle",
				"name": "MUSCLE V8",
				"price": 150,
				"perk": "HIGH SPEED + WIDE DRIFT",
				"accent": Color(0.949, 0.788, 0.161, 1.0),
				"max_speed": 445.0,
				"boost_speed": 585.0,
				"accel": 980.0,
				"steer": 3.7,
				"grip": 3.25,
				"boost_grip": 4.5,
				"starts_with_shield": false,
				"stat_speed": 4,
				"stat_turn": 3,
				"stat_grip": 2,
			}
		"armored":
			return {
				"id": "armored",
				"name": "ARMORED RIG",
				"price": 250,
				"perk": "STARTS EVERY RUN SHIELDED",
				"accent": Color(0.184, 0.431, 0.651, 1.0),
				"max_speed": 385.0,
				"boost_speed": 520.0,
				"accel": 840.0,
				"steer": 3.5,
				"grip": 4.8,
				"boost_grip": 6.0,
				"starts_with_shield": true,
				"stat_speed": 2,
				"stat_turn": 2,
				"stat_grip": 4,
			}
		"formula":
			return {
				"id": "formula",
				"name": "F1 INTERCEPTOR",
				"price": 400,
				"perk": "TOP SPEED + QUICK ACCEL",
				"accent": Color(0.910, 0.416, 0.090, 1.0),
				"max_speed": 470.0,
				"boost_speed": 610.0,
				"accel": 1140.0,
				"steer": 4.3,
				"grip": 5.0,
				"boost_grip": 6.4,
				"starts_with_shield": false,
				"stat_speed": 5,
				"stat_turn": 4,
				"stat_grip": 5,
			}
		_:
			return {
				"id": "rally",
				"name": "RALLY COUPE",
				"price": 0,
				"perk": "BALANCED ALL-ROUNDER",
				"accent": Color(0.851, 0.220, 0.161, 1.0),
				"max_speed": 400.0,
				"boost_speed": 540.0,
				"accel": 900.0,
				"steer": 3.8,
				"grip": 4.2,
				"boost_grip": 5.6,
				"starts_with_shield": false,
				"stat_speed": 3,
				"stat_turn": 3,
				"stat_grip": 3,
			}


static func get_sprite(car_id: String) -> ImageTexture:
	var key: String = car_id if is_valid_id(car_id) else DEFAULT_CAR_ID
	if _sprite_cache.has(key):
		return _sprite_cache[key]
	var tex: ImageTexture = _build_sprite(key)
	_sprite_cache[key] = tex
	return tex


static func _build_sprite(car_id: String) -> ImageTexture:
	match car_id:
		"buggy":
			var rows: PackedStringArray = PackedStringArray([
				".####........####.",
				"#tttt#......#tttt#",
				".##k###gggg###k##.",
				".#dgggkwwkggggo##.",
				"#ddgggkwwkggccgy#.",
				"#doggokllkggccgy##",
				"#ddgggkwwkggccgy#.",
				".#dgggkwwkggggo##.",
				".##k###gggg###k##.",
				"#tttt#......#tttt#",
				".####........####.",
			])
			var pal: Dictionary = {
				"g": Color(0.329, 0.569, 0.282), "d": Color(0.196, 0.365, 0.169),
				"o": Color(0.816, 0.624, 0.278), "k": Color(0.220, 0.200, 0.188),
				"c": CREAM, "w": GLASS, "l": GLASS_HI, "t": TIRE, "y": HEADLIGHT,
			}
			return PixelSprites.from_ascii(rows, pal)
		"muscle":
			var rows: PackedStringArray = PackedStringArray([
				"..###.......###...",
				".#ttt#######ttt#..",
				"#kbbbbbbbbbbbbbb#.",
				"#kgggggggggggggy#.",
				"#kbbwwbbwlbbssbb##",
				"#kbbwwbbwlbbsssb##",
				"#kbbwwbbwlbbssbb##",
				"#kgggggggggggggy#.",
				"#kbbbbbbbbbbbbbb#.",
				".#ttt#######ttt#..",
				"..###.......###...",
			])
			var pal: Dictionary = {
				"b": Color(0.247, 0.239, 0.259), "k": Color(0.149, 0.137, 0.145),
				"g": Color(0.949, 0.788, 0.161), "s": Color(0.757, 0.749, 0.710),
				"w": GLASS, "l": GLASS_HI, "t": TIRE, "y": HEADLIGHT,
			}
			return PixelSprites.from_ascii(rows, pal)
		"armored":
			var rows: PackedStringArray = PackedStringArray([
				".####.......####..",
				"#tttt#######tttt#.",
				"#bbbbbbbbbbbbbbs#.",
				"#bdddbaawwlbbbys##",
				"#bdddbawwwlbbbbs##",
				"#bdddbaawwlbbbbs##",
				"#bdddbawwwlbbbbs##",
				"#bdddbaawwlbbbys##",
				"#bbbbbbbbbbbbbbs#.",
				"#tttt#######tttt#.",
				".####.......####..",
			])
			var pal: Dictionary = {
				"b": Color(0.184, 0.431, 0.651), "d": Color(0.678, 0.569, 0.396),
				"a": Color(0.910, 0.416, 0.090), "s": Color(0.780, 0.776, 0.729),
				"w": GLASS, "l": GLASS_HI, "t": TIRE, "y": HEADLIGHT,
			}
			return PixelSprites.from_ascii(rows, pal)
		"formula":
			var rows: PackedStringArray = PackedStringArray([
				".####......###.##.",
				"#tttt#....#ttt#c#.",
				"#r#..#####.....#c#",
				"#r####cccccc####c#",
				"#r###ccrrwccrrr#c#",
				"#r###crrylwrrrr#r#",
				"#r###ccrrwccrrr#c#",
				"#r####cccccc####c#",
				"#r#..#####.....#c#",
				"#tttt#....#ttt#c#.",
				".####......###.##.",
			])
			var pal: Dictionary = {
				"r": Color(0.851, 0.220, 0.161), "c": CREAM, "y": Color(0.949, 0.788, 0.161),
				"w": GLASS, "l": GLASS_HI, "t": TIRE,
			}
			return PixelSprites.from_ascii(rows, pal)
		_:
			var rows: PackedStringArray = PackedStringArray([
				"...###......###...",
				".##ttt######ttt##.",
				"#ddrrrrrrrrrrrry#.",
				"#dwwrrrwwwlrrrry#.",
				"#dwwrrrwwwlrrrrr##",
				"#dccccrwwwlccccc##",
				"#dwwrrrwwwlrrrrr##",
				"#dwwrrrwwwlrrrry#.",
				"#ddrrrrrrrrrrrry#.",
				".##ttt######ttt##.",
				"...###......###...",
			])
			var pal: Dictionary = {
				"r": Color(0.851, 0.220, 0.161), "d": Color(0.600, 0.129, 0.094),
				"c": CREAM, "w": GLASS, "l": GLASS_HI, "t": TIRE, "y": HEADLIGHT,
			}
			return PixelSprites.from_ascii(rows, pal)
