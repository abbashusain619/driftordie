extends Control

signal play_pressed()
signal toggle_controls_pressed()
signal settings_pressed()

const RetroLogoScript: GDScript = preload("res://scripts/ui/retro_logo.gd")

var _best_score_lbl: Label = null
var _best_time_lbl: Label = null
var _controls_btn: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_stats()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.42)
	add_child(dim)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 44)
	add_child(margin)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.alignment = BoxContainer.ALIGNMENT_CENTER
	root_box.add_theme_constant_override("separation", 18)
	margin.add_child(root_box)

	var logo: Control = RetroLogoScript.new() as Control
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(logo)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 10.0
	root_box.add_child(spacer)

	# Raw coin-op HI-SCORE / BEST TIME strip
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_CREAM, 0.94, 0, 3))
	root_box.add_child(card)

	var stats_row: HBoxContainer = HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 20)
	card.add_child(stats_row)

	var score_col: VBoxContainer = VBoxContainer.new()
	score_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(score_col)
	var score_title: Label = Label.new()
	score_title.text = "HI-SCORE"
	score_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(score_title, 13, UIThemeHelper.COL_MUTED, 1)
	score_col.add_child(score_title)
	_best_score_lbl = Label.new()
	_best_score_lbl.text = "0"
	_best_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_best_score_lbl, 28, UIThemeHelper.COL_GOLD, 2)
	score_col.add_child(_best_score_lbl)

	var time_col: VBoxContainer = VBoxContainer.new()
	time_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(time_col)
	var time_title: Label = Label.new()
	time_title.text = "BEST TIME"
	time_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(time_title, 13, UIThemeHelper.COL_MUTED, 1)
	time_col.add_child(time_title)
	_best_time_lbl = Label.new()
	_best_time_lbl.text = "00:00"
	_best_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_best_time_lbl, 28, UIThemeHelper.COL_CREAM, 2)
	time_col.add_child(_best_time_lbl)

	var spacer2: Control = Control.new()
	spacer2.custom_minimum_size.y = 8.0
	root_box.add_child(spacer2)

	var play_btn: Button = Button.new()
	play_btn.text = "START"
	UIThemeHelper.style_button(play_btn, UIThemeHelper.COL_RED, 28, 68.0, true)
	play_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		play_pressed.emit()
	)
	root_box.add_child(play_btn)

	_controls_btn = Button.new()
	UIThemeHelper.style_button(_controls_btn, UIThemeHelper.COL_GOLD, 16, 56.0, false)
	_controls_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		toggle_controls_pressed.emit()
	)
	root_box.add_child(_controls_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "OPTIONS"
	UIThemeHelper.style_button(settings_btn, UIThemeHelper.COL_CREAM, 18, 56.0, false)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		settings_pressed.emit()
	)
	root_box.add_child(settings_btn)


func refresh_stats() -> void:
	if _best_score_lbl != null:
		_best_score_lbl.text = str(SaveManager.high_score)
	if _best_time_lbl != null:
		_best_time_lbl.text = UIThemeHelper.format_time(SaveManager.best_time)
	if _controls_btn != null:
		var is_stick: bool = SaveManager.control_mode == SaveManager.CONTROL_ANALOG_STICK
		_controls_btn.text = "CTRL: STICK" if is_stick else "CTRL: TOUCH SIDES"
