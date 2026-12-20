extends Control

signal closed()

var _touch_btn: Button = null
var _stick_btn: Button = null
var _sfx_btn: Button = null
var _vol_slider: HSlider = null
var _vol_lbl: Label = null
var _shake_btn: Button = null
var _haptics_btn: Button = null
var _reset_btn: Button = null
var _reset_armed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_controls()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.78)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(410.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_GOLD, 0.98, 0, 3))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 30, UIThemeHelper.COL_GOLD, 3)
	box.add_child(title)

	var steer_lbl: Label = Label.new()
	steer_lbl.text = "CONTROLS"
	UIThemeHelper.style_label(steer_lbl, 13, UIThemeHelper.COL_MUTED, 1)
	box.add_child(steer_lbl)

	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	box.add_child(mode_row)

	_touch_btn = Button.new()
	_touch_btn.text = "TOUCH SIDES"
	_touch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_touch_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		SaveManager.set_control_mode(SaveManager.CONTROL_TOUCH_HALVES)
		_refresh_controls()
	)
	mode_row.add_child(_touch_btn)

	_stick_btn = Button.new()
	_stick_btn.text = "ANALOG STICK"
	_stick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stick_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		SaveManager.set_control_mode(SaveManager.CONTROL_ANALOG_STICK)
		_refresh_controls()
	)
	mode_row.add_child(_stick_btn)

	_sfx_btn = Button.new()
	_sfx_btn.pressed.connect(func() -> void:
		SaveManager.set_sfx_enabled(not SaveManager.sfx_enabled)
		AudioManager.play("ui_click")
		_refresh_controls()
	)
	box.add_child(_sfx_btn)

	var vol_row: HBoxContainer = HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	box.add_child(vol_row)

	var vol_title: Label = Label.new()
	vol_title.text = "VOL"
	UIThemeHelper.style_label(vol_title, 13, UIThemeHelper.COL_MUTED, 1)
	vol_row.add_child(vol_title)

	_vol_slider = HSlider.new()
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.custom_minimum_size.y = 32.0
	_vol_slider.value_changed.connect(func(val: float) -> void:
		SaveManager.sfx_volume = clampf(val, 0.0, 1.0)
		if _vol_lbl != null:
			_vol_lbl.text = "%d%%" % int(round(SaveManager.sfx_volume * 100.0))
	)
	_vol_slider.drag_ended.connect(func(_changed: bool) -> void:
		SaveManager.set_sfx_volume(_vol_slider.value)
		AudioManager.play("ui_click")
	)
	vol_row.add_child(_vol_slider)

	_vol_lbl = Label.new()
	_vol_lbl.custom_minimum_size.x = 46.0
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIThemeHelper.style_label(_vol_lbl, 14, UIThemeHelper.COL_GOLD, 1)
	vol_row.add_child(_vol_lbl)

	_shake_btn = Button.new()
	_shake_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		SaveManager.set_screen_shake_enabled(not SaveManager.screen_shake_enabled)
		_refresh_controls()
	)
	box.add_child(_shake_btn)

	_haptics_btn = Button.new()
	_haptics_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		SaveManager.set_haptics_enabled(not SaveManager.haptics_enabled)
		_refresh_controls()
	)
	box.add_child(_haptics_btn)

	_reset_btn = Button.new()
	_reset_btn.pressed.connect(_on_reset_pressed)
	box.add_child(_reset_btn)

	var back_btn: Button = Button.new()
	back_btn.text = "BACK"
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_RED, 20, 56.0, true)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_reset_armed = false
		closed.emit()
	)
	box.add_child(back_btn)


func open_panel() -> void:
	_reset_armed = false
	_refresh_controls()
	visible = true


func _on_reset_pressed() -> void:
	AudioManager.play("ui_click")
	if not _reset_armed:
		_reset_armed = true
		_refresh_controls()
		return
	_reset_armed = false
	SaveManager.reset_stats()
	_refresh_controls()


func _refresh_controls() -> void:
	if _touch_btn == null:
		return
	var is_stick: bool = SaveManager.control_mode == SaveManager.CONTROL_ANALOG_STICK
	UIThemeHelper.style_button(_touch_btn, UIThemeHelper.COL_GOLD if not is_stick else UIThemeHelper.COL_MUTED, 14, 52.0, not is_stick)
	UIThemeHelper.style_button(_stick_btn, UIThemeHelper.COL_GOLD if is_stick else UIThemeHelper.COL_MUTED, 14, 52.0, is_stick)

	_sfx_btn.text = "SFX: ON" if SaveManager.sfx_enabled else "SFX: OFF"
	UIThemeHelper.style_button(_sfx_btn, UIThemeHelper.COL_GREEN if SaveManager.sfx_enabled else UIThemeHelper.COL_MUTED, 16, 52.0, SaveManager.sfx_enabled)

	_vol_slider.set_value_no_signal(SaveManager.sfx_volume)
	_vol_lbl.text = "%d%%" % int(round(SaveManager.sfx_volume * 100.0))

	_shake_btn.text = "SHAKE: ON" if SaveManager.screen_shake_enabled else "SHAKE: OFF"
	UIThemeHelper.style_button(_shake_btn, UIThemeHelper.COL_GREEN if SaveManager.screen_shake_enabled else UIThemeHelper.COL_MUTED, 16, 52.0, SaveManager.screen_shake_enabled)

	_haptics_btn.text = "RUMBLE: ON" if SaveManager.haptics_enabled else "RUMBLE: OFF"
	UIThemeHelper.style_button(_haptics_btn, UIThemeHelper.COL_GREEN if SaveManager.haptics_enabled else UIThemeHelper.COL_MUTED, 16, 52.0, SaveManager.haptics_enabled)

	if _reset_armed:
		_reset_btn.text = "CONFIRM RESET!"
		UIThemeHelper.style_button(_reset_btn, UIThemeHelper.COL_RED, 16, 52.0, true)
	else:
		_reset_btn.text = "RESET HI-SCORE"
		UIThemeHelper.style_button(_reset_btn, UIThemeHelper.COL_RED, 16, 52.0, false)
