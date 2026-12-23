extends Control

signal play_pressed()
signal garage_pressed()
signal shop_pressed()
signal arena_preview_requested(arena_id: String)
signal settings_pressed()

const RetroLogoScript: GDScript = preload("res://scripts/ui/retro_logo.gd")
const MenuDockBuilder = preload("res://scripts/ui/menu_dock_builder.gd")
const BLINK_INTERVAL: float = 0.45

var _header_style: StyleBoxFlat = null
var _footer_style: StyleBoxFlat = null
var _best_score_lbl: Label = null
var _coins_lbl: Label = null
var _settings_btn: Button = null
var _career_lbl: Label = null
var _play_btn: Button = null
var _shield_btn: Button = null
var _garage_btn: Button = null
var _shop_btn: Button = null
var _arena_btn: Button = null
var _preview_arena: String = ArenaCatalog.DEFAULT_ARENA_ID
var _arena_denied_timer: float = 0.0
var _shield_denied_timer: float = 0.0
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
	_header_style.content_margin_top = 12.0 + float(insets["top"])
	_header_style.content_margin_left = 16.0 + float(insets["left"])
	_header_style.content_margin_right = 16.0 + float(insets["right"])
	_footer_style.content_margin_bottom = 8.0 + float(insets["bottom"])

func _process(delta: float) -> void:
	if not visible: return
	if _arena_denied_timer > 0.0:
		_arena_denied_timer = maxf(_arena_denied_timer - delta, 0.0)
		if _arena_denied_timer == 0.0: _refresh_arena_btn()
	if _shield_denied_timer > 0.0:
		_shield_denied_timer = maxf(_shield_denied_timer - delta, 0.0)
		if _shield_denied_timer == 0.0: _refresh_shield_btn()
	if _play_btn != null:
		_blink_timer += delta
		if _blink_timer >= BLINK_INTERVAL:
			_blink_timer = 0.0; _blink_on = not _blink_on
			_play_btn.text = "> START <" if _blink_on else "  START  "


func _build_ui() -> void:
	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT); root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_theme_constant_override("separation", 0); add_child(root_box)

	var hdr: Dictionary = MenuDockBuilder.build_header(
		root_box,
		func() -> void: shop_pressed.emit(),
		func() -> void: settings_pressed.emit()
	)
	_header_style = hdr["header_style"] as StyleBoxFlat
	_best_score_lbl = hdr["best_score_lbl"] as Label
	_coins_lbl = hdr["coins_lbl"] as Label
	_settings_btn = hdr["settings_btn"] as Button

	var logo_margin: MarginContainer = MarginContainer.new()
	logo_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_margin.add_theme_constant_override("margin_top", 14); logo_margin.add_theme_constant_override("margin_left", 16)
	logo_margin.add_theme_constant_override("margin_right", 16); root_box.add_child(logo_margin)
	var logo: Control = RetroLogoScript.new() as Control
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL; logo_margin.add_child(logo)

	var stage_window: Control = Control.new()
	stage_window.size_flags_vertical = Control.SIZE_EXPAND_FILL; stage_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(stage_window)

	var dock: Dictionary = MenuDockBuilder.build_dock(root_box, {
		"on_play": func() -> void: play_pressed.emit(),
		"on_shield": _on_shield_btn_pressed,
		"on_garage": func() -> void: garage_pressed.emit(),
		"on_shop": func() -> void: shop_pressed.emit(),
		"on_arena_step": _step_arena,
		"on_arena_btn": _on_arena_btn_pressed,
	})
	_play_btn = dock["play_btn"] as Button
	_shield_btn = dock["shield_btn"] as Button
	_garage_btn = dock["garage_btn"] as Button
	_shop_btn = dock["shop_btn"] as Button
	_arena_btn = dock["arena_btn"] as Button

	var footer: PanelContainer = PanelContainer.new()
	_footer_style = MenuDockBuilder.make_footer_style()
	footer.add_theme_stylebox_override("panel", _footer_style); root_box.add_child(footer)
	_career_lbl = Label.new(); _career_lbl.text = "BEST 00:00  |  KILLS 000  |  MAX x1"
	_career_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(_career_lbl, 11, UIThemeHelper.COL_MUTED, 0); footer.add_child(_career_lbl)


func _on_wallet_changed(total: int) -> void:
	if _coins_lbl != null: _coins_lbl.text = str(total)
	_refresh_arena_btn()
	_refresh_shield_btn()

func _on_shield_btn_pressed() -> void:
	var res: Dictionary = MenuDockBuilder.handle_shield_toggle_press()
	_shield_denied_timer = 1.4 if bool(res["denied"]) else 0.0
	_refresh_shield_btn()

func _refresh_shield_btn() -> void:
	MenuDockBuilder.refresh_shield_toggle_button(_shield_btn, true, _shield_denied_timer > 0.0)

func reset_arena_preview() -> void:
	_preview_arena = SaveManager.selected_arena; _arena_denied_timer = 0.0; _shield_denied_timer = 0.0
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
		_arena_btn.text = "ARENA\n%s" % str(cfg["name"])
		UIThemeHelper.style_button(_arena_btn, cfg["accent"], 12, 50.0, false)
	elif _arena_denied_timer > 0.0:
		_arena_btn.text = "NEED %d\nMORE" % (price - SaveManager.coins)
		UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_RED, 12, 50.0, false)
	elif SaveManager.coins >= price:
		_arena_btn.text = "UNLOCK\n%s %d" % [str(cfg["name"]), price]
		UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_GOLD, 11, 50.0, true)
	else:
		_arena_btn.text = "%s\n%d COINS" % [str(cfg["name"]), price]
		UIThemeHelper.style_button(_arena_btn, UIThemeHelper.COL_MUTED, 11, 50.0, false)
	MenuDockBuilder.tighten_btn_padding(_arena_btn, 6.0, 4.0)

func refresh_stats() -> void:
	if _best_score_lbl != null: _best_score_lbl.text = "%06d" % SaveManager.high_score
	if _coins_lbl != null: _coins_lbl.text = str(SaveManager.coins)
	if _career_lbl != null:
		_career_lbl.text = "BEST %s  |  KILLS %03d  |  MAX x%d" % [UIThemeHelper.format_time(SaveManager.best_time), SaveManager.total_kills, SaveManager.best_combo]
	if _garage_btn != null:
		var has_new: bool = SaveManager.has_affordable_locked_car()
		_garage_btn.text = "GARAGE - NEW!" if has_new else "GARAGE (%d/%d)" % [SaveManager.unlocked_cars.size(), CarCatalog.get_all_ids().size()]
		UIThemeHelper.style_button(_garage_btn, UIThemeHelper.COL_GOLD, 14, 50.0, has_new)
	_refresh_arena_btn()
	_refresh_shield_btn()
