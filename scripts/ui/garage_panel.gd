extends Control

signal closed()

const STAT_MAX: int = 5
const SAND_STAGE: Color = Color(0.784, 0.631, 0.396, 1.0)
const STAGE_BORDER: Color = Color(0.961, 0.914, 0.800, 1.0)

var _center_margin: MarginContainer = null
var _wallet_lbl: Label = null
var _status_lbl: Label = null
var _car_tex_rect: TextureRect = null
var _name_lbl: Label = null
var _perk_lbl: Label = null
var _feedback_lbl: Label = null
var _action_btn: Button = null
var _speed_pips: Array[Panel] = []
var _turn_pips: Array[Panel] = []
var _grip_pips: Array[Panel] = []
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
	if _center_margin == null:
		return
	var insets: Dictionary = UIThemeHelper.get_safe_insets(get_viewport_rect().size)
	_center_margin.add_theme_constant_override("margin_top", 16 + int(insets["top"]))
	_center_margin.add_theme_constant_override("margin_bottom", 16 + int(insets["bottom"]))
	_center_margin.add_theme_constant_override("margin_left", 16 + int(insets["left"]))
	_center_margin.add_theme_constant_override("margin_right", 16 + int(insets["right"]))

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
	btn.custom_minimum_size = Vector2(48.0, 54.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIThemeHelper.style_button(btn, UIThemeHelper.COL_CREAM, 22, 54.0, false)
	btn.pressed.connect(func() -> void: _step_browse(dir))
	parent.add_child(btn)

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.82)
	add_child(dim)

	_center_margin = MarginContainer.new()
	_center_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center_margin)

	var center: CenterContainer = CenterContainer.new()
	_center_margin.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(420.0, 0.0)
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

	var stage: PanelContainer = PanelContainer.new()
	var stage_style: StyleBoxFlat = StyleBoxFlat.new()
	stage_style.bg_color = SAND_STAGE
	stage_style.border_color = STAGE_BORDER
	stage_style.set_border_width_all(3)
	stage_style.set_corner_radius_all(0)
	stage_style.content_margin_left = 10.0
	stage_style.content_margin_right = 10.0
	stage_style.content_margin_top = 12.0
	stage_style.content_margin_bottom = 12.0
	stage.add_theme_stylebox_override("panel", stage_style)
	box.add_child(stage)

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 10)
	stage.add_child(nav_row)
	_make_nav_btn(nav_row, "<", -1)

	var preview_col: VBoxContainer = VBoxContainer.new()
	preview_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_col.add_theme_constant_override("separation", 6)
	nav_row.add_child(preview_col)
	_status_lbl = _make_label(preview_col, "1/5  OWNED", 12, UIThemeHelper.COL_INK, 0, HORIZONTAL_ALIGNMENT_CENTER)
	_car_tex_rect = TextureRect.new()
	_car_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_car_tex_rect.custom_minimum_size = Vector2(126.0, 76.0)
	_car_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_car_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_car_tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview_col.add_child(_car_tex_rect)
	_make_nav_btn(nav_row, ">", 1)

	_name_lbl = _make_label(box, "RALLY COUPE", 24, UIThemeHelper.COL_CREAM, 2, HORIZONTAL_ALIGNMENT_CENTER)
	_perk_lbl = _make_label(box, "BALANCED ALL-ROUNDER", 13, UIThemeHelper.COL_GOLD, 1, HORIZONTAL_ALIGNMENT_CENTER)

	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 8)
	box.add_child(stats_box)
	_speed_pips = _add_stat_bar(stats_box, "SPEED")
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
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.set_corner_radius_all(0)
		sb.set_border_width_all(2)
		sb.border_color = UIThemeHelper.COL_CREAM if i < value else UIThemeHelper.COL_MUTED
		sb.bg_color = fill_color if i < value else UIThemeHelper.COL_INK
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
			_feedback_lbl.text = "NEED %d MORE COINS" % (price - SaveManager.coins)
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
	_status_lbl.text = "%d/%d  %s" % [_browse_index + 1, ids.size(), "EQUIPPED" if equipped else ("OWNED" if unlocked else "LOCKED")]
	_car_tex_rect.texture = CarCatalog.get_sprite(car_id)
	_name_lbl.text = str(cfg["name"])
	_perk_lbl.text = str(cfg["perk"])
	_set_pips(_speed_pips, int(cfg["stat_speed"]), UIThemeHelper.COL_ORANGE)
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
