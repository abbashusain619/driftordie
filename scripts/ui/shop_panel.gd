extends Control

signal closed()

const FREE_AD_COINS: int = 50

var _safe_margin: MarginContainer = null
var _wallet_lbl: Label = null
var _mode_lbl: Label = null
var _feedback_lbl: Label = null
var _ad_btn: Button = null
var _buy_btns: Dictionary = {}
var _armed_sku: String = ""
var _pending_ad_reward: bool = false
var _ad_tick_accum: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
	GameEvents.wallet_changed.connect(_on_wallet_changed)
	GameEvents.ad_reward_granted.connect(_on_ad_reward_granted)
	GameEvents.ad_closed.connect(_on_ad_closed)
	GameEvents.ad_availability_changed.connect(_refresh_view)
	BillingManager.store_updated.connect(_refresh_view)
	BillingManager.purchase_succeeded.connect(_on_purchase_succeeded)
	BillingManager.purchase_failed.connect(_on_purchase_failed)
	_refresh_view()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: _apply_safe_area()

func _process(delta: float) -> void:
	if not visible or _ad_btn == null:
		return
	var status: Dictionary = SaveManager.get_shop_ad_status()
	if int(status["cooldown_remaining"]) <= 0:
		return
	_ad_tick_accum += delta
	if _ad_tick_accum >= 1.0:
		_ad_tick_accum = 0.0
		_refresh_view()

func _apply_safe_area() -> void:
	if _safe_margin != null: UIThemeHelper.apply_safe_margins(_safe_margin, get_viewport_rect().size, 14)

func _make_icon(tex: Texture2D, sz: float) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = tex; icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(sz, sz); icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.color = Color(0.106, 0.078, 0.071, 0.86)
	add_child(dim)
	_safe_margin = MarginContainer.new(); _safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)
	var center: CenterContainer = CenterContainer.new(); _safe_margin.add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(440.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_GOLD, 0.98, 0, 3))
	center.add_child(card)
	var box: VBoxContainer = VBoxContainer.new(); box.add_theme_constant_override("separation", 10); card.add_child(box)

	var hdr: HBoxContainer = HBoxContainer.new(); hdr.add_theme_constant_override("separation", 8); box.add_child(hdr)
	var title: Label = Label.new(); title.text = "SHOP"; title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_label(title, 28, UIThemeHelper.COL_GOLD, 3); hdr.add_child(title)
	var wallet_row: HBoxContainer = HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 6); wallet_row.alignment = BoxContainer.ALIGNMENT_END
	hdr.add_child(wallet_row)
	wallet_row.add_child(_make_icon(PixelSprites.get_coin_frame(0), 22.0))
	_wallet_lbl = Label.new(); _wallet_lbl.text = "0"
	UIThemeHelper.style_label(_wallet_lbl, 22, UIThemeHelper.COL_GOLD, 2); wallet_row.add_child(_wallet_lbl)

	_mode_lbl = Label.new(); _mode_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_mode_lbl, 11, UIThemeHelper.COL_MUTED, 0); box.add_child(_mode_lbl)
	_build_free_ad_row(box)
	for prod in BillingManager.get_products(): _build_product_row(box, prod)
	_feedback_lbl = Label.new(); _feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.custom_minimum_size.y = 18.0
	UIThemeHelper.style_label(_feedback_lbl, 12, UIThemeHelper.COL_GREEN, 1); box.add_child(_feedback_lbl)

	var bottom_row: HBoxContainer = HBoxContainer.new(); bottom_row.add_theme_constant_override("separation", 10); box.add_child(bottom_row)
	var restore_btn: Button = Button.new(); restore_btn.text = "RESTORE"; restore_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(restore_btn, UIThemeHelper.COL_BLUE, 15, 50.0, false)
	restore_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); _armed_sku = ""; BillingManager.restore_purchases(); _refresh_view())
	bottom_row.add_child(restore_btn)
	var back_btn: Button = Button.new(); back_btn.text = "BACK"; back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_CREAM, 16, 50.0, false)
	back_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); _armed_sku = ""; BillingManager.cancel_pending_purchase(); closed.emit())
	bottom_row.add_child(back_btn)


func _make_offer_row(parent: VBoxContainer, border_col: Color, icon_kind: String, title_txt: String, sub_txt: String, sub_col: Color) -> Button:
	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(border_col, 0.95, 0, 2))
	parent.add_child(row_panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row_panel.add_child(row)
	row.add_child(_make_icon(ShopSprites.get_icon(icon_kind), 34.0))
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var title: Label = Label.new()
	title.text = title_txt
	UIThemeHelper.style_label(title, 16, UIThemeHelper.COL_CREAM, 2)
	info.add_child(title)
	var sub: Label = Label.new()
	sub.text = sub_txt
	UIThemeHelper.style_label(sub, 10, sub_col, 0)
	info.add_child(sub)
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(118.0, 44.0)
	row.add_child(btn)
	return btn

func _build_free_ad_row(parent: VBoxContainer) -> void:
	_ad_btn = _make_offer_row(parent, UIThemeHelper.COL_GREEN, "watch_ad", "FREE +%d COINS" % FREE_AD_COINS, "WATCH SHORT AD", UIThemeHelper.COL_GREEN.lightened(0.3))
	_ad_btn.text = "WATCH AD"
	UIThemeHelper.style_button(_ad_btn, UIThemeHelper.COL_GREEN, 13, 44.0, true)
	_ad_btn.pressed.connect(_on_watch_ad_pressed)

func _build_product_row(parent: VBoxContainer, prod: Dictionary) -> void:
	var sku: String = str(prod["sku"])
	var badge: String = str(prod.get("badge", ""))
	var sub_txt: String = "%s  [%s]" % [str(prod["subtitle"]), badge] if badge != "" else str(prod["subtitle"])
	var btn: Button = _make_offer_row(parent, UIThemeHelper.COL_GOLD if badge != "" else UIThemeHelper.COL_CREAM, str(prod["icon"]), str(prod["title"]), sub_txt, UIThemeHelper.COL_GOLD if badge != "" else UIThemeHelper.COL_MUTED)
	btn.pressed.connect(_on_buy_pressed.bind(sku))
	_buy_btns[sku] = btn


func open_panel() -> void:
	_armed_sku = ""
	if _feedback_lbl != null:
		_feedback_lbl.text = ""
	AdManager.ensure_preloaded()
	BillingManager.refresh_catalog()
	_refresh_view()
	visible = true


func _on_watch_ad_pressed() -> void:
	if AdManager.is_ad_showing():
		return
	var status: Dictionary = SaveManager.get_shop_ad_status()
	if not bool(status["allowed"]):
		var cd: int = int(status["cooldown_remaining"])
		var msg: String = "WAIT %s" % UIThemeHelper.format_time(float(cd)) if cd > 0 else "DAILY LIMIT REACHED"
		_set_feedback(msg, UIThemeHelper.COL_ORANGE)
		AudioManager.play("denied")
		_refresh_view()
		return
	AudioManager.play("ui_click")
	_armed_sku = ""
	_pending_ad_reward = true
	if not AdManager.show_rewarded("shop_coins"):
		_pending_ad_reward = false
		_set_feedback("AD NOT READY - TRY SOON", UIThemeHelper.COL_RED)
		AudioManager.play("denied")
	_refresh_view()


func _on_ad_reward_granted(reward_id: String) -> void:
	if reward_id == "shop_coins" and _pending_ad_reward:
		_pending_ad_reward = false
		SaveManager.record_shop_ad_reward()
		SaveManager.add_coins(FREE_AD_COINS, true)
		AudioManager.play("purchase")
		AudioManager.vibrate(35)
		_set_feedback("+%d COINS ADDED!" % FREE_AD_COINS, UIThemeHelper.COL_GREEN)
		_refresh_view()


func _on_ad_closed(ad_type: String, _rewarded: bool) -> void:
	if ad_type == "rewarded":
		_pending_ad_reward = false
		_refresh_view()


func _on_buy_pressed(sku_id: String) -> void:
	if BillingManager.is_mock_mode():
		if _armed_sku != sku_id:
			_armed_sku = sku_id
			AudioManager.play("ui_click")
			_set_feedback("TAP AGAIN FOR TEST BUY", UIThemeHelper.COL_GOLD)
			_refresh_view()
			return
		_armed_sku = ""
	AudioManager.play("ui_click")
	BillingManager.purchase(sku_id)
	if BillingManager.get_pending_purchase_sku() == sku_id:
		_set_feedback("LOADING STORE ITEM...", UIThemeHelper.COL_GOLD)
	_refresh_view()


func _on_purchase_succeeded(_sku_id: String, summary: String) -> void:
	AudioManager.play("purchase")
	AudioManager.vibrate(35)
	_set_feedback(summary, UIThemeHelper.COL_GREEN)
	_refresh_view()


func _on_purchase_failed(_sku_id: String, reason: String) -> void:
	AudioManager.play("denied")
	_set_feedback(reason, UIThemeHelper.COL_RED)
	_refresh_view()


func _on_wallet_changed(_total: int) -> void:
	if _wallet_lbl != null:
		_wallet_lbl.text = str(SaveManager.coins)


func _set_feedback(msg: String, col: Color) -> void:
	if _feedback_lbl != null:
		_feedback_lbl.text = msg
		_feedback_lbl.add_theme_color_override("font_color", col)


func _refresh_view() -> void:
	if _wallet_lbl == null:
		return
	_wallet_lbl.text = str(SaveManager.coins)
	_mode_lbl.text = BillingManager.get_store_status_text()
	if _ad_btn != null:
		var status: Dictionary = SaveManager.get_shop_ad_status()
		var cd: int = int(status["cooldown_remaining"])
		var used: int = int(status["used_today"])
		var limit: int = int(status["daily_limit"])
		var rate_limited: bool = not bool(status["allowed"])
		var ad_ready: bool = AdManager.is_rewarded_ready() and not _pending_ad_reward and not rate_limited
		_ad_btn.disabled = not ad_ready
		if _pending_ad_reward:
			_ad_btn.text = "WAIT..."
		elif used >= limit:
			_ad_btn.text = "LIMIT %d/%d" % [used, limit]
		elif cd > 0:
			_ad_btn.text = "WAIT %s" % UIThemeHelper.format_time(float(cd))
		elif ad_ready:
			_ad_btn.text = "WATCH AD"
		else:
			_ad_btn.text = "LOADING"
		UIThemeHelper.style_button(_ad_btn, UIThemeHelper.COL_GREEN if ad_ready else UIThemeHelper.COL_MUTED, 13, 44.0, ad_ready)
	var pending_sku: String = BillingManager.get_pending_purchase_sku()
	for prod in BillingManager.get_products():
		var sku: String = str(prod["sku"])
		var btn: Button = _buy_btns.get(sku) as Button
		if btn == null:
			continue
		if sku == "remove_ads" and SaveManager.ads_removed:
			btn.disabled = true
			btn.text = "OWNED"
			UIThemeHelper.style_button(btn, UIThemeHelper.COL_GREEN, 13, 44.0, true)
		elif pending_sku == sku:
			btn.disabled = true
			btn.text = "WAIT..."
			UIThemeHelper.style_button(btn, UIThemeHelper.COL_MUTED, 13, 44.0, false)
		elif _armed_sku == sku:
			btn.disabled = false
			btn.text = "CONFIRM?"
			UIThemeHelper.style_button(btn, UIThemeHelper.COL_ORANGE, 13, 44.0, true)
		else:
			btn.disabled = false
			btn.text = BillingManager.get_display_price(sku)
			UIThemeHelper.style_button(btn, UIThemeHelper.COL_GOLD, 14, 44.0, true)
