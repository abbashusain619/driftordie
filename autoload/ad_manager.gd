extends Node

const MOCK_OVERLAY_PATH: String = "res://scripts/ui/mock_ad_overlay.gd"

# Toggle to false ONLY when exporting a real release build with your own live AdMob unit IDs.
const USE_TEST_AD_UNITS: bool = true

# Official Google AdMob test unit IDs (safe for development; never tap live ads yourself!)
const ANDROID_APP_TEST_ID: String = "ca-app-pub-3940256099942544~3347511713"
const ANDROID_INTERSTITIAL_TEST_ID: String = "ca-app-pub-3940256099942544/1033173712"
const ANDROID_REWARDED_TEST_ID: String = "ca-app-pub-3940256099942544/5224354917"
const IOS_INTERSTITIAL_TEST_ID: String = "ca-app-pub-3940256099942544/4411468910"
const IOS_REWARDED_TEST_ID: String = "ca-app-pub-3940256099942544/1712485313"

# Live AdMob IDs (only used when USE_TEST_AD_UNITS = false AND in release builds):
const ANDROID_APP_LIVE_ID: String = "ca-app-pub-2928622971101469~6358053305"
const ANDROID_INTERSTITIAL_LIVE_ID: String = "ca-app-pub-2928622971101469/7518082577"
const ANDROID_REWARDED_LIVE_ID: String = "ca-app-pub-2928622971101469/4438466976"
const IOS_INTERSTITIAL_LIVE_ID: String = ""
const IOS_REWARDED_LIVE_ID: String = ""

const INTERSTITIAL_EVERY_N_RUNS: int = 4
const INTERSTITIAL_COOLDOWN_SEC: float = 90.0
const MIN_RUN_TIME_FOR_INTERSTITIAL: float = 15.0
const NATIVE_RESUME_TIMEOUT_MSEC: int = 8000
const NATIVE_OPEN_TIMEOUT_MSEC: int = 15000
const PRELOAD_RETRY_POLL_MSEC: int = 8000

var _mock_overlay: CanvasLayer = null
var _native_adapter: RefCounted = null
var _is_showing: bool = false
var _privacy_form_open: bool = false
var _active_ad_type: String = ""
var _active_reward_id: String = ""
var _runs_since_interstitial: int = 0
var _rewarded_watched_this_run: bool = false
var _last_ad_sec: float = -999.0
var _ad_started_msec: int = 0
var _left_app_for_ad: bool = false
var _resumed_msec: int = 0
var _last_preload_poll_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build() and USE_TEST_AD_UNITS:
		push_warning("AdManager: USE_TEST_AD_UNITS is true in a release build; switch to false before Production launch.")
	_detect_native_plugin()
	if _can_use_mock() and ResourceLoader.exists(MOCK_OVERLAY_PATH):
		var mock_script: GDScript = load(MOCK_OVERLAY_PATH) as GDScript
		if mock_script != null:
			_mock_overlay = mock_script.new() as CanvasLayer
			_mock_overlay.connect("completed", _on_ad_finished)
			add_child(_mock_overlay)


func _notification(what: int) -> void:
	if not _is_showing or _native_adapter == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_left_app_for_ad = true
		_resumed_msec = 0
	elif what == NOTIFICATION_APPLICATION_RESUMED and _left_app_for_ad:
		_resumed_msec = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	_tick_timeouts(Time.get_ticks_msec())


func _tick_timeouts(now_msec: int) -> void:
	if _native_adapter == null:
		return
	if _is_showing:
		if _resumed_msec > 0 and now_msec - _resumed_msec >= NATIVE_RESUME_TIMEOUT_MSEC:
			var pending_reward: bool = (_active_ad_type == "rewarded" and _native_adapter != null and bool(_native_adapter.call("consume_pending_earned_reward")))
			_on_ad_finished(pending_reward)
		elif not _left_app_for_ad and _ad_started_msec > 0 and now_msec - _ad_started_msec >= NATIVE_OPEN_TIMEOUT_MSEC:
			_on_ad_finished(false)
	elif not _is_native_rewarded_ready() and now_msec - _last_preload_poll_msec >= PRELOAD_RETRY_POLL_MSEC:
		_last_preload_poll_msec = now_msec
		ensure_preloaded()


func _detect_native_plugin() -> void:
	if not Engine.has_singleton("PoingGodotAdMob"):
		_native_adapter = null
		return
	var adapter_script: GDScript = load("res://scripts/services/poing_admob_adapter.gd") as GDScript
	if adapter_script == null:
		_native_adapter = null
		return
	_native_adapter = adapter_script.new() as RefCounted
	_native_adapter.call("start", get_interstitial_unit_id(), get_rewarded_unit_id(), _on_ad_finished, _on_native_state_changed)


func _on_native_state_changed() -> void:
	GameEvents.ad_availability_changed.emit()


func ensure_preloaded() -> void:
	if _native_adapter != null:
		_native_adapter.call("ensure_preloaded")


func _can_use_mock() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios"):
		return _native_adapter == null and OS.is_debug_build()
	return _native_adapter == null


func is_using_test_ads() -> bool:
	return USE_TEST_AD_UNITS or OS.is_debug_build()


func get_interstitial_unit_id() -> String:
	var is_ios: bool = OS.has_feature("ios")
	if USE_TEST_AD_UNITS or OS.is_debug_build():
		return IOS_INTERSTITIAL_TEST_ID if is_ios else ANDROID_INTERSTITIAL_TEST_ID
	return IOS_INTERSTITIAL_LIVE_ID if is_ios else ANDROID_INTERSTITIAL_LIVE_ID


func get_rewarded_unit_id() -> String:
	var is_ios: bool = OS.has_feature("ios")
	if USE_TEST_AD_UNITS or OS.is_debug_build():
		return IOS_REWARDED_TEST_ID if is_ios else ANDROID_REWARDED_TEST_ID
	return IOS_REWARDED_LIVE_ID if is_ios else ANDROID_REWARDED_LIVE_ID


func notify_run_started() -> void:
	_rewarded_watched_this_run = false
	ensure_preloaded()


func is_ad_showing() -> bool:
	return _is_showing or _privacy_form_open


func is_rewarded_ready() -> bool:
	if is_ad_showing():
		return false
	if _native_adapter != null:
		return _is_native_rewarded_ready()
	return _can_use_mock() and _mock_overlay != null


func is_interstitial_ready() -> bool:
	if is_ad_showing():
		return false
	if _native_adapter != null:
		return _is_native_interstitial_ready()
	return _can_use_mock() and _mock_overlay != null


func is_privacy_options_required() -> bool:
	return _native_adapter != null and bool(_native_adapter.call("is_privacy_options_required"))


func show_privacy_options() -> void:
	if _native_adapter == null or _is_showing or _privacy_form_open:
		return
	_privacy_form_open = true
	AudioManager.set_ad_muted(true)
	_native_adapter.call("show_privacy_options", func() -> void:
		_privacy_form_open = false
		AudioManager.set_ad_muted(false)
		GameEvents.settings_changed.emit()
	)


func show_rewarded(reward_id: String) -> bool:
	if not is_rewarded_ready():
		return false
	_is_showing = true
	_active_ad_type = "rewarded"
	_active_reward_id = reward_id
	_ad_started_msec = Time.get_ticks_msec()
	_left_app_for_ad = false
	_resumed_msec = 0
	AudioManager.set_ad_muted(true)
	if _native_adapter != null:
		if _show_native_ad("rewarded"):
			return true
		_reset_ad_state()
		AudioManager.set_ad_muted(false)
		return false
	var label_txt: String = "SECOND CHANCE REVIVE" if reward_id == "revive" else ("+50 FREE COINS" if reward_id == "shop_coins" else "2X RUN COINS")
	_mock_overlay.call("show_mock", "rewarded", label_txt, 2.0)
	return true


func maybe_show_interstitial(survival_time: float) -> bool:
	if SaveManager.ads_removed:
		return false
	_runs_since_interstitial += 1
	if survival_time < MIN_RUN_TIME_FOR_INTERSTITIAL:
		return false
	if _rewarded_watched_this_run:
		return false
	if _runs_since_interstitial < INTERSTITIAL_EVERY_N_RUNS:
		return false
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if now_sec - _last_ad_sec < INTERSTITIAL_COOLDOWN_SEC:
		return false
	if not is_interstitial_ready():
		return false

	_runs_since_interstitial = 0
	_is_showing = true
	_active_ad_type = "interstitial"
	_active_reward_id = ""
	_ad_started_msec = Time.get_ticks_msec()
	_left_app_for_ad = false
	_resumed_msec = 0
	AudioManager.set_ad_muted(true)
	if _native_adapter != null:
		if _show_native_ad("interstitial"):
			return true
		_reset_ad_state()
		AudioManager.set_ad_muted(false)
		return false
	_mock_overlay.call("show_mock", "interstitial", "", 2.0)
	return true


func _reset_ad_state() -> void:
	_is_showing = false
	_active_ad_type = ""
	_active_reward_id = ""
	_ad_started_msec = 0
	_left_app_for_ad = false
	_resumed_msec = 0


func _on_ad_finished(rewarded: bool) -> void:
	if not _is_showing:
		return
	var ad_type: String = _active_ad_type
	var reward_id: String = _active_reward_id
	_reset_ad_state()
	_last_ad_sec = float(Time.get_ticks_msec()) * 0.001
	AudioManager.set_ad_muted(false)
	if ad_type == "rewarded" and rewarded:
		_rewarded_watched_this_run = true
		GameEvents.ad_reward_granted.emit(reward_id)
	GameEvents.ad_closed.emit(ad_type, rewarded)


func _is_native_rewarded_ready() -> bool:
	return _native_adapter != null and bool(_native_adapter.call("is_rewarded_ready"))


func _is_native_interstitial_ready() -> bool:
	return _native_adapter != null and bool(_native_adapter.call("is_interstitial_ready"))


func _show_native_ad(ad_type: String) -> bool:
	if _native_adapter == null:
		return false
	if ad_type == "rewarded":
		return bool(_native_adapter.call("show_rewarded"))
	return bool(_native_adapter.call("show_interstitial"))
