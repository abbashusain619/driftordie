extends RefCounted

const CONSENT_TIMEOUT_MSEC: int = 10000
const RETRY_COOLDOWN_MSEC: int = 8000

var _interstitial_unit_id: String = ""
var _rewarded_unit_id: String = ""
var _on_finished: Callable = Callable()
var _on_state_changed: Callable = Callable()

var _sdk_started: bool = false
var _sdk_ready: bool = false
var _consent_in_flight: bool = false
var _consent_checked: bool = false
var _consent_started_msec: int = 0
var _can_request_ads: bool = false
var _privacy_options_required: bool = false
var _loading_interstitial: bool = false
var _loading_rewarded: bool = false
var _earned_reward_flag: bool = false
var _last_interstitial_fail_msec: int = -999999
var _last_rewarded_fail_msec: int = -999999

var _interstitial_ad: InterstitialAd = null
var _rewarded_ad: RewardedAd = null


func start(interstitial_id: String, rewarded_id: String, on_finished: Callable, on_state_changed: Callable = Callable()) -> void:
	_interstitial_unit_id = interstitial_id
	_rewarded_unit_id = rewarded_id
	_on_finished = on_finished
	_on_state_changed = on_state_changed
	_request_consent_then_init()


func _notify_state_changed() -> void:
	if _on_state_changed.is_valid():
		_on_state_changed.call()

func _dbg(msg: String) -> void:
	if OS.is_debug_build():
		print("[AdMob] " + msg)


func _request_consent_then_init() -> void:
	if _consent_in_flight:
		return
	if Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform") and Engine.has_singleton("PoingGodotAdMobConsentInformation"):
		_consent_in_flight = true
		_consent_started_msec = Time.get_ticks_msec()
		var params: ConsentRequestParameters = ConsentRequestParameters.new()
		UserMessagingPlatform.consent_information.update(params, _on_consent_updated, _on_consent_error)
		return
	_consent_checked = true
	_can_request_ads = true
	_init_mobile_ads()


func _on_consent_updated() -> void:
	var info: ConsentInformation = UserMessagingPlatform.consent_information
	_privacy_options_required = info.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED
	if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_form_loaded, _on_consent_error)
		return
	_consent_in_flight = false
	_consent_checked = true
	_finalize_consent_status()


func _on_form_loaded(form: ConsentForm) -> void:
	form.show(_on_form_dismissed)


func _on_form_dismissed(err: FormError) -> void:
	if err != null: _dbg("Consent form dismissed with error [%d]: %s" % [err.error_code, err.message])
	_consent_in_flight = false
	_consent_checked = true
	_finalize_consent_status()

func _on_consent_error(err: FormError) -> void:
	if err != null: _dbg("Consent error [%d]: %s" % [err.error_code, err.message])
	_consent_in_flight = false
	_finalize_consent_status()

func _finalize_consent_status() -> void:
	if not Engine.has_singleton("PoingGodotAdMobConsentInformation"):
		_can_request_ads = true
		_init_mobile_ads()
		_notify_state_changed()
		return
	var info: ConsentInformation = UserMessagingPlatform.consent_information
	var status: int = info.get_consent_status()
	_privacy_options_required = info.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED
	_can_request_ads = (status != ConsentInformation.ConsentStatus.REQUIRED)
	_dbg("Consent finalized: status=%d can_request_ads=%s privacy_required=%s" % [status, str(_can_request_ads), str(_privacy_options_required)])
	if _can_request_ads:
		_init_mobile_ads()
		if _sdk_ready:
			_preload_interstitial()
			_preload_rewarded()
	_notify_state_changed()


func is_privacy_options_required() -> bool:
	return _privacy_options_required


func show_privacy_options(on_closed: Callable) -> void:
	if not Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform"):
		if on_closed.is_valid():
			on_closed.call()
		return
	UserMessagingPlatform.show_privacy_options_form(func(_err: FormError) -> void:
		_finalize_consent_status()
		if on_closed.is_valid():
			on_closed.call()
	)


func _init_mobile_ads() -> void:
	if _sdk_started:
		return
	_sdk_started = true
	MobileAds.set_request_configuration(RequestConfiguration.new())
	var listener: OnInitializationCompleteListener = OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_sdk_ready = true
		_dbg("MobileAds initialized.")
		if _can_request_ads:
			_preload_interstitial(true)
			_preload_rewarded(true)
	MobileAds.initialize(listener)

func ensure_preloaded() -> void:
	if _consent_in_flight and _consent_started_msec > 0 and Time.get_ticks_msec() - _consent_started_msec >= CONSENT_TIMEOUT_MSEC:
		_dbg("Consent update timed out; proceeding with current status.")
		_consent_in_flight = false
		_finalize_consent_status()
	if not _consent_checked and not _consent_in_flight:
		_request_consent_then_init()
	if not _can_request_ads or not _sdk_ready:
		return
	_preload_interstitial()
	_preload_rewarded()


func is_interstitial_ready() -> bool:
	return _interstitial_ad != null

func is_rewarded_ready() -> bool:
	return _rewarded_ad != null

func _preload_interstitial(force: bool = false) -> void:
	if not _can_request_ads or not _sdk_ready or _loading_interstitial or _interstitial_ad != null or _interstitial_unit_id.is_empty():
		return
	if not force and Time.get_ticks_msec() - _last_interstitial_fail_msec < RETRY_COOLDOWN_MSEC:
		return
	_loading_interstitial = true
	var loader: InterstitialAdLoader = InterstitialAdLoader.new()
	var cb: InterstitialAdLoadCallback = InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_loading_interstitial = false
		_interstitial_ad = ad
		_attach_interstitial_callbacks(ad)
		_dbg("Interstitial loaded.")
		_notify_state_changed()
	cb.on_ad_failed_to_load = func(err: LoadAdError) -> void:
		_loading_interstitial = false
		_last_interstitial_fail_msec = Time.get_ticks_msec()
		_dbg("Interstitial failed to load [%d]: %s" % [err.code, err.message] if err != null else "Interstitial failed to load.")
		_notify_state_changed()
	loader.load(_interstitial_unit_id, AdRequest.new(), cb)


func _attach_interstitial_callbacks(ad: InterstitialAd) -> void:
	var cbs: FullScreenContentCallback = FullScreenContentCallback.new()
	cbs.on_ad_dismissed_full_screen_content = func() -> void:
		_finish_interstitial()
	cbs.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		_finish_interstitial()
	ad.full_screen_content_callback = cbs


func _finish_interstitial() -> void:
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null
	if _on_finished.is_valid():
		_on_finished.call(false)
	_preload_interstitial(true)

func _preload_rewarded(force: bool = false) -> void:
	if not _can_request_ads or not _sdk_ready or _loading_rewarded or _rewarded_ad != null or _rewarded_unit_id.is_empty():
		return
	if not force and Time.get_ticks_msec() - _last_rewarded_fail_msec < RETRY_COOLDOWN_MSEC:
		return
	_loading_rewarded = true
	var loader: RewardedAdLoader = RewardedAdLoader.new()
	var cb: RewardedAdLoadCallback = RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_loading_rewarded = false
		_rewarded_ad = ad
		_attach_rewarded_callbacks(ad)
		_dbg("Rewarded loaded.")
		_notify_state_changed()
	cb.on_ad_failed_to_load = func(err: LoadAdError) -> void:
		_loading_rewarded = false
		_last_rewarded_fail_msec = Time.get_ticks_msec()
		_dbg("Rewarded failed to load [%d]: %s" % [err.code, err.message] if err != null else "Rewarded failed to load.")
		_notify_state_changed()
	loader.load(_rewarded_unit_id, AdRequest.new(), cb)


func _attach_rewarded_callbacks(ad: RewardedAd) -> void:
	var cbs: FullScreenContentCallback = FullScreenContentCallback.new()
	cbs.on_ad_dismissed_full_screen_content = func() -> void:
		_finish_rewarded()
	cbs.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		_earned_reward_flag = false
		_finish_rewarded()
	ad.full_screen_content_callback = cbs


func consume_pending_earned_reward() -> bool:
	var earned: bool = _earned_reward_flag
	_earned_reward_flag = false
	return earned


func _finish_rewarded() -> void:
	var earned: bool = _earned_reward_flag
	_earned_reward_flag = false
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null
	if _on_finished.is_valid():
		_on_finished.call(earned)
	_preload_rewarded(true)

func show_interstitial() -> bool:
	if _interstitial_ad == null:
		_preload_interstitial()
		return false
	_interstitial_ad.show()
	return true

func show_rewarded() -> bool:
	if _rewarded_ad == null:
		_preload_rewarded()
		return false
	_earned_reward_flag = false
	var listener: OnUserEarnedRewardListener = OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void:
		_earned_reward_flag = true
	_rewarded_ad.show(listener)
	return true
