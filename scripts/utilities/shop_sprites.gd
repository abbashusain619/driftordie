class_name ShopSprites
extends RefCounted

static var _cache: Dictionary = {}


static func get_icon(kind: String) -> ImageTexture:
	var key: String = "shop_" + kind
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture
	match kind:
		"plus":
			tex = _build_plus()
		"bag":
			tex = _build_bag()
		"no_ads":
			tex = _build_no_ads()
		"coins_pile":
			tex = _build_coins_pile()
		"coins_vault":
			tex = _build_coins_vault()
		"watch_ad":
			tex = _build_watch_ad()
		"gear":
			tex = _build_gear()
		_:
			tex = _build_bag()
	_cache[key] = tex
	return tex


static func _build_plus() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"...####...",
		"...#cc#...",
		"...#yy#...",
		"####yy####",
		"#ccyyyyyy#",
		"#yyyyyyoo#",
		"####oo####",
		"...#oo#...",
		"...#oo#...",
		"...####...",
	])
	var pal: Dictionary = {
		"y": Color(0.949, 0.788, 0.161),
		"o": Color(0.910, 0.416, 0.090),
		"c": PixelSprites.CREAM,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_bag() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"...######...",
		"..#yyccyy#..",
		"...#oooo#...",
		"..########..",
		".#ycyyyyyo#.",
		"#ycyyycyyyo#",
		"#yyyyccyyoo#",
		"#yyyyyyoooo#",
		"#yyyyyooooo#",
		".#yyoooooo#.",
		"..#oooooo#..",
		"...######...",
	])
	var pal: Dictionary = {
		"y": Color(0.949, 0.788, 0.161),
		"o": Color(0.761, 0.400, 0.090),
		"c": PixelSprites.CREAM,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_no_ads() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"...######...",
		"..#rrccrr#..",
		".#rrr##rrr#.",
		"#rr#w#rr#rr#",
		"#r#w#rr#wwr#",
		"#r#wwr#w#wr#",
		"#r#w#rrw#wr#",
		"#r#r#rrww#r#",
		"#rr#r###rr#.",
		".#rrr##rrr#.",
		"..#dddddd#..",
		"...######...",
	])
	var pal: Dictionary = {
		"r": Color(0.851, 0.220, 0.161),
		"d": Color(0.561, 0.125, 0.086),
		"w": PixelSprites.CREAM,
		"c": Color(0.980, 0.620, 0.549),
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_coins_pile() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"...####.....",
		"..#ycyy#....",
		"..#yyoo#....",
		"...####.###.",
		".###yy##ycy#",
		"#ycyyyy#yoo#",
		"#yyoooo#####",
		"#yyo###ycyy#",
		"####ycyyyoo#",
		"#ycyyyyyooo#",
		"#yyyyoooooo#",
		".##########.",
	])
	var pal: Dictionary = {
		"y": Color(0.949, 0.788, 0.161),
		"o": Color(0.910, 0.416, 0.090),
		"c": PixelSprites.CREAM,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_coins_vault() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".##########.",
		"#ycyyyyyyyy#",
		"#y#ycyycy#o#",
		"####o##o####",
		"#bbrr##rrbb#",
		"#bbr#cc#rbb#",
		"#bb##yy##bb#",
		"#bb#oooo#bb#",
		"#bb######bb#",
		"#dddddddddd#",
		"#dddddddddd#",
		".##########.",
	])
	var pal: Dictionary = {
		"y": Color(0.949, 0.788, 0.161),
		"o": Color(0.910, 0.416, 0.090),
		"b": Color(0.651, 0.369, 0.149),
		"r": Color(0.851, 0.220, 0.161),
		"d": Color(0.369, 0.200, 0.086),
		"c": PixelSprites.CREAM,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_watch_ad() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".##########.",
		"#gggggggggg#",
		"#gllllllllg#",
		"#gl#ccccccg#",
		"#gl#cc###cg#",
		"#gl#cc#ww#g#",
		"#gl#cc#ww#g#",
		"#gl#cc###cg#",
		"#gl#ccccccg#",
		"#gddddddddg#",
		"#gggggggggg#",
		".##########.",
	])
	var pal: Dictionary = {
		"g": Color(0.243, 0.537, 0.282),
		"l": Color(0.412, 0.725, 0.412),
		"d": Color(0.133, 0.310, 0.161),
		"c": Color(0.141, 0.216, 0.157),
		"w": PixelSprites.CREAM,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_gear() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		"....####....",
		".##.#cc#.##.",
		"#cc##cc##cc#",
		"#cmmccccmmc#",
		".#mc####cm#.",
		"##mc#..#cm##",
		"#ccc#..#cmd#",
		"##md####dm##",
		".#ddmmmmdd#.",
		"#dd##dd##dd#",
		".##.#dd#.##.",
		"....####....",
	])
	var pal: Dictionary = {
		"c": PixelSprites.CREAM,
		"m": Color(0.765, 0.706, 0.592),
		"d": Color(0.486, 0.431, 0.349),
	}
	return PixelSprites.from_ascii(rows, pal)
