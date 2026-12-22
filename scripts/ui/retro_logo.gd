extends Control

const TOP_PIXEL_SIZE: int = 8
const SUB_PIXEL_SIZE: int = 7
const SHEAR_STEP: float = 1.6
const SHEEN_CYCLE: float = 3.2

const INK: Color = Color(0.106, 0.078, 0.071, 1.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)
const GOLD: Color = Color(0.949, 0.788, 0.161, 1.0)
const ORANGE: Color = Color(0.910, 0.416, 0.090, 1.0)
const RED: Color = Color(0.851, 0.220, 0.161, 1.0)
const DEEP_RED: Color = Color(0.600, 0.129, 0.094, 1.0)

const GLYPHS: Dictionary = {
	"D": [
		"1111100",
		"1111110",
		"1100011",
		"1100011",
		"1100011",
		"1100011",
		"1111110",
		"1111100",
	],
	"R": [
		"1111110",
		"1111111",
		"1100011",
		"1111110",
		"1111100",
		"1101110",
		"1100111",
		"1100011",
	],
	"I": [
		"1111111",
		"1111111",
		"0011100",
		"0011100",
		"0011100",
		"0011100",
		"1111111",
		"1111111",
	],
	"F": [
		"1111111",
		"1111111",
		"1100000",
		"1111110",
		"1111110",
		"1100000",
		"1100000",
		"1100000",
	],
	"T": [
		"1111111",
		"1111111",
		"0011100",
		"0011100",
		"0011100",
		"0011100",
		"0011100",
		"0011100",
	],
	"O": [
		"0111110",
		"1111111",
		"1100011",
		"1100011",
		"1100011",
		"1100011",
		"1111111",
		"0111110",
	],
	"E": [
		"1111111",
		"1111111",
		"1100000",
		"1111110",
		"1111110",
		"1100000",
		"1111111",
		"1111111",
	],
	" ": [
		"000",
		"000",
		"000",
		"000",
		"000",
		"000",
		"000",
		"000",
	],
}

var _sheen_time: float = 0.0
var _was_sheen_active: bool = true
var _top_cells: Array[Dictionary] = []
var _sub_cells: Array[Dictionary] = []
var _cached_size: Vector2 = Vector2(-1.0, -1.0)


func _ready() -> void:
	custom_minimum_size = Vector2(440.0, 186.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild_cell_cache()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sheen_time = fmod(_sheen_time + delta, SHEEN_CYCLE)
	var sheen_active: bool = _sheen_time < 1.05
	if sheen_active or _was_sheen_active:
		_was_sheen_active = sheen_active
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_rebuild_cell_cache()
		queue_redraw()


func _rebuild_cell_cache() -> void:
	_cached_size = size
	var top_w: float = float(_measure_word_cols("DRIFT") * TOP_PIXEL_SIZE) + 7.0 * SHEAR_STEP
	var sub_w: float = float(_measure_word_cols("OR DIE") * SUB_PIXEL_SIZE) + 7.0 * SHEAR_STEP
	var top_h: float = float(8 * TOP_PIXEL_SIZE)
	var sub_h: float = float(8 * SUB_PIXEL_SIZE)
	var line_gap: float = 12.0
	var flag_gap: float = 12.0
	var flag_h: float = 22.0
	var total_h: float = top_h + line_gap + sub_h + flag_gap + flag_h
	var start_y: float = floor((size.y - total_h) * 0.5)
	_top_cells = _build_word_cells("DRIFT", floor((size.x - top_w) * 0.5), start_y, TOP_PIXEL_SIZE)
	_sub_cells = _build_word_cells("OR DIE", floor((size.x - sub_w) * 0.5), start_y + top_h + line_gap, SUB_PIXEL_SIZE)


func _draw() -> void:
	if size != _cached_size:
		_rebuild_cell_cache()
	var top_h: float = float(8 * TOP_PIXEL_SIZE)
	var sub_h: float = float(8 * SUB_PIXEL_SIZE)
	var line_gap: float = 12.0
	var flag_gap: float = 12.0
	var flag_h: float = 22.0
	var total_h: float = top_h + line_gap + sub_h + flag_gap + flag_h
	var start_y: float = floor((size.y - total_h) * 0.5)

	var sheen_norm: float = _sheen_time / 1.05
	var sheen_active: bool = _sheen_time < 1.05
	var sheen_x: float = lerpf(-40.0, size.x + 60.0, sheen_norm)

	_draw_cached_cells(_top_cells, TOP_PIXEL_SIZE, sheen_active, sheen_x)
	_draw_cached_cells(_sub_cells, SUB_PIXEL_SIZE, sheen_active, sheen_x)
	_draw_checkered_bar(start_y + top_h + line_gap + sub_h + flag_gap, minf(size.x - 36.0, 352.0))


func _measure_word_cols(word: String) -> int:
	var cols: int = 0
	for i in word.length():
		var rows: Array = GLYPHS.get(word[i], GLYPHS[" "])
		cols += str(rows[0]).length()
		if i < word.length() - 1:
			cols += 1
	return cols


func _build_word_cells(word: String, start_x: float, base_y: float, px_size: int) -> Array[Dictionary]:
	var cursor_x: float = start_x
	var s: float = float(px_size)
	var cells: Array[Dictionary] = []

	for i in word.length():
		var rows: Array = GLYPHS.get(word[i], GLYPHS[" "])
		var w: int = str(rows[0]).length()
		for r in rows.size():
			var row_str: String = str(rows[r])
			var shear_x: float = float(7 - r) * SHEAR_STEP
			for c in row_str.length():
				if row_str[c] == "1":
					cells.append({
						"pos": Vector2(cursor_x + float(c) * s + shear_x, base_y + float(r) * s),
						"row": r,
					})
		cursor_x += float(w + 1) * s
	return cells


func _draw_cached_cells(cells: Array[Dictionary], px_size: int, sheen_active: bool, sheen_x: float) -> void:
	var s: float = float(px_size)

	# Pass 1: Deep hard ink extrusion & 2px crisp outline
	for cell in cells:
		var p: Vector2 = cell["pos"]
		draw_rect(Rect2(p + Vector2(5.0, 6.0), Vector2(s + 2.0, s + 2.0)), INK)
		draw_rect(Rect2(p + Vector2(-2.0, -2.0), Vector2(s + 4.0, s + 4.0)), INK)

	# Pass 2: Sunset arcade row bands
	for cell in cells:
		var p: Vector2 = cell["pos"]
		var r: int = int(cell["row"])
		var fill: Color = DEEP_RED
		if r == 0:
			fill = CREAM
		elif r <= 2:
			fill = GOLD
		elif r <= 4:
			fill = ORANGE
		elif r <= 6:
			fill = RED
		draw_rect(Rect2(p, Vector2(s, s)), fill)

	# Pass 3: Stepped diagonal cream glint sweeping across marquee
	if sheen_active:
		for cell in cells:
			var p: Vector2 = cell["pos"]
			var band_x: float = p.x + float(int(cell["row"])) * 6.0
			if absf(band_x - sheen_x) < 12.0:
				draw_rect(Rect2(p, Vector2(s, s)), CREAM)


func _draw_checkered_bar(top_y: float, bar_w: float) -> void:
	var sq: float = 8.0
	var cols: int = maxi(8, int(floor(bar_w / sq)))
	var real_w: float = float(cols) * sq
	var x0: float = floor((size.x - real_w) * 0.5)
	var h: float = sq * 2.0

	draw_rect(Rect2(x0 - 3.0, top_y - 3.0, real_w + 6.0, h + 11.0), INK)
	for r in 2:
		for c in cols:
			var col: Color = CREAM if (r + c) % 2 == 0 else INK
			draw_rect(Rect2(x0 + float(c) * sq, top_y + float(r) * sq, sq, sq), col)
	draw_rect(Rect2(x0, top_y + h + 2.0, real_w, 3.0), RED)
