class_name ObstacleSprites
extends RefCounted

const PIXEL_SCALE: float = 3.0
const VARIANT_COUNT: int = 5
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

static var _cache: Dictionary = {}


static func get_spec(variant: int) -> Dictionary:
	match posmod(variant, VARIANT_COUNT):
		0:
			return {"shape": "circle", "radius": 31.0, "size": Vector2(78.0, 66.0), "bounding_radius": 34.0, "rotatable": false}
		1:
			return {"shape": "rect", "radius": 44.0, "size": Vector2(82.0, 28.0), "bounding_radius": 45.0, "rotatable": true}
		2:
			return {"shape": "rect", "radius": 40.0, "size": Vector2(70.0, 34.0), "bounding_radius": 40.0, "rotatable": true}
		3:
			return {"shape": "circle", "radius": 27.0, "size": Vector2(66.0, 66.0), "bounding_radius": 29.0, "rotatable": false}
		_:
			return {"shape": "circle", "radius": 28.0, "size": Vector2(66.0, 66.0), "bounding_radius": 30.0, "rotatable": false}


static func get_bounding_radius(variant: int) -> float:
	return float(get_spec(variant)["bounding_radius"])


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


static func get_sprite(variant: int) -> ImageTexture:
	var v: int = posmod(variant, VARIANT_COUNT)
	var key: String = "obs_%d" % v
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture
	match v:
		0:
			tex = _build_mesa()
		1:
			tex = _build_roadblock()
		2:
			tex = _build_wreck()
		3:
			tex = _build_cactus_cluster()
		_:
			tex = _build_barrels()
	_cache[key] = tex
	return tex


static func _build_mesa() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".......##########.........",
		"....###hhhhhhhhhh###......",
		"..##hhhmmmmmmmmmmhhh##....",
		".#hhmmmm##mmmmmmmmmhhh#...",
		".#hmmmm#hhmmmmhhmmmmdd#...",
		"#hmmmm#hhhmmmmhhhmmdddd#..",
		"#hmmm##hhm####mhhmmdddd#..",
		"#hmmhhhhmmmddmmhhmdddddd#.",
		"#hmhhhhmmmd##dmmmdd##ddd#.",
		"#hmhhhmmmdd##dmmddd#sddd#.",
		"#hmmm#mmmddddddmmdd#ssdd#.",
		"#mmm##dddddddddddd#ssddd#.",
		"#mdd#ddddssdddddd#sssddd#.",
		".#ddddddssssdddd#ssssdd#..",
		".#ddddddss###dddsssssdd#..",
		"..#ddddssss#ssssssssdd#...",
		"..##dssssss#sssssssdd##...",
		"...#p#sssss##sssss#p#.....",
		"...#pp##ssssssss##pp#.....",
		"....##..########..##......",
		"..#p#...#pp##pp#...#p#....",
		"...#.....##..##.....#.....",
	])
	var pal: Dictionary = {
		"h": Color(0.902, 0.576, 0.361), "m": Color(0.788, 0.404, 0.235),
		"d": Color(0.561, 0.231, 0.129), "s": Color(0.369, 0.137, 0.075),
		"p": Color(0.722, 0.576, 0.384),
	}
	return _from_ascii(rows, pal)


static func _build_roadblock() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"##############################",
		"#r#llllllllllllllllllllllll#r#",
		"#c#lmmmyykkkyykkkyykkkmmmml#c#",
		"#r#lmmmyykkkyykkkyykkkmmmml#r#",
		"#r#lmmmyykkkyykkkyykkkmmmml#r#",
		"#r#lmmkyykkkyykkkyykkymmmml#r#",
		"#r#lmmkyykkkyykkkyykkymmmml#r#",
		"#r#lmmkyykkkyykkkyykkymmmml#r#",
		"#c#lddkkkyykkkyykkkyykddddl#c#",
		"#r#dddddddddddddddddddddddd#r#",
		"#r#dddddddddddddddddddddddd#r#",
		"##############################",
	])
	var pal: Dictionary = {
		"l": Color(0.761, 0.725, 0.659), "m": Color(0.580, 0.549, 0.494),
		"d": Color(0.369, 0.341, 0.306), "y": Color(0.949, 0.788, 0.161),
		"k": Color(0.149, 0.125, 0.118), "r": Color(0.851, 0.220, 0.161),
		"c": CREAM,
	}
	return _from_ascii(rows, pal)


static func _build_wreck() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".....###...........###....",
		"...##www##.......##www##..",
		"..#drrrrrr#######drrrrr#..",
		".#drttttgr#iiiii#rrrrrcr#.",
		".#drttgtt##iiiii#rrrrrcr#.",
		"#drrtttttr#ii#ii#drrrdrrr#",
		"#drrtttttr#iiiii#drdddrdr#",
		"#drrtgggtr#ii#ii#drrrdrrr#",
		"#drrtttttr#iiiii#rrrrrcrr#",
		".#drrrrtrr#iiiii#rrrrrrr#.",
		".#dddddddd#iiiii#ddddddd#.",
		"..##ddddddd#####dddddd##..",
		"....##www##.....##www##...",
		"......###.........###.....",
	])
	var pal: Dictionary = {
		"r": Color(0.651, 0.294, 0.165), "d": Color(0.431, 0.180, 0.102),
		"t": Color(0.373, 0.490, 0.463), "g": Color(0.549, 0.659, 0.627),
		"i": Color(0.141, 0.106, 0.094), "w": Color(0.180, 0.149, 0.137),
		"c": Color(0.851, 0.725, 0.494),
	}
	return _from_ascii(rows, pal)


static func _build_cactus_cluster() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"......####............",
		"....##llgg##..........",
		"...#lgdrrlgg#.........",
		"..#lgdrryrdgg#..####..",
		".#llggrrrrgdgg##aaab#.",
		".#llggdggdgdgg#aabbb#.",
		"#llg#gdggdg#gg#abmbm#.",
		"#llg##dggd##gg#bmmss#.",
		"#lldggdggdggdg#bmsss#.",
		"#lgdggddddggdg##sss#..",
		".#gdggdggdggd#..###...",
		".#gg#gdggdg#g#........",
		"..#g##dggd##g#..####..",
		"..##gddggddg##.#aaab#.",
		"...#dddddddd#.#abmmb#.",
		"....##dddd##..#bmmss#.",
		"......####....#bssss#.",
		".......#a#.....#####..",
		"......#amb#...........",
		"......#bss#...........",
		".......###............",
		"......................",
	])
	var pal: Dictionary = {
		"l": Color(0.412, 0.671, 0.333), "g": Color(0.239, 0.478, 0.243),
		"d": Color(0.133, 0.290, 0.157), "r": Color(0.851, 0.220, 0.161),
		"y": Color(0.949, 0.788, 0.161), "a": Color(0.871, 0.816, 0.706),
		"b": Color(0.722, 0.643, 0.518), "m": Color(0.549, 0.471, 0.361),
		"s": Color(0.361, 0.302, 0.227),
	}
	return _from_ascii(rows, pal)


static func _build_barrels() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"....####...####.......",
		"..##mmmm###mmmm##.....",
		".#mmcrrr#.#mcyyy#.....",
		".#mcrrrr###myyyu#.....",
		"#mrr#rrr#m#yy#yyu#....",
		"#mrrrrrd#m#yyyyyu#....",
		"#mrrrr#d#m#yyy#yu#....",
		".#mrrrdd#m#yyyuu#.....",
		".#mmdddd#m#muuuu#o....",
		"..##mmm##oo##mm##oo...",
		"...oo###mmmm###oooo...",
		"..oo##mmcyyymm##ooo...",
		".oo#mmcyyyyyyymm#oo...",
		".oo#mcyyy#yyyyym#oo...",
		"..o#myyyyyyyyyum#o....",
		"...#myyyyyy#yyum#o....",
		"...#myyyuuuuuum#oo....",
		"...#mruuu####um#o.....",
		"....#mmuuuuuumm#......",
		".....##mmmmmm##.......",
		".......######.........",
		"......................",
	])
	var pal: Dictionary = {
		"o": Color(0.231, 0.169, 0.125), "m": Color(0.278, 0.251, 0.227),
		"r": Color(0.851, 0.220, 0.161), "d": Color(0.561, 0.125, 0.086),
		"y": Color(0.949, 0.788, 0.161), "u": Color(0.710, 0.549, 0.086),
		"c": CREAM,
	}
	return _from_ascii(rows, pal)
