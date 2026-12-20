class_name PixelSprites
extends RefCounted

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

static var _cache: Dictionary = {}


static func _from_ascii(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	var h: int = rows.size()
	var w: int = rows[0].length() if h > 0 else 1
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = rows[y]
		for x in mini(row.length(), w):
			var ch: String = row[x]
			if ch == ".":
				continue
			elif ch == "#":
				img.set_pixel(x, y, INK)
			elif palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return ImageTexture.create_from_image(img)


static func get_car_sprite() -> ImageTexture:
	var key: String = "player_car"
	if _cache.has(key):
		return _cache[key]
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
		"c": CREAM, "w": Color(0.239, 0.349, 0.420),
		"l": Color(0.525, 0.655, 0.741), "t": Color(0.133, 0.110, 0.102),
		"y": Color(1.000, 0.878, 0.400),
	}
	var tex: ImageTexture = _from_ascii(rows, pal)
	_cache[key] = tex
	return tex


static func get_missile_sprite(tint: Color) -> ImageTexture:
	var key: String = "missile_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var rows: PackedStringArray = PackedStringArray([
		"###...........",
		"#t##########..",
		"#tsssssssttt#.",
		"#csssssssttb##",
		"#tsssssssttt#.",
		"#t##########..",
		"###...........",
	])
	var pal: Dictionary = {
		"t": tint, "b": tint.lightened(0.45),
		"s": Color(0.902, 0.875, 0.816), "c": Color(0.290, 0.216, 0.157),
	}
	var tex: ImageTexture = _from_ascii(rows, pal)
	_cache[key] = tex
	return tex


static func get_obstacle_sprite(variant: int) -> ImageTexture:
	var v: int = posmod(variant, 3)
	var key: String = "obstacle_%d" % v
	if _cache.has(key):
		return _cache[key]

	var rows: PackedStringArray
	var pal: Dictionary

	match v:
		0:
			# Desert red-rock mesa boulder
			rows = PackedStringArray([
				"....########....",
				"..##hhhhhhhh##..",
				".#hhmmmmmmmmmm#.",
				".#hmmmmm#mmmmm#.",
				"#hmmmmmm#mmdddd#",
				"#hmmhmmm##mdddd#",
				"#hmmhmmmmmddddd#",
				"#mmmmmmmmmd#ddd#",
				"#mmmm#mmmmdd#dd#",
				"#mmmm#ddmmddddd#",
				".#mdddd#dddddd#.",
				".#dddddddddddd#.",
				"..#ddddssdddd#..",
				"..##ssssssss##..",
				"....########....",
				"................",
			])
			pal = {
				"h": Color(0.851, 0.486, 0.290), "m": Color(0.659, 0.290, 0.165),
				"d": Color(0.431, 0.173, 0.094), "s": Color(0.259, 0.102, 0.059),
			}
		1:
			# Cracked dusty stone boulder
			rows = PackedStringArray([
				".....######.....",
				"...##hhhhhh##...",
				"..#hhlmmmmmhh#..",
				".#hhmm#mmmmmmm#.",
				".#hmm#mmmmdddd#.",
				"#hmm##mmmddddd#.",
				"#hmmmmmm#dddddd#",
				"#mmmmmm#dd#dddd#",
				"#mmm#mddddd#ddd#",
				"#mmm#ddddddddss#",
				"#mmddddddddddss#",
				".#dddddddsssss#.",
				"..#dddsssssss#..",
				"...##ssssss##...",
				".....######.....",
				"................",
			])
			pal = {
				"h": Color(0.871, 0.816, 0.706), "l": CREAM, "m": Color(0.680, 0.600, 0.470),
				"d": Color(0.490, 0.415, 0.318), "s": Color(0.320, 0.265, 0.200),
			}
		_:
			# Hazard oil-drum barrel cluster
			rows = PackedStringArray([
				"...####..####...",
				"..#gllg##rllr#..",
				".#gggggg#rrrrr#.",
				".#g#gg#g#r#rr#r#",
				".#gggggg#rrrrr#.",
				".#dyyyyd#gyyyyg#",
				".#gggggg#rrrrr#.",
				"..#gggg##rrrr#..",
				"...####..####...",
				"....##rrrr##....",
				"...#rllllllr#...",
				"...#rrrrrrrr#...",
				"...#dyyyyyyd#...",
				"...#ddrrrrdd#...",
				"....########....",
				"................",
			])
			pal = {
				"r": Color(0.851, 0.220, 0.161), "d": Color(0.550, 0.125, 0.090),
				"y": Color(0.949, 0.788, 0.161), "g": Color(0.380, 0.350, 0.320), "l": CREAM,
			}

	var tex: ImageTexture = _from_ascii(rows, pal)
	_cache[key] = tex
	return tex


static func get_pickup_sprite(pickup_type: int) -> ImageTexture:
	var t: int = posmod(pickup_type, 3)
	var key: String = "pickup_%d" % t
	if _cache.has(key):
		return _cache[key]

	var rows: PackedStringArray
	var pal: Dictionary

	match t:
		0:
			# SHIELD: steel-blue & cream heater shield
			rows = PackedStringArray([
				"..##########..",
				".#cccccccccc#.",
				"#cbbbbllbbbbc#",
				"#cbblbblbbbbc#",
				"#cbbllblbbbbc#",
				"#cbbbbllbbbdd#",
				"#cbbbbbblbbdd#",
				".#cbbbbbbbdd#.",
				".#ccbbbbbbdd#.",
				"..#ccbbbddd#..",
				"...#ccdddd#...",
				"....#cddd#....",
				".....####.....",
				"..............",
			])
			pal = {
				"b": Color(0.184, 0.431, 0.647), "d": Color(0.114, 0.263, 0.408),
				"l": Color(0.416, 0.631, 0.831), "c": CREAM,
			}
		1:
			# EMP: hazard-yellow lightning canister
			rows = PackedStringArray([
				"..##########..",
				".#gggggggggg#.",
				".#yyyyyyyyyy#.",
				".#yyyo#oyyyy#.",
				".#yyy##oyyyy#.",
				".#yy##coyyyy#.",
				".#y####ccyyy#.",
				".#yyyy###yyy#.",
				".#yyyy##oyyy#.",
				".#yyy##oyyyy#.",
				".#yyo#oyyyyy#.",
				".#oooooooooo#.",
				".#gggggggggg#.",
				"..##########..",
			])
			pal = {
				"y": Color(0.949, 0.788, 0.161), "o": Color(0.910, 0.416, 0.090),
				"g": Color(0.320, 0.290, 0.260), "c": CREAM,
			}
		_:
			# BOOST: red & gold turbo fuel jerrycan
			rows = PackedStringArray([
				"....###..###..",
				"...#ggg##yyy#.",
				"..#rrrrrrrrr#.",
				".#rrccrrrrrry#",
				".#rrcrryyrryr#",
				".#rrrrryyrryr#",
				".#rrrryyrryrr#",
				".#rrrryyyrryr#",
				".#rrrrryyrryr#",
				".#rdddryrrddr#",
				".#ddddrrrrddr#",
				".#dddddddddd#.",
				"..##########..",
				"..............",
			])
			pal = {
				"r": Color(0.851, 0.220, 0.161), "d": Color(0.549, 0.122, 0.086),
				"y": Color(0.949, 0.788, 0.161), "g": Color(0.320, 0.290, 0.260), "c": CREAM,
			}

	var tex: ImageTexture = _from_ascii(rows, pal)
	_cache[key] = tex
	return tex
