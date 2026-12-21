extends CanvasLayer

signal completed(rewarded: bool)

var _ad_type: String = "rewarded"
var _duration: float = 2.0
var _remaining: float = 0.0
var _active: bool = false

var _title_lbl: Label = null
var _detail_lbl: Label = null
var _timer_lbl: Label = null
var _bar: ProgressBar = null
var _primary_btn: Button = null
var _skip_btn: Button = null


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.05, 0.05, 0.96)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(400.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_GOLD, 0.99, 0, 3))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	var note_lbl: Label = Label.new()
	note_lbl.text = "EDITOR / DEBUG MOCK"
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(note_lbl, 11, UIThemeHelper.COL_MUTED, 0)
	box.add_child(note_lbl)

	_title_lbl = Label.new()
	_title_lbl.text = "TEST REWARDED AD"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_title_lbl, 24, UIThemeHelper.COL_GOLD, 3)
	box.add_child(_title_lbl)

	_detail_lbl = Label.new()
	_detail_lbl.text = "2X RUN COINS"
	_detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_detail_lbl, 16, UIThemeHelper.COL_CREAM, 2)
	box.add_child(_detail_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "WAIT 2.0S"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_timer_lbl, 14, UIThemeHelper.COL_ORANGE, 1)
	box.add_child(_timer_lbl)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 14.0
	_bar.max_value = 1.0
	_bar.value = 0.0
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UIThemeHelper.make_progress_bg())
	_bar.add_theme_stylebox_override("fill", UIThemeHelper.make_progress_fill(UIThemeHelper.COL_GOLD))
	box.add_child(_bar)

	_primary_btn = Button.new()
	_primary_btn.pressed.connect(func() -> void: _finish(_ad_type == "rewarded"))
	box.add_child(_primary_btn)

	_skip_btn = Button.new()
	_skip_btn.text = "SKIP (NO REWARD)"
	UIThemeHelper.style_button(_skip_btn, UIThemeHelper.COL_MUTED, 15, 48.0, false)
	_skip_btn.pressed.connect(func() -> void: _finish(false))
	box.add_child(_skip_btn)


func show_mock(ad_type: String, reward_label: String, duration_sec: float = 2.0) -> void:
	_ad_type = ad_type
	_duration = maxf(duration_sec, 0.5)
	_remaining = _duration
	_active = true
	var is_rewarded: bool = ad_type == "rewarded"
	_title_lbl.text = "TEST REWARDED AD" if is_rewarded else "TEST INTERSTITIAL AD"
	_detail_lbl.text = reward_label if is_rewarded else "SHORT BREAK BETWEEN RUNS"
	_skip_btn.visible = is_rewarded
	_primary_btn.disabled = true
	_primary_btn.text = "WAIT..."
	UIThemeHelper.style_button(_primary_btn, UIThemeHelper.COL_MUTED, 18, 56.0, false)
	_bar.value = 0.0
	_timer_lbl.text = "WAIT %.1fS" % _remaining
	visible = true


func _process(delta: float) -> void:
	if not _active:
		return
	if _remaining > 0.0:
		_remaining = maxf(_remaining - delta, 0.0)
		_bar.value = clampf(1.0 - (_remaining / _duration), 0.0, 1.0)
		if _remaining > 0.0:
			_timer_lbl.text = "WAIT %.1fS" % _remaining
		else:
			_timer_lbl.text = "READY"
			_primary_btn.disabled = false
			if _ad_type == "rewarded":
				_primary_btn.text = "CLAIM REWARD"
				UIThemeHelper.style_button(_primary_btn, UIThemeHelper.COL_GREEN, 18, 56.0, true)
			else:
				_primary_btn.text = "CLOSE AD"
				UIThemeHelper.style_button(_primary_btn, UIThemeHelper.COL_CREAM, 18, 56.0, false)


func _finish(rewarded: bool) -> void:
	if not _active:
		return
	_active = false
	visible = false
	completed.emit(rewarded)
