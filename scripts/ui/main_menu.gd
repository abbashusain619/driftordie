extends Control

signal play_pressed()
signal garage_pressed()
signal shop_pressed()
signal arena_preview_requested(arena_id: String)
signal toggle_controls_pressed()
signal settings_pressed()

const RetroLogoScript: GDScript = preload("res://scripts/ui/retro_logo.gd")
const BLINK_INTERVAL: float = 0.45

var _header_style: StyleBoxFlat = null
var _footer_style: StyleBoxFlat = null
var _best_score_lbl: Label = null
var _coins_lbl: Label = null
var _best_time_lbl: Label = null
var _career_lbl: Label = null
var _play_btn: Button = null
var _garage_btn: Button = null
var _shop_btn: Button = null
var _arena_btn: Button = null
var _controls_btn: Button = null
var _preview_arena: String = ArenaCatalog.DEFAULT_ARENA_ID
var _arena_denied_timer: float = 0.0
var _blink_timer: float = 0.0
var _blink_on: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_arena = SaveManager.selected_arena
	_build_ui(); _apply_safe_area()
	GameEvents.wallet_changed.connect(_on_wallet_changed)
	refresh_stats()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: _apply_safe_area()

func _apply_safe_area() -> void:
	if _header_style == null or _footer_style == null: return
	var insets: Dictionary = UIThemeHelper.get_safe_insets(get_viewport_rect().size)
	_header_style.content_margin_top = 18.0 + float(insets["top"])
	_header_style.content_margin_left = 18.0 + float(insets["left"])
	_header_style.content_margin_right = 18.0 + float(insets["right"])
	_footer_style.content_margin_bottom = 12.0 + float(insets["bottom"])

func _process(delta: float) -> void:
	if not visible: return
	if _arena_denied_timer > 0.0:
		_arena_denied_timer = maxf(_arena_denied_timer - delta, 0.0)
		if _arena_denied_timer == 0.0: _refresh_arena_btn()
	if _play_btn != null:
		_blink_timer += delta
		if _blink_timer >= BLINK_INTERVAL:
			_blink_timer = 0.0; _blink_on = not _blink_on
			_play_btn.text = "> START <" if _blink_on else "  START  "


func _make_bar_style(border_col: Color, is_top: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UIThemeHelper.COL_INK; sb.border_color = border_col
	if is_top: sb.border_width_bottom = 3
	else: sb.border_width_top = 3
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 18.0 if is_top else 12.0; sb.content_margin_right = 18.0 if is_top else 12.0
	sb.content_margin_top = 18.0 if is_top else 10.0; sb.content_margin_bottom = 12.0
	return sb

func _build_ui() -> void:
	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT); root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_theme_constant_override("separation", 0); add_child(root_box)

	var header: PanelContainer = PanelContainer.new()
	_header_style = _make_bar_style(UIThemeHelper.COL_GOLD, true)
	header.add_theme_stylebox_override("panel", _header_style); root_box.add_child(header)
	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER; hdr_row.add_theme_constant_override("separation", 8)
	header.add_child(hdr_row)

	var score_col: VBoxContainer = VBoxContainer.new()
	score_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_col.add_theme_constant_override("separation", 1)
	hdr_row.add_child(score_col)
	var score_title: Label = Label.new(); score_title.text = "HI-SCORE"
	UIThemeHelper.style_label(score_title, 12, UIThemeHelper.COL_MUTED, 0); score_col.add_child(score_title)
	_best_score_lbl = Label.new(); _best_score_lbl.text = "000000"
	UIThemeHelper.style_label(_best_score_lbl, 22, UIThemeHelper.COL_GOLD, 2); score_col.add_child(_best_score_lbl)

	var coins_col: VBoxContainer = VBoxContainer.new()
	coins_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coins_col.add_theme_constant_override("separation", 1)
	hdr_row.add_child(coins_col)
	var coins_title: Label = Label.new(); coins_title.text = "COINS"; coins_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(coins_title, 12, UIThemeHelper.COL_MUTED, 0); coins_col.add_child(coins_title)
	var coins_row: HBoxContainer = HBoxContainer.new()
	coins_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coins_row.add_theme_constant_override("separation", 5)
	coins_col.add_child(coins_row)
	var coin_icon: TextureRect = TextureRect.new()
	coin_icon.texture = PixelSprites.get_coin_frame(0); coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.custom_minimum_size = Vector2(18.0, 18.0); coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_row.add_child(coin_icon)
	_coins_lbl = Label.new(); _coins_lbl.text = "0"
	UIThemeHelper.style_label(_coins_lbl, 22, UIThemeHelper.COL_GOLD, 2); coins_row.add_child(_coins_lbl)
	var add_coins_btn: Button = Button.new(); add_coins_btn.text = "+"
	add_coins_btn.custom_minimum_size = Vector2(26.0, 26.0); add_coins_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIThemeHelper.style_button(add_coins_btn, UIThemeHelper.COL_GOLD, 16, 26.0, true)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = add_coins_btn.get_theme_stylebox(st) as StyleBoxFlat
		if sb != null: sb.content_margin_left = 4.0; sb.content_margin_right = 4.0; sb.content_margin_top = 0.0; sb.content_margin_bottom = 0.0
	add_coins_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); shop_pressed.emit())
	coins_row.add_child(add_coins_btn)

	var time_col: VBoxContainer = VBoxContainer.new()
	time_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_col.add_theme_constant_override("separation", 1)
	hdr_row.add_child(time_col)
	var time_title: Label = Label.new(); time_title.text = "BEST TIME"; time_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIThemeHelper.style_label(time_title, 12, UIThemeHelper.COL_MUTED, 0); time_col.add_child(time_title)
	_best_time_lbl = Label.new(); _best_time_lbl.text = "00:00"; _best_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIThemeHelper.style_label(_best_time_lbl, 22, UIThemeHelper.COL_CREAM, 2); time_col.add_child(_best_time_lbl)

	var logo_margin: MarginContainer = MarginContainer.new()
	logo_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_margin.add_theme_constant_override("margin_top", 26); logo_margin.add_theme_constant_override("margin_left", 16)
	logo_margin.add_theme_constant_override("margin_right", 16); root_box.add_child(logo_margin)
	var logo: Control = RetroLogoScript.new() as Control
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL; logo_margin.add_child(logo)

	var stage_window: Control = Control.new()
	stage_window.size_flags_vertical = Control.SIZE_EXPAND_FILL; stage_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(stage_window)

	var dock_margin: MarginContainer = MarginContainer.new()
	dock_margin.add_theme_constant_override("margin_left", 24); dock_margin.add_theme_constant_override("margin_right", 24)
	dock_margin.add_theme_constant_override("margin_bottom", 20); root_box.add_child(dock_margin)
	var dock_box: VBoxContainer = VBoxContainer.new()
	dock_box.add_theme_constant_override("separation", 12); dock_margin.add_child(dock_box)

	_play_btn = Button.new(); _play_btn.text = "> START <"
	UIThemeHelper.style_button(_play_btn, UIThemeHelper.COL_RED, 26, 62.0, true)
	_play_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); play_pressed.emit())
	dock_box.add_child(_play_btn)

	var mid_row: HBoxContainer = HBoxContainer.new(); mid_row.add_theme_constant_override("separation", 10); dock_box.add_child(mid_row)
	_garage_btn = Button.new(); _garage_btn.text = "GARAGE (1/10)"; _garage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(_garage_btn, UIThemeHelper.COL_GOLD, 16, 52.0, false)
	_garage_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); garage_pressed.emit())
	mid_row.add_child(_garage_btn)
	_shop_btn = Button.new(); _shop_btn.text = "SHOP"; _shop_btn.icon = ShopSprites.get_icon("bag")
	_shop_btn.expand_icon = true; _shop_btn.custom_minimum_size.x = 136.0
	UIThemeHelper.style_button(_shop_btn, UIThemeHelper.COL_GREEN, 16, 52.0, true)
	_shop_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); shop_pressed.emit())
	mid_row.add_child(_shop_btn)

	var arena_row: HBoxContainer = HBoxContainer.new()
	arena_row.add_theme_constant_override("separation", 8)
	dock_box.add_child(arena_row)
	var prev_btn: Button = Button.new(); prev_btn.text = "<"; prev_btn.custom_minimum_size.x = 44.0
	UIThemeHelper.style_button(prev_btn, UIThemeHelper.COL_CREAM, 16, 46.0, false)
	prev_btn.pressed.connect(_step_arena.bind(-1)); arena_row.add_child(prev_btn)
	_arena_btn = Button.new(); _arena_btn.text = "ARENA: DESERT"; _arena_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_GOLD, 14, 46.0, false)
	_arena_btn.pressed.connect(_on_arena_btn_pressed); arena_row.add_child(_arena_btn)
	var next_btn: Button = Button.new(); next_btn.text = ">"; next_btn.custom_minimum_size.x = 44.0
	UIThemeHelper.style_button(next_btn, UIThemeHelper.COL_CREAM, 16, 46.0, false)
	next_btn.pressed.connect(_step_arena.bind(1)); arena_row.add_child(next_btn)

	var util_row: HBoxContainer = HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 10)
	dock_box.add_child(util_row)
	_controls_btn = Button.new()
	_controls_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(_controls_btn, UIThemeHelper.COL_GOLD, 14, 46.0, false)
	_controls_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); toggle_controls_pressed.emit())
	util_row.add_child(_controls_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "OPTIONS"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(settings_btn, UIThemeHelper.COL_CREAM, 14, 46.0, false)
	settings_btn.pressed.connect(func() -> void: AudioManager.play("ui_click"); settings_pressed.emit())
	util_row.add_child(settings_btn)

	var footer: PanelContainer = PanelContainer.new()
	_footer_style = _make_bar_style(UIThemeHelper.COL_CREAM, false)
	footer.add_theme_stylebox_override("panel", _footer_style); root_box.add_child(footer)
	_career_lbl = Label.new(); _career_lbl.text = "KILLS 000   |   MAX COMBO x1"
	_career_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_career_lbl, 13, UIThemeHelper.COL_MUTED, 0); footer.add_child(_career_lbl)


func _on_wallet_changed(total: int) -> void:
	if _coins_lbl != null: _coins_lbl.text = str(total)
	_refresh_arena_btn()

func reset_arena_preview() -> void:
	_preview_arena = SaveManager.selected_arena; _arena_denied_timer = 0.0
	refresh_stats()

func _step_arena(dir: int) -> void:
	AudioManager.play("ui_click")
	_preview_arena = ArenaCatalog.get_next_id(_preview_arena) if dir > 0 else ArenaCatalog.get_prev_id(_preview_arena)
	_arena_denied_timer = 0.0
	if SaveManager.is_arena_unlocked(_preview_arena): SaveManager.set_selected_arena(_preview_arena)
	else: arena_preview_requested.emit(_preview_arena)
	_refresh_arena_btn()

func _on_arena_btn_pressed() -> void:
	if SaveManager.is_arena_unlocked(_preview_arena): _step_arena(1); return
	if SaveManager.buy_arena(_preview_arena):
		AudioManager.play("purchase"); AudioManager.vibrate(35); _arena_denied_timer = 0.0; refresh_stats()
	else:
		AudioManager.play("denied"); AudioManager.vibrate(20); _arena_denied_timer = 1.6; _refresh_arena_btn()

func _refresh_arena_btn() -> void:
	if _arena_btn == null: return
	var cfg: Dictionary = ArenaCatalog.get_arena(_preview_arena)
	var price: int = int(cfg["price"])
	if SaveManager.is_arena_unlocked(_preview_arena):
		_arena_btn.text = "ARENA: %s" % str(cfg["name"])
		UIThemeHelper.style_button(_arena_btn, cfg["accent"], 14, 46.0, false)
	elif _arena_denied_timer > 0.0:
		_arena_btn.text = "NEED %d MORE COINS" % (price - SaveManager.coins)
		UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_RED, 13, 46.0, false)
	elif SaveManager.coins >= price:
		_arena_btn.text = "UNLOCK %s - %d" % [str(cfg["name"]), price]
		UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_GOLD, 13, 46.0, true)
	else:
		_arena_btn.text = "%s - %d COINS" % [str(cfg["name"]), price]
		UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_MUTED, 13, 46.0, false)

func refresh_stats() -> void:
	if _best_score_lbl != null: _best_score_lbl.text = "%06d" % SaveManager.high_score
	if _coins_lbl != null: _coins_lbl.text = str(SaveManager.coins)
	if _best_time_lbl != null: _best_time_lbl.text = UIThemeHelper.format_time(SaveManager.best_time)
	if _career_lbl != null: _career_lbl.text = "KILLS %03d   |   MAX COMBO x%d" % [SaveManager.total_kills, SaveManager.best_combo]
	if _controls_btn != null:
		var is_stick: bool = SaveManager.control_mode == SaveManager.CONTROL_ANALOG_STICK
		_controls_btn.text = "CTRL: STICK" if is_stick else "CTRL: TOUCH"
	if _garage_btn != null:
		var has_new: bool = SaveManager.has_affordable_locked_car()
		_garage_btn.text = "GARAGE - NEW!" if has_new else "GARAGE (%d/%d)" % [SaveManager.unlocked_cars.size(), CarCatalog.get_all_ids().size()]
		UIThemeHelper.style_button(_garage_btn, UIThemeHelper.COL_GOLD, 16, 52.0, has_new)
	_refresh_arena_btn()
