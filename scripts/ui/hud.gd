extends Control

signal pause_pressed()

var _top_margin: MarginContainer = null
var _status_row: HBoxContainer = null
var _pause_btn: Button = null
var _coin_lbl: Label = null
var _score_lbl: Label = null
var _best_lbl: Label = null
var _combo_row: HBoxContainer = null
var _combo_lbl: Label = null
var _combo_bar: ProgressBar = null
var _timer_lbl: Label = null
var _phase_lbl: Label = null
var _shield_pill: PanelContainer = null
var _boost_pill: PanelContainer = null
var _boost_lbl: Label = null
var _phase_tween: Tween = null
var _last_score: int = -1
var _last_best: int = -1
var _last_coins: int = -1
var _last_time_sec: int = -1
var _last_combo: int = -1
var _last_combo_vis: bool = false
var _last_shield: bool = false
var _last_boost_tenths: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()
func _apply_safe_area() -> void:
	if _top_margin == null or _status_row == null:
		return
	var insets: Dictionary = UIThemeHelper.get_safe_insets(get_viewport_rect().size)
	_top_margin.add_theme_constant_override("margin_top", 20 + int(insets["top"]))
	_top_margin.add_theme_constant_override("margin_left", 14 + int(insets["left"]))
	_top_margin.add_theme_constant_override("margin_right", 14 + int(insets["right"]))
	_status_row.offset_top = -270.0 - float(insets["bottom"])
	_status_row.offset_bottom = -224.0 - float(insets["bottom"])
func _build_ui() -> void:
	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_margin.add_theme_constant_override("margin_left", 14)
	_top_margin.add_theme_constant_override("margin_right", 14)
	_top_margin.add_theme_constant_override("margin_top", 20)
	add_child(_top_margin)
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)
	_top_margin.add_child(top_row)
	# Top-left: raw coin-op SCORE / HI
	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left_box.add_theme_constant_override("separation", 2)
	top_row.add_child(left_box)
	var score_hdr: Label = Label.new()
	score_hdr.text = "SCORE"
	UIThemeHelper.style_label(score_hdr, 11, UIThemeHelper.COL_GOLD, 2)
	left_box.add_child(score_hdr)
	_score_lbl = Label.new()
	_score_lbl.text = "0"
	UIThemeHelper.style_label(_score_lbl, 26, UIThemeHelper.COL_CREAM, 3)
	left_box.add_child(_score_lbl)
	_best_lbl = Label.new()
	_best_lbl.text = "HI 0"
	UIThemeHelper.style_label(_best_lbl, 12, UIThemeHelper.COL_GOLD, 2)
	left_box.add_child(_best_lbl)
	# Top-center: TIME + combo meter + wave flash banner
	var center_box: VBoxContainer = VBoxContainer.new()
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	center_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	center_box.add_theme_constant_override("separation", 3)
	top_row.add_child(center_box)
	var time_hdr: Label = Label.new()
	time_hdr.text = "TIME"
	time_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(time_hdr, 11, UIThemeHelper.COL_CREAM, 2)
	center_box.add_child(time_hdr)
	_timer_lbl = Label.new()
	_timer_lbl.text = "00:00"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_timer_lbl, 22, UIThemeHelper.COL_CREAM, 3)
	center_box.add_child(_timer_lbl)
	_combo_row = HBoxContainer.new()
	_combo_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_combo_row.add_theme_constant_override("separation", 6)
	_combo_row.visible = false
	center_box.add_child(_combo_row)
	_combo_lbl = Label.new()
	_combo_lbl.text = "x2"
	UIThemeHelper.style_label(_combo_lbl, 15, UIThemeHelper.COL_GOLD, 2)
	_combo_row.add_child(_combo_lbl)
	_combo_bar = ProgressBar.new()
	_combo_bar.custom_minimum_size = Vector2(88.0, 10.0)
	_combo_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_combo_bar.max_value = 1.0
	_combo_bar.value = 0.0
	_combo_bar.show_percentage = false
	_combo_bar.add_theme_stylebox_override("background", UIThemeHelper.make_progress_bg())
	_combo_bar.add_theme_stylebox_override("fill", UIThemeHelper.make_progress_fill(UIThemeHelper.COL_GOLD))
	_combo_row.add_child(_combo_bar)
	_phase_lbl = Label.new()
	_phase_lbl.text = ""
	_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_lbl.modulate.a = 0.0
	UIThemeHelper.style_label(_phase_lbl, 14, UIThemeHelper.COL_RED, 2)
	center_box.add_child(_phase_lbl)
	# Top-right: live coin counter + square II pause button
	var right_box: HBoxContainer = HBoxContainer.new()
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_box.alignment = BoxContainer.ALIGNMENT_END
	right_box.add_theme_constant_override("separation", 10)
	top_row.add_child(right_box)
	var coin_row: HBoxContainer = HBoxContainer.new()
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_row.add_theme_constant_override("separation", 5)
	right_box.add_child(coin_row)
	var coin_icon: TextureRect = TextureRect.new()
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_icon.texture = PixelSprites.get_coin_frame(0)
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.custom_minimum_size = Vector2(20.0, 20.0)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_row.add_child(coin_icon)
	_coin_lbl = Label.new()
	_coin_lbl.text = "0"
	UIThemeHelper.style_label(_coin_lbl, 20, UIThemeHelper.COL_GOLD, 2)
	coin_row.add_child(_coin_lbl)
	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.custom_minimum_size = Vector2(56.0, 56.0)
	_pause_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UIThemeHelper.style_button(_pause_btn, UIThemeHelper.COL_CREAM, 18, 56.0, false)
	_pause_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		pause_pressed.emit()
	)
	right_box.add_child(_pause_btn)
	# Bottom blocky status tags (above mobile controls)
	_status_row = HBoxContainer.new()
	_status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_status_row.offset_top = -270.0
	_status_row.offset_bottom = -224.0
	_status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_status_row.add_theme_constant_override("separation", 12)
	add_child(_status_row)
	_shield_pill = _make_tag("[SHIELD]", UIThemeHelper.COL_BLUE)
	_shield_pill.visible = false
	_status_row.add_child(_shield_pill)
	_boost_pill = PanelContainer.new()
	_boost_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boost_pill.add_theme_stylebox_override("panel", UIThemeHelper.make_button(UIThemeHelper.COL_CREAM, UIThemeHelper.COL_ORANGE, 0, 3))
	_boost_pill.visible = false
	_boost_lbl = Label.new()
	_boost_lbl.text = "[TURBO 4.0S]"
	UIThemeHelper.style_label(_boost_lbl, 13, UIThemeHelper.COL_CREAM, 2)
	_boost_pill.add_child(_boost_lbl)
	_status_row.add_child(_boost_pill)


func _make_tag(text: String, bg_color: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_button(UIThemeHelper.COL_CREAM, bg_color, 0, 3))
	var lbl: Label = Label.new()
	lbl.text = text
	UIThemeHelper.style_label(lbl, 13, UIThemeHelper.COL_CREAM, 2)
	panel.add_child(lbl)
	return panel
func set_score(score: int, best_score: int) -> void:
	if _score_lbl != null and score != _last_score:
		_last_score = score
		_score_lbl.text = str(score)
	if _best_lbl != null and best_score != _last_best:
		_last_best = best_score
		_best_lbl.text = "HI %d" % best_score
func set_coins(count: int) -> void:
	if _coin_lbl != null and count != _last_coins:
		_last_coins = count
		_coin_lbl.text = str(count)
func set_combo(combo: int, time_ratio: float) -> void:
	if _combo_row == null or _combo_lbl == null or _combo_bar == null:
		return
	var show_combo: bool = combo > 1 and time_ratio > 0.0
	if show_combo != _last_combo_vis:
		_last_combo_vis = show_combo
		_combo_row.visible = show_combo
	if show_combo:
		if combo != _last_combo:
			_last_combo = combo
			_combo_lbl.text = "x%d" % combo
		_combo_bar.value = clampf(time_ratio, 0.0, 1.0)
func set_survival_time(seconds: float) -> void:
	var whole_sec: int = maxi(int(floor(seconds)), 0)
	if _timer_lbl != null and whole_sec != _last_time_sec:
		_last_time_sec = whole_sec
		_timer_lbl.text = UIThemeHelper.format_time(float(whole_sec))
func get_pause_rect() -> Rect2:
	return _pause_btn.get_global_rect() if _pause_btn != null else Rect2()
func show_phase_toast(phase_name: String) -> void:
	if _phase_lbl == null:
		return
	_phase_lbl.text = phase_name
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
	_phase_lbl.modulate.a = 1.0
	_phase_tween = create_tween()
	_phase_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_phase_tween.tween_interval(0.25)
	_phase_tween.tween_property(_phase_lbl, "modulate:a", 0.0, 0.01)
	_phase_tween.tween_interval(0.14)
	_phase_tween.tween_property(_phase_lbl, "modulate:a", 1.0, 0.01)
	_phase_tween.tween_interval(1.1)
	_phase_tween.tween_property(_phase_lbl, "modulate:a", 0.0, 0.01)
func set_status(has_shield: bool, boost_time_left: float) -> void:
	if _shield_pill != null and has_shield != _last_shield:
		_last_shield = has_shield
		_shield_pill.visible = has_shield
	if _boost_pill != null and _boost_lbl != null:
		var boost_tenths: int = int(ceil(boost_time_left * 10.0)) if boost_time_left > 0.0 else 0
		if boost_tenths != _last_boost_tenths:
			_last_boost_tenths = boost_tenths
			_boost_pill.visible = boost_tenths > 0
			if boost_tenths > 0:
				_boost_lbl.text = "[TURBO %.1fS]" % (float(boost_tenths) * 0.1)
