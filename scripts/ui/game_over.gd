extends Control

signal retry_pressed()
signal double_coins_pressed()
signal garage_pressed()
signal main_menu_pressed()

var _cause_lbl: Label = null
var _new_best_lbl: Label = null
var _score_val: Label = null
var _best_val: Label = null
var _time_val: Label = null
var _kills_val: Label = null
var _combo_val: Label = null
var _coins_val: Label = null
var _double_btn: Button = null
var _last_run_coins: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(390.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_RED, 0.96, 0, 3))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 36, UIThemeHelper.COL_RED, 3)
	box.add_child(title)

	_cause_lbl = Label.new()
	_cause_lbl.text = "HIT: MISSILE"
	_cause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_cause_lbl, 14, UIThemeHelper.COL_MUTED, 1)
	box.add_child(_cause_lbl)

	_new_best_lbl = Label.new()
	_new_best_lbl.text = "NEW HI-SCORE!"
	_new_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_best_lbl.visible = false
	UIThemeHelper.style_label(_new_best_lbl, 18, UIThemeHelper.COL_GOLD, 2)
	box.add_child(_new_best_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)

	_score_val = _add_stat_row(grid, "SCORE", UIThemeHelper.COL_CREAM)
	_best_val = _add_stat_row(grid, "HI-SCORE", UIThemeHelper.COL_GOLD)
	_time_val = _add_stat_row(grid, "TIME", UIThemeHelper.COL_CREAM)
	_kills_val = _add_stat_row(grid, "KILLS", UIThemeHelper.COL_GREEN)
	_combo_val = _add_stat_row(grid, "MAX COMBO", UIThemeHelper.COL_ORANGE)
	_coins_val = _add_stat_row(grid, "COINS", UIThemeHelper.COL_GOLD)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 6.0
	box.add_child(spacer)

	_double_btn = Button.new()
	_double_btn.text = "2X COINS  [AD]"
	_double_btn.visible = false
	_double_btn.pressed.connect(func() -> void:
		if _double_btn.disabled:
			return
		AudioManager.play("ui_click")
		double_coins_pressed.emit()
	)
	box.add_child(_double_btn)

	var retry_btn: Button = Button.new()
	retry_btn.text = "RETRY"
	UIThemeHelper.style_button(retry_btn, UIThemeHelper.COL_RED, 22, 62.0, true)
	retry_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		retry_pressed.emit()
	)
	box.add_child(retry_btn)

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 10)
	box.add_child(nav_row)

	var garage_btn: Button = Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(garage_btn, UIThemeHelper.COL_GOLD, 18, 56.0, false)
	garage_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		garage_pressed.emit()
	)
	nav_row.add_child(garage_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "TITLE"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(menu_btn, UIThemeHelper.COL_CREAM, 18, 56.0, false)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		main_menu_pressed.emit()
	)
	nav_row.add_child(menu_btn)


func _add_stat_row(grid: GridContainer, label_text: String, val_color: Color) -> Label:
	var k: Label = Label.new()
	k.text = label_text
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_label(k, 14, UIThemeHelper.COL_MUTED, 1)
	grid.add_child(k)

	var v: Label = Label.new()
	v.text = "0"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIThemeHelper.style_label(v, 18, val_color, 2)
	grid.add_child(v)
	return v


func show_results(cause: String, score: int, best_score: int, survival_time: float, kills: int, max_combo: int, is_new_best: bool, run_coins: int = 0, total_coins: int = 0) -> void:
	_last_run_coins = run_coins
	if _cause_lbl != null:
		_cause_lbl.text = "HIT: %s" % cause
	if _new_best_lbl != null:
		_new_best_lbl.visible = is_new_best
	if _score_val != null:
		_score_val.text = str(score)
	if _best_val != null:
		_best_val.text = str(best_score)
	if _time_val != null:
		_time_val.text = UIThemeHelper.format_time(survival_time)
	if _kills_val != null:
		_kills_val.text = str(kills)
	if _combo_val != null:
		_combo_val.text = "x%d" % max_combo
	refresh_wallet(total_coins)


func refresh_wallet(total_coins: int) -> void:
	if _coins_val != null:
		_coins_val.text = "+%d  (%d)" % [_last_run_coins, total_coins]


func set_double_coins_available(run_coins: int, available: bool) -> void:
	if _double_btn == null:
		return
	var show_btn: bool = available and run_coins >= 5
	_double_btn.visible = show_btn
	if show_btn:
		_double_btn.disabled = false
		_double_btn.text = "2X COINS  (+%d)  [AD]" % run_coins
		UIThemeHelper.style_button(_double_btn, UIThemeHelper.COL_GOLD, 17, 54.0, true)


func mark_double_coins_claimed(new_run_coins: int, total_coins: int) -> void:
	_last_run_coins = new_run_coins
	refresh_wallet(total_coins)
	if _double_btn != null:
		_double_btn.visible = true
		_double_btn.disabled = true
		_double_btn.text = "2X COINS CLAIMED!"
		UIThemeHelper.style_button(_double_btn, UIThemeHelper.COL_GREEN, 16, 54.0, true)
