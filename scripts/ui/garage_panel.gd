extends Control

signal closed()
signal shop_pressed()

const GaragePreviewScript: GDScript = preload("res://scripts/ui/garage_preview.gd")
const CarRecords = preload("res://scripts/utilities/car_records.gd")
const STAT_MAX: int = 5

var _center_margin: MarginContainer = null
var _wallet_lbl: Label = null
var _preview: Control = null
var _name_lbl: Label = null
var _perk_lbl: Label = null
var _best_lbl: Label = null
var _feedback_lbl: Label = null
var _action_btn: Button = null
var _speed_pips: Array[Panel] = []
var _accel_pips: Array[Panel] = []
var _turn_pips: Array[Panel] = []
var _grip_pips: Array[Panel] = []
var _pip_styles: Dictionary = {}
var _browse_index: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
	_refresh_view()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()

func _apply_safe_area() -> void:
	if _center_margin != null:
		UIThemeHelper.apply_safe_margins(_center_margin, get_viewport_rect().size, 16)

func _make_label(parent: Node, text: String, font_size: int, color: Color, shadow: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	UIThemeHelper.style_label(lbl, font_size, color, shadow)
	parent.add_child(lbl)
	return lbl

func _make_nav_btn(parent: Node, text: String, dir: int) -> void:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(46.0, 128.0)
	UIThemeHelper.style_button(btn, UIThemeHelper.COL_CREAM, 22, 128.0, false)
	btn.pressed.connect(func() -> void: _step_browse(dir))
	parent.add_child(btn)

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.84)
	add_child(dim)

	_center_margin = MarginContainer.new()
	_center_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center_margin)

	var center: CenterContainer = CenterContainer.new()
	_center_margin.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(436.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_GOLD, 0.98, 0, 3))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var title: Label = _make_label(header, "GARAGE", 28, UIThemeHelper.COL_GOLD, 3)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var wallet_row: HBoxContainer = HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 6)
	wallet_row.alignment = BoxContainer.ALIGNMENT_END
	header.add_child(wallet_row)
	var coin_icon: TextureRect = TextureRect.new()
	coin_icon.texture = PixelSprites.get_coin_frame(0)
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.custom_minimum_size = Vector2(22.0, 22.0)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet_row.add_child(coin_icon)
	_wallet_lbl = _make_label(wallet_row, "0", 22, UIThemeHelper.COL_GOLD, 2)
	var buy_coins_btn: Button = Button.new()
	buy_coins_btn.text = "+"
	buy_coins_btn.custom_minimum_size = Vector2(28.0, 28.0)
	buy_coins_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIThemeHelper.style_button(buy_coins_btn, UIThemeHelper.COL_GOLD, 16, 28.0, true)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = buy_coins_btn.get_theme_stylebox(st) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = 4.0; sb.content_margin_right = 4.0; sb.content_margin_top = 0.0; sb.content_margin_bottom = 0.0
	buy_coins_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); shop_pressed.emit())
	wallet_row.add_child(buy_coins_btn)

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 8)
	box.add_child(nav_row)
	_make_nav_btn(nav_row, "<", -1)
	_preview = GaragePreviewScript.new() as Control
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_child(_preview)
	_make_nav_btn(nav_row, ">", 1)

	_name_lbl = _make_label(box, "RALLY COUPE", 24, UIThemeHelper.COL_CREAM, 2, HORIZONTAL_ALIGNMENT_CENTER)
	_perk_lbl = _make_label(box, "BALANCED ALL-ROUNDER", 13, UIThemeHelper.COL_GOLD, 1, HORIZONTAL_ALIGNMENT_CENTER)
	_best_lbl = _make_label(box, "BEST --:--", 12, UIThemeHelper.COL_MUTED, 1, HORIZONTAL_ALIGNMENT_CENTER)

	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 6)
	box.add_child(stats_box)
	_speed_pips = _add_stat_bar(stats_box, "SPEED")
	_accel_pips = _add_stat_bar(stats_box, "ACCEL")
	_turn_pips = _add_stat_bar(stats_box, "TURN")
	_grip_pips = _add_stat_bar(stats_box, "GRIP")

	_feedback_lbl = _make_label(box, "", 13, UIThemeHelper.COL_RED, 1, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_lbl.custom_minimum_size.y = 18.0

	_action_btn = Button.new()
	_action_btn.pressed.connect(_on_action_pressed)
	box.add_child(_action_btn)

	var back_btn: Button = Button.new()
	back_btn.text = "BACK"
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_CREAM, 18, 52.0, false)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		closed.emit()
	)
	box.add_child(back_btn)

func _add_stat_bar(parent: VBoxContainer, label_text: String) -> Array[Panel]:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var lbl: Label = _make_label(row, label_text, 13, UIThemeHelper.COL_MUTED, 1)
	lbl.custom_minimum_size.x = 64.0
	var pips_row: HBoxContainer = HBoxContainer.new()
	pips_row.add_theme_constant_override("separation", 6)
	row.add_child(pips_row)
	var pips: Array[Panel] = []
	for _i in STAT_MAX:
		var pip: Panel = Panel.new()
		pip.custom_minimum_size = Vector2(36.0, 14.0)
		pips_row.add_child(pip)
		pips.append(pip)
	return pips

func _set_pips(pips: Array[Panel], value: int, fill_color: Color) -> void:
	for i in pips.size():
		var lit: bool = i < value
		var key: String = "%s_%d" % [fill_color.to_html(false), 1 if lit else 0]
		var sb: StyleBoxFlat
		if _pip_styles.has(key):
			sb = _pip_styles[key] as StyleBoxFlat
		else:
			sb = StyleBoxFlat.new()
			sb.set_corner_radius_all(0)
			sb.set_border_width_all(2)
			sb.border_color = UIThemeHelper.COL_CREAM if lit else UIThemeHelper.COL_MUTED
			sb.bg_color = fill_color if lit else UIThemeHelper.COL_INK
			_pip_styles[key] = sb
		pips[i].add_theme_stylebox_override("panel", sb)

func open_panel() -> void:
	var ids: PackedStringArray = CarCatalog.get_all_ids()
	var idx: int = ids.find(SaveManager.selected_car)
	_browse_index = idx if idx >= 0 else 0
	if _feedback_lbl != null:
		_feedback_lbl.text = ""
	_refresh_view()
	visible = true

func _step_browse(dir: int) -> void:
	_browse_index = posmod(_browse_index + dir, CarCatalog.get_all_ids().size())
	if _feedback_lbl != null:
		_feedback_lbl.text = ""
	AudioManager.play("ui_click")
	_refresh_view()

func _on_action_pressed() -> void:
	var car_id: String = CarCatalog.get_all_ids()[_browse_index]
	var cfg: Dictionary = CarCatalog.get_car(car_id)
	if SaveManager.is_car_unlocked(car_id):
		if SaveManager.select_car(car_id):
			AudioManager.play("ui_click")
			_feedback_lbl.text = ""
	else:
		var price: int = int(cfg["price"])
		if SaveManager.buy_car(car_id):
			AudioManager.play("purchase")
			AudioManager.vibrate(35)
			_feedback_lbl.text = ""
		else:
			AudioManager.play("denied")
			AudioManager.vibrate(20)
			_feedback_lbl.text = "NEED %d MORE COINS  (TAP +)" % (price - SaveManager.coins)
	_refresh_view()

func refresh_wallet() -> void:
	_refresh_view()

func _refresh_view() -> void:
	if _wallet_lbl == null:
		return
	var ids: PackedStringArray = CarCatalog.get_all_ids()
	var car_id: String = ids[_browse_index]
	var cfg: Dictionary = CarCatalog.get_car(car_id)
	var unlocked: bool = SaveManager.is_car_unlocked(car_id)
	var equipped: bool = SaveManager.selected_car == car_id
	var price: int = int(cfg["price"])
	_wallet_lbl.text = str(SaveManager.coins)
	var status_str: String = "EQUIPPED" if equipped else ("OWNED" if unlocked else "LOCKED")
	var status_col: Color = UIThemeHelper.COL_GREEN if equipped else (UIThemeHelper.COL_GOLD if unlocked else UIThemeHelper.COL_RED)
	var has_shield_perk: bool = bool(cfg["starts_with_shield"])
	_preview.call("set_car", car_id, "%d / %d" % [_browse_index + 1, ids.size()], status_str, status_col, has_shield_perk)
	_name_lbl.text = str(cfg["name"])
	_perk_lbl.text = str(cfg["perk"])
	_perk_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_BLUE.lightened(0.32) if has_shield_perk else UIThemeHelper.COL_GOLD)
	var best_info: Dictionary = CarRecords.format_garage_best(SaveManager.get_car_record(car_id))
	_best_lbl.text = str(best_info["text"])
	_best_lbl.add_theme_color_override("font_color", best_info["color"] as Color)
	_set_pips(_speed_pips, int(cfg["stat_speed"]), UIThemeHelper.COL_ORANGE)
	_set_pips(_accel_pips, int(cfg["stat_accel"]), UIThemeHelper.COL_RED)
	_set_pips(_turn_pips, int(cfg["stat_turn"]), UIThemeHelper.COL_GOLD)
	_set_pips(_grip_pips, int(cfg["stat_grip"]), UIThemeHelper.COL_GREEN)
	if equipped:
		_action_btn.text = "EQUIPPED"
		_action_btn.disabled = true
		UIThemeHelper.style_button(_action_btn, UIThemeHelper.COL_GREEN, 18, 56.0, true)
	elif unlocked:
		_action_btn.text = "SELECT CAR"
		_action_btn.disabled = false
		UIThemeHelper.style_button(_action_btn, UIThemeHelper.COL_GOLD, 18, 56.0, true)
	else:
		_action_btn.text = "BUY - %d COINS" % price
		_action_btn.disabled = false
		var can_buy: bool = SaveManager.coins >= price
		UIThemeHelper.style_button(_action_btn, UIThemeHelper.COL_RED if can_buy else UIThemeHelper.COL_MUTED, 18, 56.0, can_buy)
