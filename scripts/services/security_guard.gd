class_name SecurityGuard
extends RefCounted

const SecurityConfig = preload("res://scripts/services/security_config.gd")
const PLUGIN_NAME: String = "DriftSecurity"

static var _test_plugin_override: Object = null
static var _test_public_key_override: String = ""
static var _test_force_mobile_release: bool = false
static var _warned_missing_pubkey: bool = false


static func _get_plugin() -> Object:
	if _test_plugin_override != null:
		return _test_plugin_override
	if Engine.has_singleton(PLUGIN_NAME):
		return Engine.get_singleton(PLUGIN_NAME)
	return null


static func is_android_release() -> bool:
	return _test_force_mobile_release or (OS.has_feature("android") and not OS.is_debug_build())


static func is_integrity_valid() -> bool:
	if not is_android_release():
		return true
	var plugin: Object = _get_plugin()
	if plugin == null:
		return false
	var require_store: bool = (
		SecurityConfig.REQUIRE_PLAY_STORE_INSTALLER
		or not SecurityConfig.EXPECTED_PLAY_CERT_SHA256.is_empty()
	)
	return bool(plugin.call("checkAppIntegrity", SecurityConfig.EXPECTED_PLAY_CERT_SHA256, require_store))


static func get_device_key_hex() -> String:
	var plugin: Object = _get_plugin()
	if plugin == null:
		return ""
	var val: Variant = plugin.call("getDeviceStorageKeyHex")
	return str(val) if typeof(val) == TYPE_STRING else ""


static func verify_purchase_signature(purchase_dict: Dictionary, expected_sku: String, expected_token: String) -> bool:
	if purchase_dict.has("package_name"):
		var pkg: String = str(purchase_dict.get("package_name", ""))
		if pkg != "" and pkg != SecurityConfig.PACKAGE_NAME:
			return false

	var original_json: String = str(purchase_dict.get("original_json", ""))
	var signature: String = str(purchase_dict.get("signature", ""))
	if original_json != "":
		if not _verify_original_json(original_json, expected_sku, expected_token):
			return false

	var pub_key: String = _test_public_key_override if _test_public_key_override != "" else SecurityConfig.PLAY_BILLING_PUBLIC_KEY_B64
	if pub_key != "":
		if original_json == "" or signature == "":
			return false
		var plugin: Object = _get_plugin()
		if plugin == null:
			return false
		return bool(plugin.call("verifyPlayPurchaseSignature", pub_key, original_json, signature))

	if OS.is_debug_build() and not _warned_missing_pubkey:
		_warned_missing_pubkey = true
		print("[SecurityGuard] PLAY_BILLING_PUBLIC_KEY_B64 is empty; skipping RSA check until configured.")
	return true


static func _verify_original_json(original_json: String, expected_sku: String, expected_token: String) -> bool:
	var parsed: Variant = JSON.parse_string(original_json)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	if str(d.get("purchaseToken", "")) != expected_token:
		return false
	if d.has("packageName") and str(d.get("packageName", "")) != SecurityConfig.PACKAGE_NAME:
		return false
	var single_pid: String = str(d.get("productId", ""))
	if single_pid == expected_sku:
		return true
	var pids_var: Variant = d.get("productIds", null)
	if pids_var is Array:
		for item in pids_var as Array:
			if str(item) == expected_sku:
				return true
	return false
