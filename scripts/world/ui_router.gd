class_name UIRouter
extends RefCounted

var hud: Control = null
var main_menu: Control = null
var pause_menu: Control = null
var game_over: Control = null
var settings_panel: Control = null
var garage_panel: Control = null
var touch_steer_overlay: Control = null
var analog_stick: Control = null
var offscreen_indicators: Control = null

var _settings_from_pause: bool = false
var _garage_from_game_over: bool = false


func _init(
	p_hud: Control,
	p_menu: Control,
	p_pause: Control,
	p_over: Control,
	p_settings: Control,
	p_garage: Control,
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
	touch_steer_overlay = p_touch
	analog_stick = p_stick
	offscreen_indicators = p_indicators


func set_panels(show_hud: bool, show_menu: bool, show_pause: bool, show_over: bool, show_settings: bool, show_garage: bool) -> void:
	hud.visible = show_hud
	main_menu.visible = show_menu
	pause_menu.visible = show_pause
	game_over.visible = show_over
	settings_panel.visible = show_settings
	garage_panel.visible = show_garage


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


func close_active_modal() -> bool:
	if settings_panel.visible:
		close_settings()
		return true
	if garage_panel.visible:
		close_garage()
		return true
	return false
