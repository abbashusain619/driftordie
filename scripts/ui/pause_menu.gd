extends Control

signal resume_pressed()
signal settings_pressed()
signal restart_pressed()
signal main_menu_pressed()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.025, 0.06, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(360.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_CYAN, 0.94, 20, 2))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 34, UIThemeHelper.COL_CYAN, 4)
	box.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "RESUME"
	UIThemeHelper.style_button(resume_btn, UIThemeHelper.COL_CYAN, 20, 58.0, true)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		resume_pressed.emit()
	)
	box.add_child(resume_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "SETTINGS"
	UIThemeHelper.style_button(settings_btn, UIThemeHelper.COL_VIOLET, 18, 56.0, false)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		settings_pressed.emit()
	)
	box.add_child(settings_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "RESTART"
	UIThemeHelper.style_button(restart_btn, UIThemeHelper.COL_GOLD, 18, 56.0, false)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		restart_pressed.emit()
	)
	box.add_child(restart_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "MAIN MENU"
	UIThemeHelper.style_button(menu_btn, UIThemeHelper.COL_MUTED, 18, 56.0, false)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		main_menu_pressed.emit()
	)
	box.add_child(menu_btn)
