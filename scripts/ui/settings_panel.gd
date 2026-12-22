extends Control

signal closed()

const PRIVACY_URL: String = "https://abbashusain619.github.io/driftordie/privacy-policy.html"
const TERMS_URL: String = "https://abbashusain619.github.io/driftordie/terms.html"

var _safe_margin: MarginContainer = null
var _touch_btn: Button = null
var _stick_btn: Button = null
var _sfx_btn: Button = null
var _shake_btn: Button = null
var _haptics_btn: Button = null
var _privacy_btn: Button = null
var _reset_btn: Button = null
var _reset_armed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
	_refresh_controls()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		SaveManager.flush_pending()


func _apply_safe_area() -> void:
	if _safe_margin != null:
		UIThemeHelper.apply_safe_margins(_safe_margin, get_viewport_rect().size, 16)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.78)
	add_child(dim)

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)

	var center: CenterContainer = CenterContainer.new()
	_safe_margin.add_child(center)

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

	_privacy_btn = Button.new()
	_privacy_btn.text = "AD PRIVACY"
	_privacy_btn.visible = false
	UIThemeHelper.style_button(_privacy_btn, UIThemeHelper.COL_BLUE, 16, 50.0, false)
	_privacy_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		AdManager.show_privacy_options()
	)
	box.add_child(_privacy_btn)

	var reset_spacer: Control = Control.new()
	reset_spacer.custom_minimum_size.y = 10.0
	box.add_child(reset_spacer)

	_reset_btn = Button.new()
	_reset_btn.pressed.connect(_on_reset_pressed)
	box.add_child(_reset_btn)

	var legal_row: HBoxContainer = HBoxContainer.new()
	legal_row.add_theme_constant_override("separation", 10)
	box.add_child(legal_row)

	var privacy_link_btn: Button = Button.new()
	privacy_link_btn.text = "PRIVACY"
	privacy_link_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(privacy_link_btn, UIThemeHelper.COL_MUTED, 13, 44.0, false)
	privacy_link_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		OS.shell_open(PRIVACY_URL)
	)
	legal_row.add_child(privacy_link_btn)

	var terms_link_btn: Button = Button.new()
	terms_link_btn.text = "TERMS"
	terms_link_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(terms_link_btn, UIThemeHelper.COL_MUTED, 13, 44.0, false)
	terms_link_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		OS.shell_open(TERMS_URL)
	)
	legal_row.add_child(terms_link_btn)

	var back_btn: Button = Button.new()
	back_btn.text = "BACK"
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_CREAM, 20, 56.0, false)
	back_btn.pressed.connect(func() -> void:
		SaveManager.flush_pending()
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

	_shake_btn.text = "SHAKE: ON" if SaveManager.screen_shake_enabled else "SHAKE: OFF"
	UIThemeHelper.style_button(_shake_btn, UIThemeHelper.COL_GREEN if SaveManager.screen_shake_enabled else UIThemeHelper.COL_MUTED, 16, 52.0, SaveManager.screen_shake_enabled)

	_haptics_btn.text = "RUMBLE: ON" if SaveManager.haptics_enabled else "RUMBLE: OFF"
	UIThemeHelper.style_button(_haptics_btn, UIThemeHelper.COL_GREEN if SaveManager.haptics_enabled else UIThemeHelper.COL_MUTED, 16, 52.0, SaveManager.haptics_enabled)

	if _privacy_btn != null:
		_privacy_btn.visible = AdManager.is_privacy_options_required()

	if _reset_armed:
		_reset_btn.text = "TAP AGAIN TO RESET"
		UIThemeHelper.style_button(_reset_btn, UIThemeHelper.COL_RED, 16, 52.0, true)
	else:
		_reset_btn.text = "RESET HI-SCORE"
		UIThemeHelper.style_button(_reset_btn, UIThemeHelper.COL_RED, 16, 52.0, false)
