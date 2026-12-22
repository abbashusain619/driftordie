class_name CarSpritesPro
extends RefCounted

const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const TIRE: Color = Color(0.133, 0.110, 0.102, 1.0)
const TIRE_HI: Color = Color(0.247, 0.220, 0.208, 1.0)
const GLASS: Color = Color(0.180, 0.278, 0.353, 1.0)
const GLASS_HI: Color = Color(0.494, 0.659, 0.776, 1.0)
const HEADLIGHT: Color = Color(1.000, 0.910, 0.482, 1.0)
const CHROME: Color = Color(0.796, 0.792, 0.761, 1.0)
const TRIM: Color = Color(0.173, 0.149, 0.141, 1.0)


static func build_sprite(car_id: String) -> ImageTexture:
	match car_id:
		"drift_jdm":
			return _build_drift_jdm()
		"police":
			return _build_police()
		"monster":
			return _build_monster()
		"supercar":
			return _build_supercar()
		_:
			return _build_hyper()


static func _build_drift_jdm() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".####.###............######.....",
		"#krr#.#ttuttt######ttutut##.....",
		"#kcc##hhhhhcccccccccchhhhhkk#...",
		"#kcc#hcccccrcccccccccrrrrrhkk#..",
		"#kcc#hccwwlcccccccwwllkkrrkky#..",
		"#kcc#hcwwllcccccccwwllkkrkkkyc#.",
		"#kcc#hcwwrhhhhhhhhhrrkkrkkyyy##.",
		"#krr#hcrrrrrrrrrrrrrrrrrrrrryy#.",
		"#kcc#hccrrrrrrrrrrrrrrrrrrrryy#.",
		"#kcc#dccrrrrrrrrrrrrrrrrrrrryy#.",
		"#krr#dcrrrrrrrrrrrrrrrrrrrrryy#.",
		"#kcc#dcwwrddhhhhhhrddkkrkkyyy##.",
		"#kcc#dcwwllcccccccwwllkkrkkkyc#.",
		"#kcc#dccwwlcccccccwwllkkrrkky#..",
		"#kcc#dcccccrcdddddcccrrrrrdkk#..",
		"#kcc##dddddcccccccccddddddkk#...",
		"#krr#.#ttuttt######ttutut##.....",
		".####.###............######.....",
	])
	var pal: Dictionary = {
		"h": Color(0.992, 0.969, 0.902), "c": CREAM,
		"d": Color(0.761, 0.714, 0.616), "r": Color(0.851, 0.220, 0.161),
		"k": TRIM, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI,
		"t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_police() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".....######..........######.....",
		"...##ttuttt##########ttuttt##...",
		"..#kkhhhhhhhhhhhhhhhhhhhhhhkk#..",
		".#kkkkkkkkcccccccccckkkkkkkkk#..",
		"#tkkkkwwlccccrbbbccccwwlkkky#s#.",
		"#skkkkwwlccccrbbbccccwwlkkyc#s#.",
		"#kkkkkwwlccccrcbcgcccwwlkkyy#s#.",
		"#kkkkkccccccccrbbcccccclkkky#s#.",
		"#kkkkkccccccccrbbcccccclkkky#s#.",
		"#kkkkkccccccccbbbcccccclkkky#s#.",
		"#kkkkkccccccccbbbcccccclkkky#s#.",
		"#kkkkkwwlccccbcbbgcccwwlkkyy#s#.",
		"#skkkkwwlccccbbbbccccwwlkkyc#s#.",
		"#tkkkkwwlccccbbbbccccwwlkkky#s#.",
		".#kkddddddccccccccccddddddddk#..",
		"..#kkddddddddddddddddddddddkk#..",
		"...##ttuttt##########ttuttt##...",
		".....######..........######.....",
	])
	var pal: Dictionary = {
		"h": Color(0.329, 0.341, 0.373), "k": Color(0.133, 0.137, 0.157),
		"d": Color(0.086, 0.090, 0.106), "c": CREAM,
		"r": Color(0.941, 0.220, 0.180), "b": Color(0.220, 0.561, 0.961),
		"g": Color(0.949, 0.976, 1.0), "s": CHROME,
		"t": TIRE, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI,
		"u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_monster() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".########............########...",
		"#ttututut#..........#ttututut#..",
		"#utututut#..######..#utututut#..",
		".##k##k##.##hhhhhh##.##k##k##...",
		"..#ssss##hhoooooooohh##syss#....",
		".#skkss#hoggkkkyykggoh#syyys##..",
		".#kkss#hooggwwlllwkgooh#cyy#s#..",
		".#ksss#hooggwwlllwkgooh#yyy#s#..",
		".#ksss#dooggwwlllwkgooh#yyy#s#..",
		".#ksss#dooggwwlllwkgooh#yyy#s#..",
		".#ksss#dooggwwlllwkgooh#yyy#s#..",
		".#kkss#doodgwwlllwkgood#cyy#s#..",
		".#skkss#ddggkkkyykggdd#syyys##..",
		"..#ssss##dddddddddd##sssyss#....",
		".##k##k##.##dddddd##.##k##k##...",
		"#utututut#..######..#utututut#..",
		"#ttututut#..........#ttututut#..",
		".########............########...",
	])
	var pal: Dictionary = {
		"h": Color(0.980, 0.569, 0.220), "o": Color(0.910, 0.416, 0.090),
		"d": Color(0.588, 0.220, 0.059), "g": Color(0.949, 0.788, 0.161),
		"k": TRIM, "s": CHROME, "c": CREAM,
		"y": HEADLIGHT, "w": GLASS, "l": GLASS_HI,
		"t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_supercar() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".....#####...........#####......",
		"...##ttutt##.......##ttutt##....",
		"..#hhvvvvvvv#######vvvvvvvhh#...",
		".#hvvkkkvvvvvvvvvvvvvvvvvvvvh#..",
		"#tkvkggkvvvwwllllllwwvvvvvvvy#..",
		"#skvkvgkvvwwllllllllwwvvvvvyc#..",
		"#kkvvvvvvkwwlvvvvvvlwwvvvvvyy##.",
		"#kkvvvvvvvwwvvvvvvvvwwvvvvvvyy#.",
		"#kkvvvvvvvwwvvvvvvvvwwvvvvvvyy#.",
		"#kkvvvvvvvwwvvvvvvvvwwvvvvvvyy#.",
		"#kkvvvvvvkwwlvvvvvvlwwvvvvvyy##.",
		"#skdkvgkddwwllllllllwwdddddyc#..",
		"#tkdkggkdddwwllllllwwdddddddy#..",
		".#dddkkkddddddddddddddddddddh#..",
		"..#ddddddddd#######ddddddddh#...",
		"...##ttutt##.......##ttutt##....",
		".....#####...........#####......",
		"................................",
	])
	var pal: Dictionary = {
		"h": Color(0.831, 0.549, 0.980), "v": Color(0.600, 0.263, 0.878),
		"d": Color(0.369, 0.133, 0.588), "g": Color(0.949, 0.788, 0.161),
		"k": TRIM, "s": CHROME, "c": CREAM,
		"t": TIRE, "u": TIRE_HI, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI,
	}
	return PixelSprites.from_ascii(rows, pal)


static func _build_hyper() -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".####.#####.........#####..###..",
		"#kgg##ttutt##.....##ttutt##gg#..",
		"#kcc#hgggggkk#####kkgggggh#gc#..",
		"#kgg#hgkkkkkgggggggkkkkkgg#gc#..",
		"#kgg#hgkkggwwlllllwwggkkgy#gc#..",
		"#kgg#hggkkwwllggllwwkkggyc#gc#..",
		"#kgg#hgggwwlggggggglwwgggg#yc##.",
		"#kgg#hggggggggggggggggggggggyc##",
		"#kgg#kkkkkkkkkkkkkkkkkkkkkkgyc##",
		"#kgg#kkkkkkkkkkkkkkkkkkkkkkgyc##",
		"#kgg#dggggggggggggggggggggggyc##",
		"#kgg#dgggwwlggggggglwwgggg#yc##.",
		"#kgg#dggkkwwllggllwwkkggyc#gc#..",
		"#kgg#dgkkggwwlllllwwggkkgy#gc#..",
		"#kgg#dgkkkkkdddddddkkkkkdg#gc#..",
		"#kcc#dddddddd#####dddddddd#gc#..",
		"#kgg##ttutt##.....##ttutt##gg#..",
		".####.#####.........#####..###..",
	])
	var pal: Dictionary = {
		"h": Color(1.000, 0.902, 0.431), "g": Color(0.949, 0.788, 0.161),
		"d": Color(0.678, 0.502, 0.078), "k": Color(0.141, 0.133, 0.149),
		"c": CREAM, "y": HEADLIGHT,
		"w": GLASS, "l": GLASS_HI,
		"t": TIRE, "u": TIRE_HI,
	}
	return PixelSprites.from_ascii(rows, pal)
