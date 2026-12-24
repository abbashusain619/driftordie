extends RefCounted

const SaveCryptoScript = preload("res://scripts/services/save_crypto.gd")
const SecurityGuardScript = preload("res://scripts/services/security_guard.gd")
const SecurityConfigScript = preload("res://scripts/services/security_config.gd")


func run_all(runner: SceneTree) -> void:
	_test_save_crypto(runner)
	_test_save_manager_security(runner)
	_test_billing_hardening(runner)
	_test_ad_resume_timeout_reward(runner)
	_test_world_gameplay_fixes(runner)
	_cleanup_security_overrides()


func _cleanup_security_overrides() -> void:
	SecurityGuardScript._test_plugin_override = null
	SecurityGuardScript._test_public_key_override = ""
	SecurityGuardScript._test_force_mobile_release = false


func _test_save_crypto(runner: SceneTree) -> void:
	var key: PackedByteArray = SaveCryptoScript.derive_master_key("DEADBEEF01234567")
	runner.call("_assert", key.size() == 32, "SaveCrypto derives 32-byte master key")
	var sample: String = "[stats]\ncoins=1234\nhigh_score=5678\n"
	var blob1: PackedByteArray = SaveCryptoScript.seal(sample, key)
	var blob2: PackedByteArray = SaveCryptoScript.seal(sample, key)
	runner.call("_assert", blob1.size() >= 72 and blob1 != blob2, "SaveCrypto seals with fresh random IV each time")
	var ok_res: Dictionary = SaveCryptoScript.unseal(blob1, key)
	runner.call("_assert", bool(ok_res["ok"]) and str(ok_res["text"]) == sample, "SaveCrypto round-trip decrypts exact plaintext")

	var bad_ct: PackedByteArray = blob1.duplicate()
	bad_ct[28] = bad_ct[28] ^ 0xFF
	var bad_ct_res: Dictionary = SaveCryptoScript.unseal(bad_ct, key)
	runner.call("_assert", not bool(bad_ct_res["ok"]) and str(bad_ct_res["error"]) == "bad_hmac", "SaveCrypto rejects flipped ciphertext byte")

	var bad_tag: PackedByteArray = blob1.duplicate()
	bad_tag[bad_tag.size() - 1] = bad_tag[bad_tag.size() - 1] ^ 0x01
	var bad_tag_res: Dictionary = SaveCryptoScript.unseal(bad_tag, key)
	runner.call("_assert", not bool(bad_tag_res["ok"]) and str(bad_tag_res["error"]) == "bad_hmac", "SaveCrypto rejects flipped HMAC byte")

	var trunc: PackedByteArray = blob1.slice(0, 20)
	var trunc_res: Dictionary = SaveCryptoScript.unseal(trunc, key)
	runner.call("_assert", not bool(trunc_res["ok"]) and str(trunc_res["error"]) == "truncated", "SaveCrypto rejects truncated payload")


func _test_save_manager_security(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	var save_path: String = "user://save_data.dat"
	var tmp_path: String = "user://save_data.dat.tmp"
	var legacy_path: String = "user://save_data.cfg"

	# Tampered .dat resets safely and flags tamper_detected
	save_mgr.set("coins", 500)
	save_mgr.set("ads_removed", true)
	save_mgr.call("save_data")
	var raw_bytes: PackedByteArray = FileAccess.get_file_as_bytes(save_path)
	raw_bytes[raw_bytes.size() - 5] = raw_bytes[raw_bytes.size() - 5] ^ 0x55
	var f_bad: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	f_bad.store_buffer(raw_bytes)
	f_bad.close()
	save_mgr.call("load_data")
	runner.call("_assert", bool(save_mgr.get("tamper_detected")) and int(save_mgr.get("coins")) == 0 and not bool(save_mgr.get("ads_removed")), "SaveManager resets state and flags tamper_detected on corrupted .dat")

	# Legacy .cfg migration caps coins, drops ads_removed=true, converts to .dat, deletes .cfg
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	var legacy_cfg: ConfigFile = ConfigFile.new()
	legacy_cfg.set_value("stats", "coins", 999999)
	legacy_cfg.set_value("stats", "high_score", 420)
	legacy_cfg.set_value("shop", "ads_removed", true)
	legacy_cfg.set_value("garage", "unlocked_cars", PackedStringArray(["rally", "buggy"]))
	legacy_cfg.save(legacy_path)
	save_mgr.call("load_data")
	runner.call("_assert", int(save_mgr.get("coins")) == SecurityConfigScript.LEGACY_MIGRATION_MAX_COINS, "Legacy migration caps coins at LEGACY_MIGRATION_MAX_COINS")
	runner.call("_assert", not bool(save_mgr.get("ads_removed")), "Legacy migration does not blindly trust ads_removed=true")
	runner.call("_assert", int(save_mgr.get("high_score")) == 420 and bool(save_mgr.call("is_car_unlocked", "buggy")), "Legacy migration preserves legitimate score and unlocked cars")
	runner.call("_assert", FileAccess.file_exists(save_path) and not FileAccess.file_exists(legacy_path), "Legacy migration writes encrypted .dat and removes .cfg")

	# In-memory XOR tamper detection
	save_mgr.set("tamper_detected", false)
	save_mgr.set("coins", 300)
	save_mgr.set("_coins_xor", int(save_mgr.get("_coins_xor")) ^ 0x1234)
	var post_tamper_coins: int = int(save_mgr.get("coins"))
	runner.call("_assert", post_tamper_coins == 0 and bool(save_mgr.get("tamper_detected")), "SaveManager detects in-memory _coins_xor tampering and zeroes wallet")

	# Persisted purchase token deduplication survives reload
	save_mgr.set("tamper_detected", false)
	save_mgr.set("coins", 0)
	save_mgr.set("_processed_token_hashes", PackedStringArray())
	runner.call("_assert", bool(save_mgr.call("grant_purchased_coins", "tok_persist_1", 500)), "grant_purchased_coins grants first consumable token")
	runner.call("_assert", int(save_mgr.get("coins")) == 500, "grant_purchased_coins increases wallet by 500")
	save_mgr.set("_processed_token_hashes", PackedStringArray())
	save_mgr.call("load_data")
	runner.call("_assert", bool(save_mgr.call("has_processed_purchase_token", "tok_persist_1")), "Processed purchase token hash persists across reload")
	runner.call("_assert", not bool(save_mgr.call("grant_purchased_coins", "tok_persist_1", 500)) and int(save_mgr.get("coins")) == 500, "Duplicate token rejected after reload")

	# Shop ad cooldown and daily limit persist across reload
	save_mgr.set("_shop_ad_timestamps", PackedInt64Array())
	var base_ts: int = 1700000000
	var s0: Dictionary = save_mgr.call("get_shop_ad_status", base_ts) as Dictionary
	runner.call("_assert", bool(s0["allowed"]) and int(s0["used_today"]) == 0, "Shop ad initially allowed")
	save_mgr.call("record_shop_ad_reward", base_ts)
	var s1: Dictionary = save_mgr.call("get_shop_ad_status", base_ts + 30) as Dictionary
	runner.call("_assert", not bool(s1["allowed"]) and int(s1["cooldown_remaining"]) == 90, "Shop ad enforces 120s cooldown")
	var s2: Dictionary = save_mgr.call("get_shop_ad_status", base_ts + 120) as Dictionary
	runner.call("_assert", bool(s2["allowed"]), "Shop ad re-enables after cooldown expires")
	for i in range(1, SecurityConfigScript.SHOP_AD_DAILY_LIMIT):
		save_mgr.call("record_shop_ad_reward", base_ts + i * 200)
	save_mgr.set("_shop_ad_timestamps", PackedInt64Array())
	save_mgr.call("load_data")
	var s_cap: Dictionary = save_mgr.call("get_shop_ad_status", base_ts + 3000) as Dictionary
	runner.call("_assert", not bool(s_cap["allowed"]) and int(s_cap["used_today"]) == SecurityConfigScript.SHOP_AD_DAILY_LIMIT, "Shop ad enforces daily cap across reload")
	var s_next_day: Dictionary = save_mgr.call("get_shop_ad_status", base_ts + SecurityConfigScript.SHOP_AD_WINDOW_SEC + 5000) as Dictionary
	runner.call("_assert", bool(s_next_day["allowed"]) and int(s_next_day["used_today"]) == 0, "Shop ad resets after 24h window")


func _test_billing_hardening(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	var billing_mgr: Node = runner.root.get_node("BillingManager")
	var stub: StubSecurityPlugin = StubSecurityPlugin.new()
	var mock_client: StubBillingClient = StubBillingClient.new()

	save_mgr.set("coins", 0)
	save_mgr.set("ads_removed", false)
	save_mgr.set("_processed_token_hashes", PackedStringArray())
	billing_mgr.set("_client", mock_client)
	billing_mgr.set("_connected", true)
	(billing_mgr.get("_processed_tokens") as Dictionary).clear()
	(billing_mgr.get("_pending_consume_skus") as Dictionary).clear()
	(billing_mgr.get("_pending_ack_skus") as Dictionary).clear()
	(billing_mgr.get("_pending_ack_notify") as Dictionary).clear()
	(billing_mgr.get("_loaded_products") as Dictionary).clear()

	SecurityGuardScript._test_plugin_override = stub
	SecurityGuardScript._test_public_key_override = "FAKE_PUB_KEY"
	SecurityGuardScript._test_force_mobile_release = true

	# Integrity config pins Play App Signing cert and requires Play Store installer
	runner.call("_assert", SecurityConfigScript.EXPECTED_PLAY_CERT_SHA256 == "2E9019C97CD2F014E1175C8E4B582D02840AB348A7EEF40418BEF0A7EC73B2CB", "SecurityConfig pins expected Play App Signing SHA-256")
	runner.call("_assert", SecurityConfigScript.REQUIRE_PLAY_STORE_INSTALLER, "SecurityConfig requires Play Store installer on release builds")

	# Integrity failure blocks purchase, save_data, and World run start
	stub.integrity_ok = false
	runner.call("_assert", not bool(billing_mgr.call("purchase", "coins_500")), "Integrity failure blocks BillingManager.purchase()")
	save_mgr.set("tamper_detected", false)
	runner.call("_assert", not bool(save_mgr.call("save_data")) and bool(save_mgr.get("tamper_detected")), "Integrity failure blocks SaveManager.save_data() and flags tamper_detected")
	var blocked_world: Node2D = (load("res://scenes/world/world.tscn") as PackedScene).instantiate() as Node2D
	runner.root.add_child(blocked_world)
	blocked_world.call("_start_new_run")
	var blocker: Control = blocked_world.get("_integrity_overlay") as Control
	runner.call("_assert", bool(blocked_world.get("_integrity_blocked")) and blocker != null and blocker.visible and runner.paused, "Integrity failure blocks World run start with unofficial build overlay")
	runner.paused = false
	blocked_world.free()
	save_mgr.set("tamper_detected", false)
	stub.integrity_ok = true

	# Invalid RSA signature rejected before consume
	stub.sig_ok = false
	var bad_json: String = JSON.stringify({"packageName": "com.ashypanda.driftordie", "productId": "coins_500", "purchaseToken": "tok_bad_sig"})
	billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["coins_500"], "purchase_token": "tok_bad_sig", "purchase_state": 1, "is_acknowledged": false, "original_json": bad_json, "signature": "sig_bad"}],
	})
	runner.call("_assert", mock_client.consume_calls.is_empty(), "BillingManager rejects purchase when RSA signature fails")

	# Mismatched original_json rejected even if signature stub passes
	stub.sig_ok = true
	var mismatch_json: String = JSON.stringify({"packageName": "com.ashypanda.driftordie", "productId": "coins_1500", "purchaseToken": "tok_mismatch"})
	billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["coins_500"], "purchase_token": "tok_mismatch", "purchase_state": 1, "is_acknowledged": false, "original_json": mismatch_json, "signature": "sig_ok"}],
	})
	runner.call("_assert", mock_client.consume_calls.is_empty(), "BillingManager rejects purchase when original_json productId mismatches")

	# Valid signature + matching original_json accepted
	var valid_json: String = JSON.stringify({"packageName": "com.ashypanda.driftordie", "productId": "coins_500", "purchaseToken": "tok_valid_sig"})
	billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["coins_500"], "purchase_token": "tok_valid_sig", "purchase_state": 1, "is_acknowledged": false, "original_json": valid_json, "signature": "sig_ok"}],
	})
	runner.call("_assert", mock_client.consume_calls == ["tok_valid_sig"], "BillingManager consumes purchase when RSA signature and JSON match")
	billing_mgr.call("_on_consume_purchase_response", {"response_code": 0, "token": "tok_valid_sig", "debug_message": ""})
	runner.call("_assert", int(save_mgr.get("coins")) == 500, "BillingManager grants +500 coins after verified consume")

	# Unacknowledged remove_ads failed ack does NOT grant and allows retry
	var noads_json: String = JSON.stringify({"packageName": "com.ashypanda.driftordie", "productId": "remove_ads", "purchaseToken": "tok_ack_retry"})
	billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["remove_ads"], "purchase_token": "tok_ack_retry", "purchase_state": 1, "is_acknowledged": false, "original_json": noads_json, "signature": "sig_ok"}],
	})
	billing_mgr.call("_on_acknowledge_purchase_response", {"response_code": 2, "token": "tok_ack_retry", "debug_message": "Service unavailable"})
	runner.call("_assert", not bool(save_mgr.get("ads_removed")), "Failed acknowledge_purchase does not grant remove_ads")
	billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["remove_ads"], "purchase_token": "tok_ack_retry", "purchase_state": 1, "is_acknowledged": false, "original_json": noads_json, "signature": "sig_ok"}],
	})
	runner.call("_assert", mock_client.acknowledge_calls.size() == 2, "Failed acknowledge_purchase allows retry")
	billing_mgr.call("_on_acknowledge_purchase_response", {"response_code": 0, "token": "tok_ack_retry", "debug_message": ""})
	runner.call("_assert", bool(save_mgr.get("ads_removed")), "Successful retry acknowledge_purchase grants remove_ads")

	# Empty query_purchases_response revokes remove_ads
	billing_mgr.call("_on_query_purchases_response", {"response_code": 0, "purchases": []})
	runner.call("_assert", not bool(save_mgr.get("ads_removed")), "Empty live query_purchases_response revokes remove_ads")

	billing_mgr.set("_client", null)
	billing_mgr.set("_connected", false)
	(billing_mgr.get("_processed_tokens") as Dictionary).clear()
	(billing_mgr.get("_pending_consume_skus") as Dictionary).clear()
	(billing_mgr.get("_pending_ack_skus") as Dictionary).clear()
	(billing_mgr.get("_pending_ack_notify") as Dictionary).clear()
	mock_client.free()
	_cleanup_security_overrides()


func _test_ad_resume_timeout_reward(runner: SceneTree) -> void:
	var ad_mgr: Node = runner.root.get_node("AdManager")
	var events: Node = runner.root.get_node("GameEvents")
	var orig_adapter: Variant = ad_mgr.get("_native_adapter")
	var adapter: StubAdAdapter = StubAdAdapter.new()
	var granted: Array[String] = []
	var cb: Callable = func(rid: String) -> void: granted.append(rid)
	events.connect("ad_reward_granted", cb)

	ad_mgr.set("_native_adapter", adapter)
	ad_mgr.set("_is_showing", true)
	ad_mgr.set("_active_ad_type", "rewarded")
	ad_mgr.set("_active_reward_id", "revive")
	ad_mgr.set("_left_app_for_ad", true)
	ad_mgr.set("_resumed_msec", 1000)
	adapter._earned_reward_flag = true
	ad_mgr.call("_tick_timeouts", 1000 + 8000)
	runner.call("_assert", granted == ["revive"] and not adapter._earned_reward_flag, "AdManager resume timeout preserves earned reward instead of dropping it")

	events.disconnect("ad_reward_granted", cb)
	ad_mgr.set("_native_adapter", orig_adapter)
	ad_mgr.call("_reset_ad_state")


func _test_world_gameplay_fixes(runner: SceneTree) -> void:
	var ad_mgr: Node = runner.root.get_node("AdManager")
	var world: Node2D = (load("res://scenes/world/world.tscn") as PackedScene).instantiate() as Node2D
	runner.root.add_child(world)
	var bg_layer: CanvasLayer = world.get_node("BackgroundLayer") as CanvasLayer
	var ground_rect: ColorRect = world.get_node("BackgroundLayer/GroundRect") as ColorRect
	runner.call("_assert", bg_layer.follow_viewport_enabled, "BackgroundLayer keeps follow_viewport_enabled=true")
	runner.call("_assert", ground_rect.size.x > 1000.0 and ground_rect.size.y > 1000.0, "World sizes GroundRect with padding around camera")

	# Skipped rewarded ad cancels pending double_coins
	var revive: RefCounted = world.get("_revive") as RefCounted
	revive.call("start_run")
	runner.call("_assert", bool(revive.call("begin_double_coins", 20)), "RevivePolicy begins pending double coins")
	world.call("_on_ad_closed", "rewarded", false)
	runner.call("_assert", int(revive.get("pending_double_coins")) == 0, "World clears pending double_coins when rewarded ad closes without reward")

	# Revive EMP clears nearby missiles without awarding free points
	world.call("_start_new_run")
	var score_tracker: ScoreTracker = world.get("_score") as ScoreTracker
	var player: Node2D = world.get("player") as Node2D
	var missile_ps: PackedScene = load("res://scenes/missiles/missile.tscn") as PackedScene
	var m_revive: BaseMissile = missile_ps.instantiate() as BaseMissile
	m_revive.global_position = Vector2(120.0, 0.0)
	world.get("missiles_root").add_child(m_revive)
	var pre_score: int = score_tracker.get_score()
	var pre_kills: int = score_tracker.kills
	player.call("revive_in_place", false)
	runner.call("_assert", m_revive.is_destroyed, "Revive clears nearby missile")
	runner.call("_assert", score_tracker.get_score() == pre_score and score_tracker.kills == pre_kills, "Revive clear awards 0 free points or kills")

	# Normal EMP still awards points
	var m_emp: BaseMissile = missile_ps.instantiate() as BaseMissile
	m_emp.global_position = Vector2(80.0, 0.0)
	world.get("missiles_root").add_child(m_emp)
	m_emp.detonate_by_emp()
	runner.call("_assert", score_tracker.get_score() > pre_score and score_tracker.kills == pre_kills + 1, "Pickup EMP still awards flat score points and kill")

	ad_mgr.call("_reset_ad_state")
	runner.paused = false
	world.free()


class StubSecurityPlugin extends RefCounted:
	var integrity_ok: bool = true
	var sig_ok: bool = true

	func checkAppIntegrity(_expected_cert: String, _require_play: bool) -> bool:
		return integrity_ok

	func getDeviceStorageKeyHex() -> String:
		return "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF"

	func verifyPlayPurchaseSignature(_pub_key: String, _signed_data: String, _sig: String) -> bool:
		return sig_ok


class StubBillingClient extends Node:
	var consume_calls: Array[String] = []
	var acknowledge_calls: Array[String] = []

	func start_connection() -> void:
		pass

	func query_product_details(_skus: PackedStringArray, _type: int) -> void:
		pass

	func query_purchases(_type: int) -> void:
		pass

	func consume_purchase(token: String) -> void:
		consume_calls.append(token)

	func acknowledge_purchase(token: String) -> void:
		acknowledge_calls.append(token)

	func purchase(_sku: String, _opt: String = "") -> Dictionary:
		return {"response_code": 0, "debug_message": ""}


class StubAdAdapter extends RefCounted:
	var _earned_reward_flag: bool = false

	func is_rewarded_ready() -> bool:
		return true

	func is_interstitial_ready() -> bool:
		return true

	func ensure_preloaded() -> void:
		pass

	func consume_pending_earned_reward() -> bool:
		var earned: bool = _earned_reward_flag
		_earned_reward_flag = false
		return earned
