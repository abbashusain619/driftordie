extends Control

signal pause_pressed()

var _score_lbl: Label = null
var _best_lbl: Label = null
var _combo_lbl: Label = null
var _combo_bar: ProgressBar = null
var _timer_lbl: Label = null
var _phase_lbl: Label = null
var _shield_pill: PanelContainer = null
var _boost_pill: PanelContainer = null
var _boost_lbl: Label = null
var _phase_tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var top_margin: MarginContainer = MarginContainer.new()
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 24)
	add_child(top_margin)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_row)

	# Top-left: Score + Combo
	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 2)
	top_row.add_child(left_box)

	_score_lbl = Label.new()
	_score_lbl.text = "0"
	UIThemeHelper.style_label(_score_lbl, 30, UIThemeHelper.COL_TEXT, 4)
	left_box.add_child(_score_lbl)

	_best_lbl = Label.new()
	_best_lbl.text = "BEST 0"
	UIThemeHelper.style_label(_best_lbl, 12, UIThemeHelper.COL_MUTED, 2)
	left_box.add_child(_best_lbl)

	var combo_row: HBoxContainer = HBoxContainer.new()
	combo_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_row.add_theme_constant_override("separation", 6)
	left_box.add_child(combo_row)

	_combo_lbl = Label.new()
	_combo_lbl.text = "x2"
	_combo_lbl.visible = false
	UIThemeHelper.style_label(_combo_lbl, 16, UIThemeHelper.COL_GOLD, 3)
	combo_row.add_child(_combo_lbl)

	_combo_bar = ProgressBar.new()
	_combo_bar.custom_minimum_size = Vector2(92.0, 7.0)
	_combo_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_combo_bar.max_value = 1.0
	_combo_bar.value = 0.0
	_combo_bar.show_percentage = false
	_combo_bar.visible = false
	_combo_bar.add_theme_stylebox_override("background", UIThemeHelper.make_progress_bg())
	_combo_bar.add_theme_stylebox_override("fill", UIThemeHelper.make_progress_fill(UIThemeHelper.COL_GOLD))
	combo_row.add_child(_combo_bar)

	# Top-center: Survival clock + phase toast
	var center_box: VBoxContainer = VBoxContainer.new()
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	top_row.add_child(center_box)

	_timer_lbl = Label.new()
	_timer_lbl.text = "00:00"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_timer_lbl, 24, UIThemeHelper.COL_CYAN, 4)
	center_box.add_child(_timer_lbl)

	_phase_lbl = Label.new()
	_phase_lbl.text = ""
	_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_lbl.modulate.a = 0.0
	UIThemeHelper.style_label(_phase_lbl, 13, UIThemeHelper.COL_MAGENTA, 3)
	center_box.add_child(_phase_lbl)

	# Top-right: 56x56 Pause button
	var right_box: HBoxContainer = HBoxContainer.new()
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.alignment = BoxContainer.ALIGNMENT_END
	top_row.add_child(right_box)

	var pause_btn: Button = Button.new()
	pause_btn.text = "||"
	pause_btn.custom_minimum_size = Vector2(56.0, 56.0)
	UIThemeHelper.style_button(pause_btn, UIThemeHelper.COL_CYAN, 20, 56.0, false)
	pause_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		pause_pressed.emit()
	)
	right_box.add_child(pause_btn)

	# Bottom status pill bar (above mobile controls)
	var status_row: HBoxContainer = HBoxContainer.new()
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	status_row.offset_top = -270.0
	status_row.offset_bottom = -224.0
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 12)
	add_child(status_row)

	_shield_pill = _make_pill("SHIELD", UIThemeHelper.COL_CYAN)
	_shield_pill.visible = false
	status_row.add_child(_shield_pill)

	_boost_pill = PanelContainer.new()
	_boost_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boost_pill.add_theme_stylebox_override("panel", UIThemeHelper.make_button(UIThemeHelper.COL_GOLD, Color(0.22, 0.16, 0.03, 0.85), 16, 2))
	_boost_pill.visible = false
	_boost_lbl = Label.new()
	_boost_lbl.text = "BOOST 4.0s"
	UIThemeHelper.style_label(_boost_lbl, 14, UIThemeHelper.COL_GOLD, 2)
	_boost_pill.add_child(_boost_lbl)
	status_row.add_child(_boost_pill)


func _make_pill(text: String, color: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_button(color, Color(color.r * 0.15, color.g * 0.15, color.b * 0.15, 0.85), 16, 2))
	var lbl: Label = Label.new()
	lbl.text = text
	UIThemeHelper.style_label(lbl, 14, color, 2)
	panel.add_child(lbl)
	return panel


func set_score(score: int, best_score: int) -> void:
	if _score_lbl != null:
		_score_lbl.text = str(score)
	if _best_lbl != null:
		_best_lbl.text = "BEST %d" % best_score


func set_combo(combo: int, time_ratio: float) -> void:
	if _combo_lbl == null or _combo_bar == null:
		return
	var show_combo: bool = combo > 1 and time_ratio > 0.0
	_combo_lbl.visible = show_combo
	_combo_bar.visible = show_combo
	if show_combo:
		_combo_lbl.text = "x%d" % combo
		_combo_bar.value = clampf(time_ratio, 0.0, 1.0)


func set_survival_time(seconds: float) -> void:
	if _timer_lbl != null:
		_timer_lbl.text = UIThemeHelper.format_time(seconds)


func show_phase_toast(phase_name: String) -> void:
	if _phase_lbl == null:
		return
	_phase_lbl.text = phase_name
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
	_phase_lbl.modulate.a = 0.0
	_phase_tween = create_tween()
	_phase_tween.tween_property(_phase_lbl, "modulate:a", 1.0, 0.22)
	_phase_tween.tween_interval(1.6)
	_phase_tween.tween_property(_phase_lbl, "modulate:a", 0.0, 0.55)


func set_status(has_shield: bool, boost_time_left: float) -> void:
	if _shield_pill != null:
		_shield_pill.visible = has_shield
	if _boost_pill != null and _boost_lbl != null:
		_boost_pill.visible = boost_time_left > 0.0
		if boost_time_left > 0.0:
			_boost_lbl.text = "BOOST %.1fs" % boost_time_left
