extends Control

signal resume_pressed()
signal settings_pressed()
signal restart_pressed()
signal main_menu_pressed()


var _safe_margin: MarginContainer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()


func _apply_safe_area() -> void:
	if _safe_margin != null:
		UIThemeHelper.apply_safe_margins(_safe_margin, get_viewport_rect().size, 16)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.68)
	add_child(dim)

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)

	var center: CenterContainer = CenterContainer.new()
	_safe_margin.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(360.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_CREAM, 0.96, 0, 3))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 34, UIThemeHelper.COL_GOLD, 3)
	box.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "RESUME"
	UIThemeHelper.style_button(resume_btn, UIThemeHelper.COL_RED, 20, 56.0, true)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		resume_pressed.emit()
	)
	box.add_child(resume_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "OPTIONS"
	UIThemeHelper.style_button(settings_btn, UIThemeHelper.COL_GOLD, 18, 56.0, false)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		settings_pressed.emit()
	)
	box.add_child(settings_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "RETRY"
	UIThemeHelper.style_button(restart_btn, UIThemeHelper.COL_ORANGE, 18, 56.0, false)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		restart_pressed.emit()
	)
	box.add_child(restart_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "HOME"
	UIThemeHelper.style_button(menu_btn, UIThemeHelper.COL_CREAM, 18, 56.0, false)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		main_menu_pressed.emit()
	)
	box.add_child(menu_btn)
