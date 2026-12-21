class_name PixelSprites
extends RefCounted

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

static var _cache: Dictionary = {}


static func from_ascii(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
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
	return CarCatalog.get_sprite(CarCatalog.DEFAULT_CAR_ID)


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
	var tex: ImageTexture = from_ascii(rows, pal)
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

	var tex: ImageTexture = from_ascii(rows, pal)
	_cache[key] = tex
	return tex


static func get_coin_frame(frame_idx: int) -> ImageTexture:
	var f: int = posmod(frame_idx, 4)
	var key: String = "coin_%d" % f
	if _cache.has(key):
		return _cache[key]
	var rows: PackedStringArray
	match f:
		1:
			rows = PackedStringArray([
				"...####...",
				"..#yyyo#..",
				".#ycoyyo#.",
				".#ycoyyo#.",
				".#ycoyyo#.",
				".#ycoyyo#.",
				".#ycoyyo#.",
				".#yyoooo#.",
				"..#oooo#..",
				"...####...",
			])
		2:
			rows = PackedStringArray([
				"...####...",
				"...#yc#...",
				"...#yc#...",
				"...#yy#...",
				"...#yy#...",
				"...#yo#...",
				"...#yo#...",
				"...#oo#...",
				"...#oo#...",
				"...####...",
			])
		3:
			rows = PackedStringArray([
				"...####...",
				"..#oyyy#..",
				".#oyyocy#.",
				".#oyyocy#.",
				".#oyyocy#.",
				".#oyyocy#.",
				".#oyyocy#.",
				".#ooooyy#.",
				"..#oooo#..",
				"...####...",
			])
		_:
			rows = PackedStringArray([
				"..######..",
				".#yyyyyy#.",
				"#yycyyoyo#",
				"#ycoyyyoo#",
				"#ycoyyyoo#",
				"#ycoyyyoo#",
				"#ycoyyyoo#",
				"#yyoooooy#",
				".#oooooo#.",
				"..######..",
			])
	var pal: Dictionary = {
		"y": Color(0.949, 0.788, 0.161),
		"o": Color(0.910, 0.416, 0.090),
		"c": CREAM,
	}
	var tex: ImageTexture = from_ascii(rows, pal)
	_cache[key] = tex
	return tex
