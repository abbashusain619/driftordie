extends Control

signal retry_pressed()
signal double_coins_pressed()
signal garage_pressed()
signal shop_pressed()
signal main_menu_pressed()

const RevivePolicy = preload("res://scripts/world/revive_policy.gd")
const MenuDockBuilder = preload("res://scripts/ui/menu_dock_builder.gd")
const CarRecords = preload("res://scripts/utilities/car_records.gd")
const RunReceipt = preload("res://scripts/world/run_receipt.gd")

var _safe_margin: MarginContainer = null
var _cause_lbl: Label = null
var _car_lbl: Label = null
var _run_tag_lbl: Label = null
var _score_badge_panel: PanelContainer = null
var _score_badge_lbl: Label = null
var _score_val: Label = null
var _time_badge_panel: PanelContainer = null
var _time_badge_lbl: Label = null
var _time_val: Label = null
var _kills_val: Label = null
var _combo_val: Label = null
var _coins_val: Label = null
var _double_btn: Button = null
var _shield_btn: Button = null
var _retry_btn: Button = null
var _garage_btn: Button = null
var _shop_btn: Button = null
var _menu_btn: Button = null
var _last_run_coins: int = 0
var _double_claimed: bool = false
var _revives_used: int = 0
var _waiting_for_ad: bool = false
var _shield_denied_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
	GameEvents.wallet_changed.connect(_on_wallet_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()


func _process(delta: float) -> void:
	if visible and _shield_denied_timer > 0.0:
		_shield_denied_timer = maxf(_shield_denied_timer - delta, 0.0)
		if _shield_denied_timer == 0.0:
			_refresh_shield_btn()


func _apply_safe_area() -> void:
	if _safe_margin != null:
		UIThemeHelper.apply_safe_margins(_safe_margin, get_viewport_rect().size, 16)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.72)
	add_child(dim)
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)
	var center: CenterContainer = CenterContainer.new()
	_safe_margin.add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(390.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_RED, 0.96, 0, 3))
	center.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 34, UIThemeHelper.COL_RED, 3)
	box.add_child(title)
	_cause_lbl = Label.new()
	_cause_lbl.text = "HIT: MISSILE"
	_cause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_cause_lbl, 14, UIThemeHelper.COL_MUTED, 1)
	box.add_child(_cause_lbl)
	_car_lbl = Label.new()
	_car_lbl.text = str(CarCatalog.get_car(CarCatalog.DEFAULT_CAR_ID)["name"])
	_car_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_car_lbl, 14, UIThemeHelper.COL_CREAM, 2)
	box.add_child(_car_lbl)
	_run_tag_lbl = Label.new()
	_run_tag_lbl.text = "CLEAN RUN"
	_run_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_run_tag_lbl, 14, UIThemeHelper.COL_GREEN, 2)
	box.add_child(_run_tag_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 7)
	box.add_child(grid)
	var time_row: Dictionary = _add_badged_stat_row(grid, "TIME", "00:00")
	_time_badge_panel = time_row["panel"] as PanelContainer
	_time_badge_lbl = time_row["badge"] as Label
	_time_val = time_row["val"] as Label
	var score_row: Dictionary = _add_badged_stat_row(grid, "SCORE", "0")
	_score_badge_panel = score_row["panel"] as PanelContainer
	_score_badge_lbl = score_row["badge"] as Label
	_score_val = score_row["val"] as Label
	_kills_val = _add_stat_row(grid, "KILLS", UIThemeHelper.COL_GREEN)
	_combo_val = _add_stat_row(grid, "MAX COMBO", UIThemeHelper.COL_ORANGE)
	_coins_val = _add_stat_row(grid, "COINS", UIThemeHelper.COL_GOLD)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 4.0
	box.add_child(spacer)
	_double_btn = Button.new()
	_double_btn.text = "2X COINS  [AD]"
	_double_btn.visible = false
	_double_btn.pressed.connect(func() -> void:
		if _double_btn.disabled:
			return
		AudioManager.play("ui_click")
		double_coins_pressed.emit()
	)
	box.add_child(_double_btn)
	_shield_btn = MenuDockBuilder.create_shield_toggle_button(_on_shield_btn_pressed)
	box.add_child(_shield_btn)
	_retry_btn = _make_btn("RETRY", UIThemeHelper.COL_RED, 22, 60.0, true, func() -> void: retry_pressed.emit())
	box.add_child(_retry_btn)

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 10)
	box.add_child(nav_row)
	_garage_btn = _make_btn("GARAGE", UIThemeHelper.COL_GOLD, 15, 52.0, false, func() -> void: garage_pressed.emit())
	nav_row.add_child(_garage_btn)
	_shop_btn = _make_btn("SHOP", UIThemeHelper.COL_GREEN, 15, 52.0, true, func() -> void: shop_pressed.emit())
	_shop_btn.icon = ShopSprites.get_icon("bag")
	_shop_btn.expand_icon = true
	nav_row.add_child(_shop_btn)
	_menu_btn = _make_btn("HOME", UIThemeHelper.COL_CREAM, 15, 52.0, false, func() -> void: main_menu_pressed.emit())
	nav_row.add_child(_menu_btn)


func _make_btn(label: String, accent: Color, font_size: int, min_h: float, filled: bool, on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = label
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(btn, accent, font_size, min_h, filled)
	btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		on_pressed.call()
	)
	return btn


func _add_stat_row(grid: GridContainer, label_text: String, val_color: Color) -> Label:
	var k: Label = Label.new()
	k.text = label_text
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_label(k, 14, UIThemeHelper.COL_MUTED, 1)
	grid.add_child(k)
	var v: Label = Label.new()
	v.text = "0"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIThemeHelper.style_label(v, 18, val_color, 2)
	grid.add_child(v)
	return v


func _add_badged_stat_row(grid: GridContainer, label_text: String, initial_val: String) -> Dictionary:
	var k: Label = Label.new()
	k.text = label_text
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_label(k, 14, UIThemeHelper.COL_MUTED, 1)
	grid.add_child(k)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	grid.add_child(row)
	var badge_panel: PanelContainer = PanelContainer.new()
	badge_panel.visible = false
	badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge_panel)
	var badge_lbl: Label = Label.new()
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_panel.add_child(badge_lbl)
	var v: Label = Label.new()
	v.text = initial_val
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIThemeHelper.style_label(v, 18, UIThemeHelper.COL_CREAM, 2)
	row.add_child(v)
	return {"panel": badge_panel, "badge": badge_lbl, "val": v}


func _apply_row_badge(panel: PanelContainer, badge_lbl: Label, val_lbl: Label, tag: String) -> void:
	if panel == null or badge_lbl == null:
		return
	if tag.is_empty():
		panel.visible = false
		if val_lbl != null: val_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_CREAM)
		return
	panel.visible = true
	badge_lbl.text = tag
	if tag == CarRecords.BEST_TAG_CLEAN:
		panel.add_theme_stylebox_override("panel", UIThemeHelper.make_badge(UIThemeHelper.COL_GREEN, UIThemeHelper.COL_CREAM))
		UIThemeHelper.style_label(badge_lbl, 11, UIThemeHelper.COL_CREAM, 0)
		if val_lbl != null: val_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_CREAM)
	else:
		panel.add_theme_stylebox_override("panel", UIThemeHelper.make_badge(UIThemeHelper.COL_GOLD, UIThemeHelper.COL_INK))
		UIThemeHelper.style_label(badge_lbl, 11, UIThemeHelper.COL_INK, 0)
		if val_lbl != null: val_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)


func show_results(cause: String, score: int, _best_score: int, survival_time: float, kills: int, max_combo: int, is_new_best: bool, run_coins: int = 0, total_coins: int = 0, revives_used: int = 0, receipt: Dictionary = {}) -> void:
	_last_run_coins = run_coins
	_double_claimed = false
	_revives_used = maxi(revives_used, 0)
	_shield_denied_timer = 0.0
	if _cause_lbl != null: _cause_lbl.text = "HIT: %s" % cause
	var raw_car_id: String = str(receipt.get("car_id", SaveManager.selected_car))
	var car_id: String = raw_car_id if CarCatalog.is_valid_id(raw_car_id) else CarCatalog.DEFAULT_CAR_ID
	if _car_lbl != null: _car_lbl.text = str(CarCatalog.get_car(car_id)["name"])
	if _run_tag_lbl != null:
		var powerups: PackedStringArray = RunReceipt.sanitize_powerups(receipt.get("pre_powerups", PackedStringArray()))
		var tag_info: Dictionary = RunReceipt.format_run_tag(_revives_used, powerups)
		var tag_text: String = str(tag_info["text"])
		_run_tag_lbl.text = tag_text
		UIThemeHelper.style_label(_run_tag_lbl, 13 if tag_text.length() > 16 else 14, tag_info["color"] as Color, 2)
	if _score_val != null: _score_val.text = str(score)
	_apply_row_badge(_score_badge_panel, _score_badge_lbl, _score_val, CarRecords.BEST_TAG_OVERALL if is_new_best else "")
	if _time_val != null: _time_val.text = UIThemeHelper.format_time(survival_time)
	_apply_row_badge(_time_badge_panel, _time_badge_lbl, _time_val, str(receipt.get("time_best_tag", "")))
	if _kills_val != null: _kills_val.text = str(kills)
	if _combo_val != null: _combo_val.text = "x%d" % max_combo
	refresh_wallet(total_coins)


func refresh_wallet(total_coins: int) -> void:
	if _coins_val != null:
		_coins_val.text = "+%d  (%d)" % [_last_run_coins, total_coins]
	_refresh_shield_btn()


func _on_wallet_changed(total: int) -> void:
	if visible:
		refresh_wallet(total)


func _on_shield_btn_pressed() -> void:
	if _waiting_for_ad:
		return
	var res: Dictionary = MenuDockBuilder.handle_shield_toggle_press()
	_shield_denied_timer = 1.4 if bool(res["denied"]) else 0.0
	_refresh_shield_btn()


func _refresh_shield_btn() -> void:
	MenuDockBuilder.refresh_shield_toggle_button(_shield_btn, false, _shield_denied_timer > 0.0)
	if _shield_btn != null and _waiting_for_ad:
		_shield_btn.disabled = true


func set_double_coins_available(run_coins: int, available: bool) -> void:
	if _double_btn == null:
		return
	_double_claimed = false
	var show_btn: bool = available and run_coins >= 5
	_double_btn.visible = show_btn
	if show_btn:
		_double_btn.disabled = false
		_double_btn.text = "2X COINS  (+%d)  [AD]" % run_coins
		UIThemeHelper.style_button(_double_btn, UIThemeHelper.COL_GOLD, 17, 50.0, true)


func set_waiting_for_ad(waiting: bool) -> void:
	_waiting_for_ad = waiting
	if _retry_btn != null: _retry_btn.disabled = waiting
	if _garage_btn != null: _garage_btn.disabled = waiting
	if _shop_btn != null: _shop_btn.disabled = waiting
	if _menu_btn != null: _menu_btn.disabled = waiting
	if _shield_btn != null: _shield_btn.disabled = waiting or RevivePolicy.car_starts_shielded()
	if _double_btn != null: _double_btn.disabled = waiting or _double_claimed


func mark_double_coins_claimed(new_run_coins: int, total_coins: int) -> void:
	_last_run_coins = new_run_coins
	_double_claimed = true
	refresh_wallet(total_coins)
	if _double_btn != null:
		_double_btn.visible = true
		_double_btn.disabled = true
		_double_btn.text = "2X COINS CLAIMED!"
		UIThemeHelper.style_button(_double_btn, UIThemeHelper.COL_GREEN, 16, 50.0, true)
