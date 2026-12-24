extends Node2D
enum GameState { MENU, PLAYING, PAUSED, REVIVING, GAME_OVER }
const RevivePolicy = preload("res://scripts/world/revive_policy.gd")
const RunReceipt = preload("res://scripts/world/run_receipt.gd")
const SecurityGuard = preload("res://scripts/services/security_guard.gd")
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
@onready var shop_panel: Control = $UILayer/ShopPanel
@onready var revive_prompt: Control = $UILayer/RevivePrompt
var _state: GameState = GameState.MENU
var _grid_material: ShaderMaterial = null
var _score: ScoreTracker = ScoreTracker.new()
var _effects: EffectsSpawner = null
var _ui: UIRouter = null
var _combat: CombatFeedback = null
var _revive: RevivePolicy = RevivePolicy.new()
var _receipt: RefCounted = RunReceipt.new()
var _pending_death_cause: String = ""
var _pending_survival_time: float = 0.0
var _integrity_blocked: bool = false
var _integrity_overlay: Control = null
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	_grid_material = ground_rect.material as ShaderMaterial
	_effects = EffectsSpawner.new(effects_under_layer, effects_over_layer)
	_combat = CombatFeedback.new(_score, _effects, coin_manager, hud)
	_ui = UIRouter.new(hud, main_menu, pause_menu, game_over, settings_panel, garage_panel, shop_panel, revive_prompt, touch_steer_overlay, analog_stick, offscreen_indicators)
	player.effects_under_layer = effects_under_layer
	player.obstacle_manager = obstacle_manager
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
	_apply_arena_theme(SaveManager.selected_arena)
	_return_to_menu()
	_sync_ground_quad()
	if not SecurityGuard.is_integrity_valid():
		_enforce_integrity_block()
func _exit_tree() -> void:
	if _combat != null:
		_combat.dispose()
func _connect_signals() -> void:
	GameEvents.player_died.connect(_on_player_died)
	GameEvents.car_selected.connect(_on_car_selected)
	GameEvents.arena_selected.connect(_on_arena_selected)
	GameEvents.phase_changed.connect(_on_phase_changed)
	GameEvents.control_mode_changed.connect(_on_control_mode_changed)
	GameEvents.settings_changed.connect(_on_settings_changed)
	GameEvents.ad_reward_granted.connect(_on_ad_reward_granted)
	GameEvents.ad_closed.connect(_on_ad_closed)
	GameEvents.ad_availability_changed.connect(_on_ad_availability_changed)
	main_menu.play_pressed.connect(_start_new_run)
	main_menu.arena_preview_requested.connect(_apply_arena_theme)
	hud.pause_pressed.connect(_pause_game)
	pause_menu.resume_pressed.connect(_resume_game)
	pause_menu.restart_pressed.connect(_start_new_run)
	pause_menu.main_menu_pressed.connect(_return_to_menu)
	game_over.retry_pressed.connect(_start_new_run)
	game_over.double_coins_pressed.connect(_on_double_coins_pressed)
	game_over.main_menu_pressed.connect(_return_to_menu)
	revive_prompt.revive_requested.connect(_on_revive_requested)
	revive_prompt.coin_revive_requested.connect(_on_coin_revive_requested)
	revive_prompt.declined.connect(_finalize_game_over)
func _process(_delta: float) -> void:
	_sync_ground_quad()
func _sync_ground_quad() -> void:
	if _grid_material == null or ground_rect == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var ct: Transform2D = vp.get_canvas_transform()
	var zoom_val: float = maxf(ct.get_scale().x, 0.01)
	var cam_center: Vector2 = ct.affine_inverse() * (vp_size * 0.5)
	var pad: Vector2 = Vector2(640.0, 640.0)
	var world_size: Vector2 = (vp_size / zoom_val) + pad * 2.0
	ground_rect.position = cam_center - world_size * 0.5
	ground_rect.size = world_size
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
	if _integrity_blocked or not SecurityGuard.is_integrity_valid():
		_enforce_integrity_block()
		return
	get_tree().paused = false
	_state = GameState.PLAYING
	_revive.start_run()
	AdManager.notify_run_started()
	_score.reset()
	_effects.clear_all()
	_apply_arena_theme(SaveManager.selected_arena)
	obstacle_manager.call("reset", randi())
	_receipt.start_run(SaveManager.selected_car)
	player.call("apply_car_config", SaveManager.selected_car)
	player.call("reset_for_run", Vector2.ZERO, -PI * 0.5)
	if RevivePolicy.apply_head_start_shield(player):
		_receipt.add_pre_powerup(RunReceipt.POWERUP_HEAD_START_SHIELD)
		AudioManager.play("pickup")
	pickup_manager.call("reset_for_run")
	coin_manager.call("reset_for_run")
	game_director.call("reset_for_run")
	_combat.is_active = true
	hud.call("set_score", 0, SaveManager.high_score)
	hud.call("set_coins", 0)
	hud.call("set_combo", 1, 0.0)
	hud.call("set_survival_time", 0.0)
	hud.call("set_status", bool(player.get("has_shield")), 0.0)
	game_over.call("set_waiting_for_ad", false)
	_ui.enter_playing(true)
func _return_to_menu() -> void:
	SaveManager.flush_coins()
	get_tree().paused = false
	_state = GameState.MENU
	_combat.is_active = false
	game_director.call("stop")
	game_director.set("survival_time", 0.0)
	game_director.call("clear_missiles")
	pickup_manager.call("stop")
	pickup_manager.call("clear_all")
	coin_manager.call("stop")
	coin_manager.call("clear_all")
	_effects.clear_all()
	_apply_arena_theme(SaveManager.selected_arena)
	obstacle_manager.call("reset", 1337)
	player.call("start_attract_demo")
	main_menu.call("reset_arena_preview")
	_ui.enter_menu()

func _pause_game() -> void:
	if _state != GameState.PLAYING: return
	SaveManager.flush_coins()
	_state = GameState.PAUSED; get_tree().paused = true; _ui.enter_pause()
func _resume_game() -> void:
	if _state != GameState.PAUSED: return
	_state = GameState.PLAYING; get_tree().paused = false; _ui.enter_playing(false)
func _on_control_mode_changed(_mode: String) -> void:
	if _state == GameState.PLAYING: _ui.apply_control_visibility()
func _on_car_selected(car_id: String) -> void:
	player.call("apply_car_config", car_id)
	RevivePolicy.sync_head_start_shield()
	if main_menu.visible: main_menu.call("refresh_stats")
	if game_over.visible: game_over.call("refresh_wallet", SaveManager.coins)
func _on_arena_selected(arena_id: String) -> void:
	_apply_arena_theme(arena_id)
	if main_menu.visible: main_menu.call("refresh_stats")
func _apply_arena_theme(arena_id: String) -> void:
	var cfg: Dictionary = ArenaCatalog.get_arena(arena_id)
	if _grid_material != null:
		_grid_material.set_shader_parameter("arena_mode", int(cfg["shader_mode"]))
	player.call("apply_arena_theme", str(cfg["id"]))
	obstacle_manager.call("refresh_theme", str(cfg["id"]))
func _on_phase_changed(phase_name: String) -> void:
	if _state == GameState.PLAYING: hud.call("show_phase_toast", phase_name)
func _on_settings_changed() -> void:
	if _state == GameState.PLAYING or _state == GameState.PAUSED: hud.call("set_score", _score.get_score(), maxi(SaveManager.high_score, _score.get_score()))
	if not SaveManager.sfx_enabled or SaveManager.sfx_volume <= 0.001: AudioManager.set_skid_active(false)
func _on_player_died(cause: String) -> void:
	if _state != GameState.PLAYING: return
	_combat.is_active = false; game_director.call("stop"); pickup_manager.call("stop"); coin_manager.call("stop")
	_effects.play_death_feedback(player.global_position)
	_pending_death_cause = cause
	_pending_survival_time = float(game_director.get("survival_time"))
	var ad_ready: bool = AdManager.is_rewarded_ready()
	if _revive.should_open_prompt(_pending_survival_time, ad_ready, SaveManager.coins):
		_state = GameState.REVIVING
		get_tree().paused = true
		_ui.enter_revive(cause, _revive.build_prompt_state(ad_ready, SaveManager.coins))
		return
	_finalize_game_over()
func _on_revive_requested() -> void:
	if _state != GameState.REVIVING or not _revive.can_ad_revive(AdManager.is_rewarded_ready()): return
	revive_prompt.call("set_waiting_for_ad", true)
	if not AdManager.show_rewarded("revive"): _finalize_game_over()
func _on_coin_revive_requested() -> void:
	if _state != GameState.REVIVING: return
	if not _revive.try_spend_coin_revive():
		AudioManager.play("denied"); _finalize_game_over(); return
	AudioManager.vibrate(35); _execute_revive()
func _execute_revive() -> void:
	_state = GameState.PLAYING; get_tree().paused = false
	player.call("revive_in_place", _pending_death_cause == "OBSTACLE")
	game_director.call("resume"); pickup_manager.call("resume"); coin_manager.call("resume")
	_combat.is_active = true
	hud.call("set_status", bool(player.get("has_shield")), float(player.get("boost_timer")))
	_ui.enter_playing(false)
func _on_double_coins_pressed() -> void:
	if AdManager.is_ad_showing(): return
	if _state == GameState.GAME_OVER and _revive.begin_double_coins(_score.run_coins):
		game_over.call("set_waiting_for_ad", true)
		if not AdManager.show_rewarded("double_coins"):
			_revive.cancel_pending_double_coins(); game_over.call("set_waiting_for_ad", false); AudioManager.play("denied")
func _on_ad_reward_granted(reward_id: String) -> void:
	if reward_id == "revive" and _state == GameState.REVIVING:
		_revive.record_ad_revive(); _execute_revive()
	elif reward_id == "double_coins":
		var res: Dictionary = _revive.claim_double_coins()
		if not bool(res["granted"]): return
		SaveManager.add_coins(int(res["bonus"]), true)
		AudioManager.play("purchase"); AudioManager.vibrate(35)
		if bool(res["is_current_run"]) and _state == GameState.GAME_OVER:
			game_over.call("mark_double_coins_claimed", _score.run_coins * 2, SaveManager.coins)
func _on_ad_closed(ad_type: String, rewarded: bool) -> void:
	if ad_type == "rewarded" and not rewarded:
		_revive.cancel_pending_double_coins()
	if _state == GameState.GAME_OVER: game_over.call("set_waiting_for_ad", false)
	if ad_type == "rewarded" and not rewarded and _state == GameState.REVIVING: _finalize_game_over()
func _on_ad_availability_changed() -> void:
	if _state == GameState.GAME_OVER and not _revive.double_coins_claimed and not AdManager.is_ad_showing():
		game_over.call("set_double_coins_available", _score.run_coins, AdManager.is_rewarded_ready())
func _finalize_game_over() -> void:
	get_tree().paused = true
	_state = GameState.GAME_OVER
	var final_score: int = _score.get_score()
	var is_clean: bool = _receipt.is_clean_run(_revive.total_revives_used)
	var run_res: Dictionary = SaveManager.record_run_detailed(final_score, _pending_survival_time, _score.kills, _score.max_combo, _receipt.car_id, is_clean)
	var car_res: Dictionary = run_res.get("car_record", {}) as Dictionary
	var receipt_data: Dictionary = _receipt.build_payload(str(car_res.get("time_best_tag", "")))
	game_over.call("show_results", _pending_death_cause, final_score, SaveManager.high_score, _pending_survival_time, _score.kills, _score.max_combo, bool(run_res.get("is_new_best", false)), _score.run_coins, SaveManager.coins, _revive.total_revives_used, receipt_data)
	game_over.call("set_double_coins_available", _score.run_coins, not _revive.double_coins_claimed and AdManager.is_rewarded_ready())
	game_over.call("set_waiting_for_ad", false)
	_ui.enter_game_over()
	if AdManager.maybe_show_interstitial(_pending_survival_time):
		game_over.call("set_waiting_for_ad", true)
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		_handle_back_or_pause(false)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.flush_coins()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		SaveManager.flush_coins()
		if _state == GameState.PLAYING and not AdManager.is_ad_showing():
			_pause_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_or_pause(true)
func _handle_back_or_pause(allow_menu_exit: bool) -> void:
	if AdManager.is_ad_showing() or _ui.close_active_modal():
		return
	if _state == GameState.REVIVING: _finalize_game_over()
	elif _state == GameState.PLAYING: _pause_game()
	elif _state == GameState.PAUSED: _resume_game()
	elif allow_menu_exit and _state == GameState.GAME_OVER: _return_to_menu()
func _enforce_integrity_block() -> void:
	_integrity_blocked = true
	_combat.is_active = false
	game_director.call("stop")
	pickup_manager.call("stop")
	coin_manager.call("stop")
	player.is_active = false
	player.is_attract_mode = false
	AudioManager.set_skid_active(false)
	_ui.hide_gameplay_inputs()
	get_tree().paused = true
	if _integrity_overlay != null:
		_integrity_overlay.visible = true
		return
	var overlay: Control = Control.new()
	overlay.name = "IntegrityBlocker"
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.106, 0.078, 0.071, 0.94)
	overlay.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(390.0, 0.0)
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel(UIThemeHelper.COL_RED, 0.98, 0, 3))
	center.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var title: Label = Label.new()
	title.text = "UNOFFICIAL BUILD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label(title, 26, UIThemeHelper.COL_RED, 3)
	box.add_child(title)
	var msg: Label = Label.new()
	msg.text = "PLEASE INSTALL DRIFT OR DIE\nFROM GOOGLE PLAY"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIThemeHelper.style_label(msg, 14, UIThemeHelper.COL_CREAM, 1)
	box.add_child(msg)
	$UILayer.add_child(overlay)
	_integrity_overlay = overlay
