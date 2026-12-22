class_name ObstacleSprites
extends RefCounted

const PIXEL_SCALE: float = 3.0
const VARIANT_COUNT: int = 5
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

static var _cache: Dictionary = {}
static var _shape_cache: Dictionary = {}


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


static func get_collision_shape(variant: int) -> Shape2D:
	var v: int = posmod(variant, VARIANT_COUNT)
	if _shape_cache.has(v):
		return _shape_cache[v] as Shape2D
	var spec: Dictionary = get_spec(v)
	var shape: Shape2D
	if str(spec["shape"]) == "rect":
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = spec["size"]
		shape = rect
	else:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = float(spec["radius"])
		shape = circle
	_shape_cache[v] = shape
	return shape


static func get_sprite(variant: int, arena_id: String = ArenaCatalog.DEFAULT_ARENA_ID) -> ImageTexture:
	var v: int = posmod(variant, VARIANT_COUNT)
	var key_arena: String = arena_id if ArenaCatalog.is_valid_id(arena_id) else ArenaCatalog.DEFAULT_ARENA_ID
	var key: String = "obs_%s_%d" % [key_arena, v]
	if _cache.has(key):
		return _cache[key]
	var pal: Dictionary = ObstacleThemes.get_palette(v, key_arena)
	var tex: ImageTexture
	match v:
		0:
			tex = _build_mesa(pal)
		1:
			tex = _build_roadblock(pal)
		2:
			tex = _build_wreck(pal)
		3:
			if key_arena == "tarmac":
				tex = PixelSprites.from_ascii(ObstacleThemes.get_tire_stack_rows(), pal)
			elif key_arena == "ice":
				tex = PixelSprites.from_ascii(ObstacleThemes.get_crystal_cluster_rows(), pal)
			else:
				tex = _build_cactus_cluster(pal)
		_:
			tex = _build_barrels(pal)
	_cache[key] = tex
	return tex


static func _build_mesa(pal: Dictionary) -> ImageTexture:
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
	return PixelSprites.from_ascii(rows, pal)


static func _build_roadblock(pal: Dictionary) -> ImageTexture:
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
	return PixelSprites.from_ascii(rows, pal)


static func _build_wreck(pal: Dictionary) -> ImageTexture:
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
	return PixelSprites.from_ascii(rows, pal)


static func _build_cactus_cluster(pal: Dictionary) -> ImageTexture:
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
	return PixelSprites.from_ascii(rows, pal)


static func _build_barrels(pal: Dictionary) -> ImageTexture:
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
	return PixelSprites.from_ascii(rows, pal)
