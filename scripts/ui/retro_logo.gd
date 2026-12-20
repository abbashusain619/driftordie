extends Control

const PIXEL_SIZE: int = 9
const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)
const ORANGE: Color = Color(0.910, 0.416, 0.090, 1.0)
const RED: Color = Color(0.851, 0.220, 0.161, 1.0)

const GLYPHS: Dictionary = {
	"D": [
		"11110",
		"10001",
		"10001",
		"10001",
		"10001",
		"10001",
		"11110",
	],
	"R": [
		"11110",
		"10001",
		"10001",
		"11110",
		"10100",
		"10010",
		"10001",
	],
	"I": [
		"11111",
		"00100",
		"00100",
		"00100",
		"00100",
		"00100",
		"11111",
	],
	"F": [
		"11111",
		"10000",
		"10000",
		"11110",
		"10000",
		"10000",
		"10000",
	],
	"T": [
		"11111",
		"00100",
		"00100",
		"00100",
		"00100",
		"00100",
		"00100",
	],
	"O": [
		"01110",
		"10001",
		"10001",
		"10001",
		"10001",
		"10001",
		"01110",
	],
	"E": [
		"11111",
		"10000",
		"10000",
		"11110",
		"10000",
		"10000",
		"11111",
	],
	" ": [
		"000",
		"000",
		"000",
		"000",
		"000",
		"000",
		"000",
	],
}


func _ready() -> void:
	custom_minimum_size = Vector2(420.0, 178.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var lines: PackedStringArray = PackedStringArray(["DRIFT", "OR DIE"])
	var gap_y: int = 3
	var total_h_px: int = (lines.size() * 7 + (lines.size() - 1) * gap_y) * PIXEL_SIZE
	var start_y: float = floor((size.y - float(total_h_px)) * 0.5)

	for line_idx in lines.size():
		var word: String = lines[line_idx]
		var word_cols: int = _measure_word_cols(word)
		var start_x: float = floor((size.x - float(word_cols * PIXEL_SIZE)) * 0.5)
		var base_y: float = start_y + float(line_idx * (7 + gap_y) * PIXEL_SIZE)
		_draw_word(word, start_x, base_y)


func _measure_word_cols(word: String) -> int:
	var cols: int = 0
	for i in word.length():
		var rows: Array = GLYPHS.get(word[i], GLYPHS[" "])
		cols += str(rows[0]).length()
		if i < word.length() - 1:
			cols += 1
	return cols


func _draw_word(word: String, start_x: float, base_y: float) -> void:
	var cursor_x: float = start_x
	var s: float = float(PIXEL_SIZE)
	var cells: Array[Dictionary] = []

	for i in word.length():
		var rows: Array = GLYPHS.get(word[i], GLYPHS[" "])
		var w: int = str(rows[0]).length()
		for r in rows.size():
			var row_str: String = str(rows[r])
			for c in row_str.length():
				if row_str[c] == "1":
					cells.append({"pos": Vector2(cursor_x + float(c) * s, base_y + float(r) * s), "row": r})
		cursor_x += float(w + 1) * s

	# 1. Hard 3D ink drop shadow + border thickness
	for cell in cells:
		var p: Vector2 = cell["pos"]
		draw_rect(Rect2(p + Vector2(-2.0, -2.0), Vector2(s + 4.0, s + 4.0)), INK)
		draw_rect(Rect2(p + Vector2(5.0, 6.0), Vector2(s + 2.0, s + 2.0)), INK)

	# 2. Classic 80s arcade sunset band (cream -> gold -> orange -> red)
	for cell in cells:
		var p: Vector2 = cell["pos"]
		var r: int = int(cell["row"])
		var fill: Color = RED
		if r == 0:
			fill = CREAM
		elif r <= 2:
			fill = GOLD
		elif r <= 4:
			fill = ORANGE
		draw_rect(Rect2(p, Vector2(s, s)), fill)
