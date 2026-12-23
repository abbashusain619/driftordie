class_name UIRouter
extends RefCounted

var hud: Control = null
var main_menu: Control = null
var pause_menu: Control = null
var game_over: Control = null
var settings_panel: Control = null
var garage_panel: Control = null
var shop_panel: Control = null
var revive_prompt: Control = null
var touch_steer_overlay: Control = null
var analog_stick: Control = null
var offscreen_indicators: Control = null

var _settings_from_pause: bool = false
var _garage_from_game_over: bool = false
var _shop_return_target: String = "menu"


func _init(
	p_hud: Control,
	p_menu: Control,
	p_pause: Control,
	p_over: Control,
	p_settings: Control,
	p_garage: Control,
	p_shop: Control,
	p_revive: Control,
	p_touch: Control,
	p_stick: Control,
	p_indicators: Control
) -> void:
	hud = p_hud
	main_menu = p_menu
	pause_menu = p_pause
	game_over = p_over
	settings_panel = p_settings
	garage_panel = p_garage
	shop_panel = p_shop
	revive_prompt = p_revive
	touch_steer_overlay = p_touch
	analog_stick = p_stick
	offscreen_indicators = p_indicators
	main_menu.garage_pressed.connect(open_garage.bind(false))
	main_menu.shop_pressed.connect(open_shop.bind("menu"))
	main_menu.settings_pressed.connect(open_settings.bind(false))
	pause_menu.settings_pressed.connect(open_settings.bind(true))
	game_over.garage_pressed.connect(open_garage.bind(true))
	game_over.shop_pressed.connect(open_shop.bind("game_over"))
	settings_panel.closed.connect(close_settings)
	garage_panel.closed.connect(close_garage)
	garage_panel.shop_pressed.connect(open_shop.bind("garage"))
	shop_panel.closed.connect(close_shop)


func set_panels(show_hud: bool, show_menu: bool, show_pause: bool, show_over: bool, show_settings: bool, show_garage: bool, show_revive: bool = false, show_shop: bool = false) -> void:
	hud.visible = show_hud
	main_menu.visible = show_menu
	pause_menu.visible = show_pause
	game_over.visible = show_over
	settings_panel.visible = show_settings
	garage_panel.visible = show_garage
	shop_panel.visible = show_shop
	revive_prompt.visible = show_revive


func enter_playing(show_hint: bool = true) -> void:
	apply_control_visibility()
	touch_steer_overlay.call("reset_input")
	if show_hint:
		touch_steer_overlay.call("start_run_hint")
	analog_stick.call("reset_stick")
	offscreen_indicators.visible = true
	set_panels(true, false, false, false, false, false, false)


func enter_menu() -> void:
	hide_gameplay_inputs()
	main_menu.call("refresh_stats")
	set_panels(false, true, false, false, false, false, false)


func enter_pause() -> void:
	hide_gameplay_inputs(false)
	pause_menu.visible = true


func enter_revive(cause: String, prompt_state: Dictionary = {}) -> void:
	hide_gameplay_inputs(false)
	var can_ad: bool = bool(prompt_state.get("can_ad", true))
	var coin_cost: int = int(prompt_state.get("coin_cost", 0))
	var wallet_coins: int = int(prompt_state.get("wallet_coins", SaveManager.coins))
	revive_prompt.call("open_prompt", cause, can_ad, coin_cost, wallet_coins)
	set_panels(false, false, false, false, false, false, true)


func enter_game_over() -> void:
	hide_gameplay_inputs()
	set_panels(false, false, false, true, false, false, false)


func hide_gameplay_inputs(hide_indicators: bool = true) -> void:
	touch_steer_overlay.set("is_enabled", false)
	touch_steer_overlay.call("reset_input")
	touch_steer_overlay.visible = false
	analog_stick.call("reset_stick")
	analog_stick.visible = false
	if hide_indicators:
		offscreen_indicators.visible = false


func apply_control_visibility() -> void:
	var use_stick: bool = SaveManager.control_mode == SaveManager.CONTROL_ANALOG_STICK
	analog_stick.visible = use_stick
	touch_steer_overlay.visible = not use_stick
	touch_steer_overlay.set("is_enabled", not use_stick)
	if use_stick:
		touch_steer_overlay.call("reset_input")
	else:
		analog_stick.call("reset_stick")


func open_settings(from_pause: bool) -> void:
	_settings_from_pause = from_pause
	main_menu.visible = false
	pause_menu.visible = false
	settings_panel.call("open_panel")


func close_settings() -> void:
	settings_panel.visible = false
	if _settings_from_pause:
		pause_menu.visible = true
	else:
		main_menu.call("refresh_stats")
		main_menu.visible = true


func open_garage(from_game_over: bool) -> void:
	_garage_from_game_over = from_game_over
	main_menu.visible = false
	game_over.visible = false
	garage_panel.call("open_panel")


func close_garage() -> void:
	garage_panel.visible = false
	if _garage_from_game_over:
		game_over.call("refresh_wallet", SaveManager.coins)
		game_over.visible = true
	else:
		main_menu.call("refresh_stats")
		main_menu.visible = true


func open_shop(return_target: String) -> void:
	_shop_return_target = return_target
	main_menu.visible = false
	garage_panel.visible = false
	game_over.visible = false
	shop_panel.call("open_panel")


func close_shop() -> void:
	shop_panel.visible = false
	if _shop_return_target == "garage":
		garage_panel.call("refresh_wallet")
		garage_panel.visible = true
	elif _shop_return_target == "game_over":
		game_over.call("refresh_wallet", SaveManager.coins)
		game_over.visible = true
	else:
		main_menu.call("refresh_stats")
		main_menu.visible = true


func close_active_modal() -> bool:
	if shop_panel.visible:
		close_shop()
		return true
	if settings_panel.visible:
		close_settings()
		return true
	if garage_panel.visible:
		close_garage()
		return true
	return false
