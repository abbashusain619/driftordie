extends RefCounted

const RevivePolicy = preload("res://scripts/world/revive_policy.gd")


static func make_bar_style(border_col: Color, is_top: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UIThemeHelper.COL_INK
	sb.border_color = border_col
	if is_top:
		sb.border_width_bottom = 2
	else:
		sb.border_width_top = 2
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 16.0 if is_top else 12.0
	sb.content_margin_right = 16.0 if is_top else 12.0
	sb.content_margin_top = 12.0 if is_top else 8.0
	sb.content_margin_bottom = 10.0 if is_top else 8.0
	return sb


static func make_footer_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(UIThemeHelper.COL_INK.r, UIThemeHelper.COL_INK.g, UIThemeHelper.COL_INK.b, 0.72)
	sb.set_border_width_all(0)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 8.0
	return sb


static func build_header(root_box: VBoxContainer, on_shop_pressed: Callable, on_settings_pressed: Callable) -> Dictionary:
	var header: PanelContainer = PanelContainer.new()
	var header_style: StyleBoxFlat = make_bar_style(UIThemeHelper.COL_GOLD, true)
	header.add_theme_stylebox_override("panel", header_style)
	root_box.add_child(header)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 8)
	header.add_child(hdr_row)

	var score_col: VBoxContainer = _make_hdr_col(hdr_row)
	var score_title: Label = Label.new()
	score_title.text = "HI-SCORE"
	UIThemeHelper.style_label(score_title, 11, UIThemeHelper.COL_MUTED, 0)
	score_col.add_child(score_title)
	var best_score_lbl: Label = Label.new()
	best_score_lbl.text = "000000"
	UIThemeHelper.style_label(best_score_lbl, 20, UIThemeHelper.COL_GOLD, 2)
	score_col.add_child(best_score_lbl)

	var coins_col: VBoxContainer = _make_hdr_col(hdr_row)
	var coins_title: Label = Label.new()
	coins_title.text = "COINS"
	coins_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(coins_title, 11, UIThemeHelper.COL_MUTED, 0)
	coins_col.add_child(coins_title)
	var coins_row: HBoxContainer = HBoxContainer.new()
	coins_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coins_row.add_theme_constant_override("separation", 5)
	coins_col.add_child(coins_row)
	var coin_icon: TextureRect = TextureRect.new()
	coin_icon.texture = PixelSprites.get_coin_frame(0)
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.custom_minimum_size = Vector2(18.0, 18.0)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_row.add_child(coin_icon)
	var coins_lbl: Label = Label.new()
	coins_lbl.text = "0"
	UIThemeHelper.style_label(coins_lbl, 20, UIThemeHelper.COL_GOLD, 2)
	coins_row.add_child(coins_lbl)
	var add_coins_btn: Button = _make_dock_btn("+", UIThemeHelper.COL_GOLD, 15, 24.0, true, _make_click_cb(on_shop_pressed), false)
	add_coins_btn.custom_minimum_size = Vector2(24.0, 24.0)
	add_coins_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tighten_btn_padding(add_coins_btn, 4.0, 0.0)
	coins_row.add_child(add_coins_btn)

	var opt_col: HBoxContainer = HBoxContainer.new()
	opt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_col.alignment = BoxContainer.ALIGNMENT_END
	hdr_row.add_child(opt_col)
	var settings_btn: Button = _make_dock_btn("", UIThemeHelper.COL_CREAM, 14, 44.0, false, _make_click_cb(on_settings_pressed), false)
	settings_btn.custom_minimum_size = Vector2(44.0, 44.0)
	settings_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	settings_btn.icon = ShopSprites.get_icon("gear")
	settings_btn.expand_icon = true
	tighten_btn_padding(settings_btn, 9.0, 9.0)
	opt_col.add_child(settings_btn)

	return {
		"header_style": header_style,
		"best_score_lbl": best_score_lbl,
		"coins_lbl": coins_lbl,
		"settings_btn": settings_btn,
	}


static func tighten_btn_padding(btn: Button, pad_x: float, pad_y: float) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = btn.get_theme_stylebox(st) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = pad_x
			sb.content_margin_right = pad_x
			sb.content_margin_top = pad_y
			sb.content_margin_bottom = pad_y


static func _make_hdr_col(parent: HBoxContainer) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	parent.add_child(col)
	return col


static func _make_dock_btn(text: String, accent: Color, font_size: int, min_h: float, filled: bool, on_pressed: Callable, expand: bool = true) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	if expand:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(btn, accent, font_size, min_h, filled)
	btn.pressed.connect(on_pressed)
	return btn


static func _make_click_cb(target: Callable) -> Callable:
	return func() -> void:
		AudioManager.play("ui_click")
		target.call()


static func build_dock(root_box: VBoxContainer, callbacks: Dictionary) -> Dictionary:
	var dock_margin: MarginContainer = MarginContainer.new()
	dock_margin.add_theme_constant_override("margin_left", 20)
	dock_margin.add_theme_constant_override("margin_right", 20)
	dock_margin.add_theme_constant_override("margin_bottom", 14)
	root_box.add_child(dock_margin)
	var dock_box: VBoxContainer = VBoxContainer.new()
	dock_box.add_theme_constant_override("separation", 10)
	dock_margin.add_child(dock_box)

	var play_btn: Button = _make_dock_btn("> START <", UIThemeHelper.COL_RED, 26, 60.0, true, _make_click_cb(callbacks["on_play"]))
	dock_box.add_child(play_btn)

	var loadout_row: HBoxContainer = HBoxContainer.new()
	loadout_row.add_theme_constant_override("separation", 10)
	dock_box.add_child(loadout_row)
	var garage_btn: Button = _make_dock_btn("GARAGE (1/10)", UIThemeHelper.COL_GOLD, 14, 50.0, false, _make_click_cb(callbacks["on_garage"]))
	loadout_row.add_child(garage_btn)

	var arena_row: HBoxContainer = HBoxContainer.new()
	arena_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_row.add_theme_constant_override("separation", 4)
	loadout_row.add_child(arena_row)
	var on_step: Callable = callbacks["on_arena_step"] as Callable
	var prev_btn: Button = _make_dock_btn("<", UIThemeHelper.COL_CREAM, 14, 50.0, false, on_step.bind(-1), false)
	prev_btn.custom_minimum_size.x = 32.0
	tighten_btn_padding(prev_btn, 4.0, 4.0)
	arena_row.add_child(prev_btn)
	var arena_btn: Button = _make_dock_btn("ARENA\nDESERT", UIThemeHelper.COL_GOLD, 12, 50.0, false, callbacks["on_arena_btn"] as Callable)
	tighten_btn_padding(arena_btn, 6.0, 4.0)
	arena_row.add_child(arena_btn)
	var next_btn: Button = _make_dock_btn(">", UIThemeHelper.COL_CREAM, 14, 50.0, false, on_step.bind(1), false)
	next_btn.custom_minimum_size.x = 32.0
	tighten_btn_padding(next_btn, 4.0, 4.0)
	arena_row.add_child(next_btn)

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	dock_box.add_child(bottom_row)
	var shield_btn: Button = create_shield_toggle_button(callbacks["on_shield"] as Callable)
	shield_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_btn.custom_minimum_size = Vector2(0.0, 46.0)
	bottom_row.add_child(shield_btn)
	var shop_btn: Button = _make_dock_btn("SHOP", UIThemeHelper.COL_GREEN, 15, 46.0, true, _make_click_cb(callbacks["on_shop"]), true)
	shop_btn.icon = ShopSprites.get_icon("bag")
	shop_btn.expand_icon = true
	bottom_row.add_child(shop_btn)

	return {
		"play_btn": play_btn,
		"shield_btn": shield_btn,
		"garage_btn": garage_btn,
		"shop_btn": shop_btn,
		"arena_btn": arena_btn,
	}


static func create_shield_toggle_button(on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.icon = PixelSprites.get_pickup_sprite(0)
	btn.expand_icon = true
	btn.pressed.connect(on_pressed)
	return btn


static func refresh_shield_toggle_button(btn: Button, compact_chip: bool = false, denied: bool = false) -> void:
	if btn == null:
		return
	RevivePolicy.sync_head_start_shield()
	var h: float = 46.0 if compact_chip else 42.0
	var fs: int = 13
	var cost: int = RevivePolicy.HEAD_START_SHIELD_COST
	btn.visible = true
	if RevivePolicy.car_starts_shielded():
		btn.disabled = true
		btn.text = "SHIELD: FREE" if compact_chip else "SHIELD: INCLUDED"
		UIThemeHelper.style_button(btn, UIThemeHelper.COL_BLUE, fs, h, false)
	elif denied:
		var need: int = maxi(cost - SaveManager.coins, 1)
		btn.disabled = false
		btn.text = "NEED %d MORE" % need if compact_chip else "NEED %d MORE COINS" % need
		UIThemeHelper.style_button(btn, UIThemeHelper.COL_RED, fs, h, false)
	elif SaveManager.head_start_shield_armed:
		btn.disabled = false
		btn.text = "SHIELD: ON" if compact_chip else "START SHIELD: ON (%d COINS)" % cost
		UIThemeHelper.style_button(btn, UIThemeHelper.COL_BLUE, fs, h, true)
	elif SaveManager.coins >= cost:
		btn.disabled = false
		btn.text = "SHIELD (%d)" % cost if compact_chip else "START SHIELD (%d COINS)" % cost
		UIThemeHelper.style_button(btn, UIThemeHelper.COL_BLUE, fs, h, false)
	else:
		btn.disabled = false
		btn.text = "SHIELD (%d)" % cost if compact_chip else "START SHIELD (%d COINS)" % cost
		UIThemeHelper.style_button(btn, UIThemeHelper.COL_MUTED, fs, h, false)
	if compact_chip:
		tighten_btn_padding(btn, 10.0, 6.0)


static func handle_shield_toggle_press() -> Dictionary:
	var res: Dictionary = RevivePolicy.toggle_head_start_shield()
	if bool(res["denied"]):
		AudioManager.play("denied")
	elif bool(res["armed"]):
		AudioManager.play("purchase")
	else:
		AudioManager.play("ui_click")
	AudioManager.vibrate(20)
	return res
