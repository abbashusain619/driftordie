extends Node

signal store_updated()
signal purchase_succeeded(sku_id: String, summary: String)
signal purchase_failed(sku_id: String, reason: String)

const BillingClientScript: GDScript = preload("res://addons/GodotGooglePlayBilling/BillingClient.gd")
const CatalogHelper = preload("res://scripts/services/billing_catalog_helper.gd")
const SecurityGuard = preload("res://scripts/services/security_guard.gd")
const RESPONSE_OK: int = 0
const RESPONSE_USER_CANCELED: int = 1
const RESPONSE_ITEM_ALREADY_OWNED: int = 7
const PURCHASE_STATE_PURCHASED: int = 1
const PURCHASE_STATE_PENDING: int = 2
const PRODUCT_TYPE_INAPP: int = 0

const PRODUCTS: Array[Dictionary] = [
	{"sku": "remove_ads", "title": "REMOVE ADS", "subtitle": "NO POP-UP ADS FOREVER", "fallback_price": "$2.99", "consumable": false, "coins": 0, "icon": "no_ads", "badge": "NO ADS"},
	{"sku": "coins_500", "title": "500 COINS", "subtitle": "STARTER STASH", "fallback_price": "$0.99", "consumable": true, "coins": 500, "icon": "bag", "badge": ""},
	{"sku": "coins_1500", "title": "1,500 COINS", "subtitle": "GARAGE PACK", "fallback_price": "$2.49", "consumable": true, "coins": 1500, "icon": "coins_pile", "badge": "POPULAR"},
	{"sku": "coins_4000", "title": "4,000 COINS", "subtitle": "PRO VAULT", "fallback_price": "$4.99", "consumable": true, "coins": 4000, "icon": "coins_vault", "badge": "BEST VALUE"},
]

var _client: Node = null
var _connected: bool = false
var _restore_requested: bool = false
var _localized_prices: Dictionary = {}
var _loaded_products: Dictionary = {}
var _processed_tokens: Dictionary = {}
var _pending_consume_skus: Dictionary = {}
var _pending_ack_skus: Dictionary = {}
var _pending_ack_notify: Dictionary = {}
var _purchase_option_ids: Dictionary = {}
var _unfetched_codes: Dictionary = {}
var _catalog_in_flight: bool = false
var _catalog_queried: bool = false
var _last_catalog_error: String = ""
var _pending_purchase_sku: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detect_billing_plugin()

func _detect_billing_plugin() -> void:
	if not Engine.has_singleton("GodotGooglePlayBilling"):
		_client = null
		return
	_client = BillingClientScript.new() as Node
	add_child(_client)
	_client.connect("connected", _on_connected)
	_client.connect("disconnected", _on_disconnected)
	_client.connect("connect_error", _on_connect_error)
	_client.connect("query_product_details_response", _on_query_product_details_response)
	_client.connect("query_purchases_response", _on_query_purchases_response)
	_client.connect("on_purchase_updated", _on_purchase_updated)
	_client.connect("consume_purchase_response", _on_consume_purchase_response)
	_client.connect("acknowledge_purchase_response", _on_acknowledge_purchase_response)
	_client.call("start_connection")

func is_mock_mode() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios"):
		return _client == null and OS.is_debug_build()
	return _client == null

func is_live_store_ready() -> bool:
	return _client != null and _connected

func get_products() -> Array[Dictionary]:
	return PRODUCTS

func get_product(sku_id: String) -> Dictionary:
	for prod in PRODUCTS:
		if str(prod["sku"]) == sku_id: return prod
	return {}

func get_display_price(sku_id: String) -> String:
	if _localized_prices.has(sku_id): return str(_localized_prices[sku_id])
	return str(get_product(sku_id).get("fallback_price", ""))

func refresh_catalog() -> void:
	if _client == null: return
	if not _connected: _client.call("start_connection"); return
	if _loaded_products.size() < PRODUCTS.size() and not _catalog_in_flight: _query_catalog()

func cancel_pending_purchase() -> void:
	_pending_purchase_sku = ""

func get_pending_purchase_sku() -> String:
	return _pending_purchase_sku

func get_store_status_text() -> String:
	return CatalogHelper.format_store_status(is_live_store_ready(), is_mock_mode(), _client != null, _loaded_products.size(), _catalog_in_flight, _catalog_queried, _last_catalog_error, _unfetched_codes)

func _query_catalog() -> void:
	if _client == null or not _connected: return
	_catalog_in_flight = true
	_last_catalog_error = ""
	var skus: PackedStringArray = PackedStringArray()
	for prod in PRODUCTS: skus.append(str(prod["sku"]))
	_client.call("query_product_details", skus, PRODUCT_TYPE_INAPP)

func _launch_purchase(sku_id: String) -> bool:
	var opt_id: String = str(_purchase_option_ids.get(sku_id, ""))
	var res: Variant = _client.call("purchase", sku_id, opt_id) if opt_id != "" else _client.call("purchase", sku_id)
	if res is Dictionary:
		var code: int = int((res as Dictionary).get("response_code", RESPONSE_OK))
		if code == RESPONSE_ITEM_ALREADY_OWNED: _client.call("query_purchases", PRODUCT_TYPE_INAPP); return false
		if code != RESPONSE_OK: purchase_failed.emit(sku_id, CatalogHelper.format_error(code, str((res as Dictionary).get("debug_message", "")))); return false
	return true

func purchase(sku_id: String) -> bool:
	if not SecurityGuard.is_integrity_valid():
		purchase_failed.emit(sku_id, "APP INTEGRITY CHECK FAILED"); return false
	var prod: Dictionary = get_product(sku_id)
	if prod.is_empty():
		purchase_failed.emit(sku_id, "UNKNOWN ITEM"); return false
	if sku_id == "remove_ads" and SaveManager.ads_removed:
		purchase_failed.emit(sku_id, "ALREADY OWNED"); return false
	if _client != null:
		if not _connected:
			_pending_purchase_sku = sku_id
			_client.call("start_connection")
			store_updated.emit()
			return false
		if not _loaded_products.has(sku_id):
			_pending_purchase_sku = sku_id
			if not _catalog_in_flight: _query_catalog()
			store_updated.emit()
			return false
		_pending_purchase_sku = ""
		return _launch_purchase(sku_id)
	if is_mock_mode():
		_grant_product(sku_id, "TEST "); return true
	purchase_failed.emit(sku_id, "GOOGLE PLAY BILLING NOT LINKED")
	return false

func restore_purchases() -> void:
	if _client != null:
		if _connected:
			_restore_requested = true
			_client.call("query_purchases", PRODUCT_TYPE_INAPP)
		else:
			_client.call("start_connection")
			purchase_failed.emit("", "CONNECTING TO PLAY...")
		return
	if is_mock_mode():
		purchase_succeeded.emit("", "NO ADS RESTORED" if SaveManager.ads_removed else "NOTHING TO RESTORE")
		store_updated.emit(); return
	purchase_failed.emit("", "GOOGLE PLAY BILLING NOT LINKED")

func _grant_product(sku_id: String, prefix: String = "", emit_signal: bool = true) -> void:
	var prod: Dictionary = get_product(sku_id)
	if prod.is_empty(): return
	if sku_id == "remove_ads":
		SaveManager.set_ads_removed(true)
		if emit_signal: purchase_succeeded.emit(sku_id, prefix + "ADS REMOVED")
	else:
		var gain: int = int(prod.get("coins", 0))
		if gain > 0:
			SaveManager.add_coins(gain, true)
			if emit_signal: purchase_succeeded.emit(sku_id, "%s+%d COINS" % [prefix, gain])
	store_updated.emit()

func _on_connected() -> void:
	_connected = true
	_query_catalog()
	if _client != null: _client.call("query_purchases", PRODUCT_TYPE_INAPP)
	store_updated.emit()

func _on_disconnected() -> void:
	_connected = false; store_updated.emit()

func _on_connect_error(code: int, msg: String) -> void:
	_connected = false; _catalog_in_flight = false
	if _pending_purchase_sku != "":
		var pending_sku: String = _pending_purchase_sku
		_pending_purchase_sku = ""
		purchase_failed.emit(pending_sku, CatalogHelper.format_error(code, msg))
	store_updated.emit()

func _on_query_product_details_response(response: Dictionary) -> void:
	_catalog_in_flight = false; _catalog_queried = true
	_last_catalog_error = CatalogHelper.apply_product_details_response(response, _loaded_products, _localized_prices, _purchase_option_ids, _unfetched_codes)
	if _pending_purchase_sku != "":
		var pending_sku: String = _pending_purchase_sku
		_pending_purchase_sku = ""
		if _loaded_products.has(pending_sku):
			_launch_purchase(pending_sku)
		else:
			purchase_failed.emit(pending_sku, CatalogHelper.format_missing_sku_error(pending_sku, _last_catalog_error, _unfetched_codes))
	store_updated.emit()

func _on_purchase_updated(response: Dictionary) -> void:
	_process_purchases_response(response, false)

func _on_query_purchases_response(response: Dictionary) -> void:
	var was_restore: bool = _restore_requested
	_restore_requested = false
	var code: int = int(response.get("response_code", -1))
	var purchases_var: Variant = response.get("purchases", [])
	var purchases: Array = purchases_var as Array if purchases_var is Array else []
	if code == RESPONSE_OK and _client != null:
		_reconcile_non_consumables(purchases)
	var handled_any: bool = _process_purchases_response(response, true, was_restore)
	if was_restore and code == RESPONSE_OK and not handled_any:
		purchase_succeeded.emit("", "NO ADS RESTORED" if SaveManager.ads_removed else "NOTHING TO RESTORE")
		store_updated.emit()

func _reconcile_non_consumables(purchases: Array) -> void:
	var owns_remove_ads: bool = false
	for item in purchases:
		if not (item is Dictionary): continue
		var p: Dictionary = item as Dictionary
		if int(p.get("purchase_state", 0)) != PURCHASE_STATE_PURCHASED: continue
		var sku: String = CatalogHelper.extract_product_id(p)
		var token: String = str(p.get("purchase_token", ""))
		if sku == "remove_ads" and token != "" and SecurityGuard.verify_purchase_signature(p, sku, token):
			owns_remove_ads = true
			break
	if not owns_remove_ads and SaveManager.ads_removed:
		SaveManager.set_ads_removed(false)
		store_updated.emit()

func _process_purchases_response(response: Dictionary, is_query: bool, emit_query_errors: bool = false) -> bool:
	var code: int = int(response.get("response_code", -1))
	if code != RESPONSE_OK:
		if code == RESPONSE_ITEM_ALREADY_OWNED and _client != null and not is_query:
			_client.call("query_purchases", PRODUCT_TYPE_INAPP)
		elif not is_query or emit_query_errors:
			purchase_failed.emit("", CatalogHelper.format_error(code, str(response.get("debug_message", ""))))
		return false
	var purchases_var: Variant = response.get("purchases", [])
	return _handle_purchases(purchases_var as Array, is_query) if purchases_var is Array else false

func _handle_purchases(purchases: Array, is_query: bool) -> bool:
	if not SecurityGuard.is_integrity_valid():
		if not is_query: purchase_failed.emit("", "APP INTEGRITY CHECK FAILED")
		return false
	var handled_any: bool = false
	for item in purchases:
		if not (item is Dictionary): continue
		var p: Dictionary = item as Dictionary
		var state: int = int(p.get("purchase_state", 0))
		if state == PURCHASE_STATE_PENDING:
			if not is_query: purchase_failed.emit("", "PAYMENT PENDING")
			continue
		if state != PURCHASE_STATE_PURCHASED: continue
		var token: String = str(p.get("purchase_token", ""))
		var sku: String = CatalogHelper.extract_product_id(p)
		if token == "" or sku == "" or _processed_tokens.has(token) or _pending_consume_skus.has(token) or _pending_ack_skus.has(token): continue
		if SaveManager.has_processed_purchase_token(token): continue
		var prod: Dictionary = get_product(sku)
		if prod.is_empty(): continue
		if not SecurityGuard.verify_purchase_signature(p, sku, token):
			if not is_query: purchase_failed.emit(sku, "PURCHASE VERIFICATION FAILED")
			continue
		if bool(prod.get("consumable", false)):
			_pending_consume_skus[token] = sku
			handled_any = true
			if _client != null: _client.call("consume_purchase", token)
		else:
			var already_owned: bool = (sku == "remove_ads" and SaveManager.ads_removed)
			var is_acked: bool = bool(p.get("is_acknowledged", false))
			if is_acked or _client == null:
				_processed_tokens[token] = true
				SaveManager.record_processed_purchase_token(token, false)
				_grant_product(sku, "", not (is_query and already_owned))
				handled_any = handled_any or not already_owned
			else:
				_pending_ack_skus[token] = sku
				_pending_ack_notify[token] = not (is_query and already_owned)
				handled_any = true
				_client.call("acknowledge_purchase", token)
	return handled_any

func _on_consume_purchase_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	var token: String = str(response.get("token", ""))
	if token == "" or _processed_tokens.has(token): return
	var sku: String = str(_pending_consume_skus.get(token, ""))
	_pending_consume_skus.erase(token)
	if code == RESPONSE_OK and sku != "":
		var gain: int = int(get_product(sku).get("coins", 0))
		if gain > 0 and SaveManager.grant_purchased_coins(token, gain):
			_processed_tokens[token] = true
			purchase_succeeded.emit(sku, "+%d COINS" % gain)
			store_updated.emit()
		else:
			purchase_failed.emit(sku, "SAVE FAILED - RETRYING")
	elif sku != "":
		purchase_failed.emit(sku, CatalogHelper.format_error(code, str(response.get("debug_message", ""))))

func _on_acknowledge_purchase_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	var token: String = str(response.get("token", ""))
	if token != "" and not _processed_tokens.has(token) and _pending_ack_skus.has(token):
		var sku: String = str(_pending_ack_skus[token])
		var should_notify: bool = bool(_pending_ack_notify.get(token, true))
		_pending_ack_skus.erase(token)
		_pending_ack_notify.erase(token)
		if code == RESPONSE_OK and sku != "":
			_processed_tokens[token] = true
			SaveManager.record_processed_purchase_token(token, false)
			_grant_product(sku, "", should_notify)
		elif sku != "":
			purchase_failed.emit(sku, CatalogHelper.format_error(code, str(response.get("debug_message", ""))))
	store_updated.emit()
