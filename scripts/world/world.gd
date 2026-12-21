extends Node2D

enum GameState { MENU, PLAYING, PAUSED, GAME_OVER }

@onready var ground_rect: ColorRect = $BackgroundLayer/GroundRect
@onready var effects_under_layer: Node2D = $GameplayRoot/EffectsUnderLayer
@onready var obstacle_manager: Node2D = $GameplayRoot/ObstacleManager
@onready var pickup_manager: Node2D = $GameplayRoot/PickupManager
@onready var coin_manager: Node2D = $GameplayRoot/CoinManager
@onready var missiles_root: Node2D = $GameplayRoot/MissilesRoot
@onready var player: CharacterBody2D = $GameplayRoot/Player
@onready var effects_over_layer: Node2D = $GameplayRoot/EffectsOverLayer
@onready var game_director: Node = $GameplayRoot/GameDirector
@onready var offscreen_indicators: Control = $UILayer/OffscreenIndicators
@onready var touch_steer_overlay: Control = $UILayer/TouchSteerOverlay
@onready var analog_stick: Control = $UILayer/AnalogStick
@onready var hud: Control = $UILayer/HUD
@onready var main_menu: Control = $UILayer/MainMenu
@onready var pause_menu: Control = $UILayer/PauseMenu
@onready var game_over: Control = $UILayer/GameOver
@onready var settings_panel: Control = $UILayer/SettingsPanel
@onready var garage_panel: Control = $UILayer/GaragePanel

var _state: GameState = GameState.MENU
var _grid_material: ShaderMaterial = null
var _score: ScoreTracker = ScoreTracker.new()
var _effects: EffectsSpawner = null
var _ui: UIRouter = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_grid_material = ground_rect.material as ShaderMaterial
	_effects = EffectsSpawner.new(effects_under_layer, effects_over_layer)
	_ui = UIRouter.new(hud, main_menu, pause_menu, game_over, settings_panel, garage_panel, touch_steer_overlay, analog_stick, offscreen_indicators)
	player.effects_under_layer = effects_under_layer
	obstacle_manager.target = player
	pickup_manager.player = player
	pickup_manager.obstacle_manager = obstacle_manager
	coin_manager.player = player
	coin_manager.obstacle_manager = obstacle_manager
	game_director.player = player
	game_director.missiles_root = missiles_root
	game_director.obstacle_manager = obstacle_manager
	touch_steer_overlay.set("pause_rect_provider", hud)
	_connect_signals()
	_return_to_menu()

func _connect_signals() -> void:
	GameEvents.player_died.connect(_on_player_died)
	GameEvents.missile_destroyed.connect(_on_missile_destroyed)
	GameEvents.missile_collision_kill.connect(_on_missile_collision_kill)
	GameEvents.pickup_collected.connect(_on_pickup_collected)
	GameEvents.coin_collected.connect(_on_coin_collected)
	GameEvents.car_selected.connect(_on_car_selected)
	GameEvents.emp_triggered.connect(_effects.play_emp_feedback)
	GameEvents.shield_broken.connect(_on_shield_broken)
	GameEvents.phase_changed.connect(_on_phase_changed)
	GameEvents.control_mode_changed.connect(_on_control_mode_changed)
	GameEvents.settings_changed.connect(_on_settings_changed)
	main_menu.play_pressed.connect(_start_new_run)
	main_menu.garage_pressed.connect(func() -> void: _ui.open_garage(false))
	main_menu.toggle_controls_pressed.connect(_on_toggle_controls)
	main_menu.settings_pressed.connect(func() -> void: _ui.open_settings(false))
	hud.pause_pressed.connect(_pause_game)
	pause_menu.resume_pressed.connect(_resume_game)
	pause_menu.settings_pressed.connect(func() -> void: _ui.open_settings(true))
	pause_menu.restart_pressed.connect(_start_new_run)
	pause_menu.main_menu_pressed.connect(_return_to_menu)
	game_over.retry_pressed.connect(_start_new_run)
	game_over.garage_pressed.connect(func() -> void: _ui.open_garage(true))
	game_over.main_menu_pressed.connect(_return_to_menu)
	settings_panel.closed.connect(_ui.close_settings)
	garage_panel.closed.connect(_ui.close_garage)

func _process(_delta: float) -> void:
	if _grid_material == null:
		return
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != null:
		_grid_material.set_shader_parameter("camera_pos", cam.get_screen_center_position())
		_grid_material.set_shader_parameter("camera_zoom", cam.zoom.x)
	_grid_material.set_shader_parameter("viewport_size", get_viewport().get_visible_rect().size)
	_grid_material.set_shader_parameter("time_tint", clampf(float(game_director.get("survival_time")) / 95.0, 0.0, 1.0))

func _physics_process(delta: float) -> void:
	if _state != GameState.PLAYING:
		return
	player.touch_steer_input = float(touch_steer_overlay.get("steer_axis"))
	player.analog_vector = analog_stick.get("pos_vector")
	var tick: Dictionary = _score.tick(delta, bool(player.call("is_boosting")))
	if bool(tick["score_changed"]):
		var score_int: int = int(tick["score"])
		hud.call("set_score", score_int, maxi(SaveManager.high_score, score_int))
	hud.call("set_combo", int(tick["combo"]) if bool(tick["combo_active"]) else 1, float(tick["combo_ratio"]) if bool(tick["combo_active"]) else 0.0)
	hud.call("set_survival_time", float(game_director.get("survival_time")))
	hud.call("set_status", bool(player.get("has_shield")), float(player.get("boost_timer")))

func _start_new_run() -> void:
	get_tree().paused = false
	_state = GameState.PLAYING
	_score.reset()
	_effects.clear_all()
	obstacle_manager.call("reset", randi())
	player.call("reset_for_run", Vector2.ZERO, -PI * 0.5)
	pickup_manager.call("reset_for_run")
	coin_manager.call("reset_for_run")
	game_director.call("reset_for_run")
	_ui.apply_control_visibility()
	touch_steer_overlay.call("reset_input")
	touch_steer_overlay.call("start_run_hint")
	analog_stick.call("reset_stick")
	offscreen_indicators.visible = true
	hud.call("set_score", 0, SaveManager.high_score)
	hud.call("set_coins", 0)
	hud.call("set_combo", 1, 0.0)
	hud.call("set_survival_time", 0.0)
	hud.call("set_status", bool(player.get("has_shield")), 0.0)
	_ui.set_panels(true, false, false, false, false, false)

func _return_to_menu() -> void:
	SaveManager.flush_coins()
	get_tree().paused = false
	_state = GameState.MENU
	game_director.call("stop")
	game_director.set("survival_time", 0.0)
	game_director.call("clear_missiles")
	pickup_manager.call("stop")
	pickup_manager.call("clear_all")
	coin_manager.call("stop")
	coin_manager.call("clear_all")
	_effects.clear_all()
	obstacle_manager.call("reset", 1337)
	player.call("start_attract_demo")
	_ui.hide_gameplay_inputs()
	main_menu.call("refresh_stats")
	_ui.set_panels(false, true, false, false, false, false)

func _pause_game() -> void:
	if _state != GameState.PLAYING:
		return
	SaveManager.flush_coins()
	_state = GameState.PAUSED
	get_tree().paused = true
	_ui.hide_gameplay_inputs(false)
	pause_menu.visible = true

func _resume_game() -> void:
	if _state != GameState.PAUSED:
		return
	_state = GameState.PLAYING
	get_tree().paused = false
	_ui.set_panels(true, false, false, false, false, false)
	_ui.apply_control_visibility()

func _on_toggle_controls() -> void:
	SaveManager.set_control_mode(SaveManager.CONTROL_ANALOG_STICK if SaveManager.control_mode == SaveManager.CONTROL_TOUCH_HALVES else SaveManager.CONTROL_TOUCH_HALVES)
	main_menu.call("refresh_stats")

func _on_control_mode_changed(_mode: String) -> void:
	if _state == GameState.PLAYING:
		_ui.apply_control_visibility()

func _on_car_selected(car_id: String) -> void:
	player.call("apply_car_config", car_id)
	if main_menu.visible:
		main_menu.call("refresh_stats")

func _on_shield_broken(pos: Vector2) -> void:
	_effects.spawn_explosion(pos, UIThemeHelper.COL_BLUE, 110.0, 0.45)

func _on_phase_changed(phase_name: String) -> void:
	if _state == GameState.PLAYING:
		hud.call("show_phase_toast", phase_name)

func _on_missile_collision_kill(pos: Vector2, color: Color, base_points: int) -> void:
	var pts: int = _score.record_combo_kill(base_points)
	var label_txt: String = "+%d x%d!" % [pts, _score.combo] if _score.combo > 1 else "+%d" % pts
	_effects.play_kill_feedback(pos, color, label_txt, UIThemeHelper.COL_GOLD, 74.0, 0.44, 24, _score.combo, 0.32, 25, 0.95, 0.08)
	coin_manager.call("spawn_kill_coins", pos, 3, false)

func _on_missile_destroyed(pos: Vector2, color: Color, cause: String, base_points: int) -> void:
	if cause == "obstacle":
		var pts: int = _score.record_combo_kill(base_points)
		_effects.play_kill_feedback(pos, color, "BAIT +%d" % pts, UIThemeHelper.COL_GREEN, 52.0, 0.36, 22, _score.combo, 0.24, 22, 1.0, 0.06)
		coin_manager.call("spawn_kill_coins", pos, 2, true)
		return
	_effects.spawn_explosion(pos, color, 52.0, 0.36)
	if cause == "emp":
		var pts: int = _score.record_flat_kill(base_points)
		_effects.spawn_floating_text(pos, "+%d" % pts, UIThemeHelper.COL_GOLD, 20)
		AudioManager.play("explosion", 1.25, -8.0)

func _on_settings_changed() -> void:
	if _state == GameState.PLAYING or _state == GameState.PAUSED:
		hud.call("set_score", _score.get_score(), maxi(SaveManager.high_score, _score.get_score()))
	if not SaveManager.sfx_enabled or SaveManager.sfx_volume <= 0.001:
		AudioManager.set_skid_active(false)

func _on_pickup_collected(pos: Vector2, _type: int, label_txt: String, color: Color, bonus: int) -> void:
	_score.add_bonus(bonus)
	_effects.play_pickup_feedback(pos, label_txt, color)

func _on_coin_collected(pos: Vector2, amount: int) -> void:
	var run_total: int = _score.add_coins(amount)
	SaveManager.add_coins(amount)
	hud.call("set_coins", run_total)
	_effects.play_coin_feedback(pos, amount)

func _on_player_died(cause: String) -> void:
	if _state != GameState.PLAYING:
		return
	_state = GameState.GAME_OVER
	game_director.call("stop")
	pickup_manager.call("stop")
	coin_manager.call("stop")
	_ui.hide_gameplay_inputs()
	_effects.play_death_feedback(player.global_position)
	var final_score: int = _score.get_score()
	var survival_time: float = float(game_director.get("survival_time"))
	var is_new_best: bool = SaveManager.record_run(final_score, survival_time, _score.kills, _score.max_combo)
	game_over.call("show_results", cause, final_score, SaveManager.high_score, survival_time, _score.kills, _score.max_combo, is_new_best, _score.run_coins, SaveManager.coins)
	_ui.set_panels(false, false, false, true, false, false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		_handle_back_or_pause(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.flush_coins()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		SaveManager.flush_coins()
		if _state == GameState.PLAYING:
			_pause_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_or_pause(true)

func _handle_back_or_pause(allow_menu_exit: bool) -> void:
	if _ui.close_active_modal():
		return
	elif _state == GameState.PLAYING:
		_pause_game()
	elif _state == GameState.PAUSED:
		_resume_game()
	elif allow_menu_exit and _state == GameState.GAME_OVER:
		_return_to_menu()
