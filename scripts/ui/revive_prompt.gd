extends Control

signal revive_requested()
signal coin_revive_requested()
signal declined()

const COUNTDOWN_SECONDS: float = 4.5

var _safe_margin: MarginContainer = null
var _cause_lbl: Label = null
var _wallet_lbl: Label = null
var _timer_lbl: Label = null
var _bar: ProgressBar = null
var _revive_btn: Button = null
var _coin_btn: Button = null
var _skip_btn: Button = null

var _remaining: float = 0.0
var _active: bool = false
var _waiting_for_ad: bool = false
var _can_ad: bool = false
var _coin_cost: int = 0
var _can_afford_coin: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
	GameEvents.wallet_changed.connect(_on_wallet_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()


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
	card.custom_minimum_size = Vector2(390.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_GOLD, 0.98, 0, 3))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "WRECKED!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 34, UIThemeHelper.COL_RED, 3)
	box.add_child(title)

	_cause_lbl = Label.new()
	_cause_lbl.text = "HIT: MISSILE"
	_cause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_cause_lbl, 13, UIThemeHelper.COL_MUTED, 1)
	box.add_child(_cause_lbl)

	var sub: Label = Label.new()
	sub.text = "SECOND CHANCE?"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(sub, 20, UIThemeHelper.COL_GOLD, 2)
	box.add_child(sub)

	_wallet_lbl = Label.new()
	_wallet_lbl.text = "WALLET: 0 COINS"
	_wallet_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_wallet_lbl, 13, UIThemeHelper.COL_GOLD, 1)
	box.add_child(_wallet_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "5"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_timer_lbl, 28, UIThemeHelper.COL_CREAM, 2)
	box.add_child(_timer_lbl)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 14.0
	_bar.max_value = 1.0
	_bar.value = 1.0
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UIThemeHelper.make_progress_bg())
	_bar.add_theme_stylebox_override("fill", UIThemeHelper.make_progress_fill(UIThemeHelper.COL_GOLD))
	box.add_child(_bar)

	_revive_btn = Button.new()
	_revive_btn.text = "REVIVE  [WATCH AD]"
	UIThemeHelper.style_button(_revive_btn, UIThemeHelper.COL_GREEN, 18, 60.0, true)
	_revive_btn.pressed.connect(func() -> void:
		if not _active or _waiting_for_ad or not _can_ad:
			return
		AudioManager.play("ui_click")
		revive_requested.emit()
	)
	box.add_child(_revive_btn)

	_coin_btn = Button.new()
	_coin_btn.text = "CONTINUE  -  50 COINS"
	UIThemeHelper.style_button(_coin_btn, UIThemeHelper.COL_GOLD, 17, 56.0, true)
	_coin_btn.pressed.connect(func() -> void:
		if not _active or _waiting_for_ad or not _can_afford_coin:
			AudioManager.play("denied")
			return
		_active = false
		AudioManager.play("purchase")
		coin_revive_requested.emit()
	)
	box.add_child(_coin_btn)

	_skip_btn = Button.new()
	_skip_btn.text = "NO THANKS"
	UIThemeHelper.style_button(_skip_btn, UIThemeHelper.COL_CREAM, 16, 48.0, false)
	_skip_btn.pressed.connect(func() -> void:
		if not _active or _waiting_for_ad:
			return
		_active = false
		AudioManager.play("ui_click")
		declined.emit()
	)
	box.add_child(_skip_btn)


func open_prompt(cause: String, can_ad: bool = true, coin_cost: int = 0, wallet_coins: int = -1) -> void:
	if wallet_coins < 0:
		wallet_coins = SaveManager.coins
	_cause_lbl.text = "HIT: %s" % cause
	_can_ad = can_ad
	_coin_cost = coin_cost
	_remaining = COUNTDOWN_SECONDS
	_active = true
	_waiting_for_ad = false
	_refresh_buttons(wallet_coins)
	_bar.value = 1.0
	_timer_lbl.text = str(int(ceil(_remaining)))
	visible = true


func _refresh_buttons(wallet_coins: int) -> void:
	_can_afford_coin = _coin_cost > 0 and wallet_coins >= _coin_cost
	if _wallet_lbl != null:
		_wallet_lbl.text = "WALLET: %d COINS" % wallet_coins
	if _revive_btn != null:
		_revive_btn.visible = _can_ad
		_revive_btn.disabled = _waiting_for_ad or not _can_ad
	if _coin_btn != null:
		if _coin_cost > 0:
			_coin_btn.visible = true
			_coin_btn.text = "CONTINUE  -  %d COINS" % _coin_cost
			_coin_btn.disabled = _waiting_for_ad or not _can_afford_coin
			UIThemeHelper.style_button(
				_coin_btn,
				UIThemeHelper.COL_GOLD if _can_afford_coin else UIThemeHelper.COL_MUTED,
				17,
				56.0,
				_can_afford_coin
			)
		else:
			_coin_btn.visible = false
			_coin_btn.disabled = true
	if _skip_btn != null:
		_skip_btn.disabled = _waiting_for_ad


func set_waiting_for_ad(waiting: bool) -> void:
	_waiting_for_ad = waiting
	if _revive_btn != null:
		_revive_btn.disabled = waiting or not _can_ad
	if _coin_btn != null:
		_coin_btn.disabled = waiting or not _can_afford_coin
	if _skip_btn != null:
		_skip_btn.disabled = waiting


func _on_wallet_changed(total: int) -> void:
	if visible:
		_refresh_buttons(total)


func _process(delta: float) -> void:
	if not _active or _waiting_for_ad or not visible:
		return
	_remaining = maxf(_remaining - delta, 0.0)
	_bar.value = clampf(_remaining / COUNTDOWN_SECONDS, 0.0, 1.0)
	_timer_lbl.text = str(maxi(int(ceil(_remaining)), 0))
	if _remaining <= 0.0:
		_active = false
		declined.emit()
