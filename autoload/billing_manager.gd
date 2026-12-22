extends Node

signal store_updated()
signal purchase_succeeded(sku_id: String, summary: String)
signal purchase_failed(sku_id: String, reason: String)

const BillingClientScript: GDScript = preload("res://addons/GodotGooglePlayBilling/BillingClient.gd")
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
	return _client == null and (OS.is_debug_build() or not OS.has_feature("mobile"))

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

func _query_catalog() -> void:
	if _client == null or not _connected: return
	var skus: PackedStringArray = PackedStringArray()
	for prod in PRODUCTS: skus.append(str(prod["sku"]))
	_client.call("query_product_details", skus, PRODUCT_TYPE_INAPP)

func purchase(sku_id: String) -> bool:
	var prod: Dictionary = get_product(sku_id)
	if prod.is_empty():
		purchase_failed.emit(sku_id, "UNKNOWN ITEM"); return false
	if sku_id == "remove_ads" and SaveManager.ads_removed:
		purchase_failed.emit(sku_id, "ALREADY OWNED"); return false
	if _client != null:
		if not _connected:
			_client.call("start_connection")
			purchase_failed.emit(sku_id, "CONNECTING TO PLAY..."); return false
		if not _loaded_products.has(sku_id):
			_query_catalog()
			purchase_failed.emit(sku_id, "LOADING STORE ITEM..."); return false
		var res: Variant = _client.call("purchase", sku_id)
		if res is Dictionary:
			var code: int = int((res as Dictionary).get("response_code", RESPONSE_OK))
			if code != RESPONSE_OK:
				purchase_failed.emit(sku_id, _format_error(code, str((res as Dictionary).get("debug_message", ""))))
				return false
		return true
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

func _format_error(code: int, msg: String) -> String:
	if code == RESPONSE_USER_CANCELED: return "PURCHASE CANCELLED"
	if msg != "": return msg.to_upper().substr(0, 32)
	return "STORE ERROR (%d)" % code

func _on_connected() -> void:
	_connected = true
	_query_catalog()
	if _client != null: _client.call("query_purchases", PRODUCT_TYPE_INAPP)
	store_updated.emit()

func _on_disconnected() -> void:
	_connected = false; store_updated.emit()

func _on_connect_error(_code: int, _msg: String) -> void:
	_connected = false; store_updated.emit()

func _on_query_product_details_response(response: Dictionary) -> void:
	if int(response.get("response_code", -1)) == RESPONSE_OK:
		var details: Array = response.get("product_details", [])
		for item in details:
			if not (item is Dictionary): continue
			var d: Dictionary = item as Dictionary
			var pid: String = str(d.get("product_id", ""))
			if pid == "": continue
			_loaded_products[pid] = true
			var offers_var: Variant = d.get("one_time_purchase_offer_details_list", [])
			if offers_var is Array and not (offers_var as Array).is_empty():
				var first_offer: Variant = (offers_var as Array)[0]
				if first_offer is Dictionary:
					var price: String = str((first_offer as Dictionary).get("formatted_price", ""))
					if price != "": _localized_prices[pid] = price
	store_updated.emit()

func _on_purchase_updated(response: Dictionary) -> void:
	_process_purchases_response(response, false)

func _on_query_purchases_response(response: Dictionary) -> void:
	var was_restore: bool = _restore_requested
	_restore_requested = false
	var granted_any: bool = _process_purchases_response(response, true)
	if was_restore and int(response.get("response_code", -1)) == RESPONSE_OK and not granted_any:
		purchase_succeeded.emit("", "NO ADS RESTORED" if SaveManager.ads_removed else "NOTHING TO RESTORE")
		store_updated.emit()

func _process_purchases_response(response: Dictionary, is_query: bool) -> bool:
	var code: int = int(response.get("response_code", -1))
	if code != RESPONSE_OK:
		if code == RESPONSE_ITEM_ALREADY_OWNED and _client != null and not is_query:
			_restore_requested = true; _client.call("query_purchases", PRODUCT_TYPE_INAPP)
		elif not is_query or _restore_requested:
			purchase_failed.emit("", _format_error(code, str(response.get("debug_message", ""))))
		return false
	var purchases: Array = response.get("purchases", [])
	return _handle_purchases(purchases, is_query)

func _handle_purchases(purchases: Array, is_query: bool) -> bool:
	var granted_any: bool = false
	for item in purchases:
		if not (item is Dictionary): continue
		var p: Dictionary = item as Dictionary
		var state: int = int(p.get("purchase_state", 0))
		if state == PURCHASE_STATE_PENDING:
			if not is_query: purchase_failed.emit("", "PAYMENT PENDING")
			continue
		if state != PURCHASE_STATE_PURCHASED: continue
		var token: String = str(p.get("purchase_token", ""))
		var sku: String = _extract_product_id(p)
		if token == "" or sku == "" or _processed_tokens.has(token) or _pending_consume_skus.has(token): continue
		var prod: Dictionary = get_product(sku)
		if prod.is_empty(): continue
		if bool(prod.get("consumable", false)):
			_pending_consume_skus[token] = sku
			if _client != null: _client.call("consume_purchase", token)
		else:
			_processed_tokens[token] = true
			if not bool(p.get("is_acknowledged", false)) and _client != null:
				_client.call("acknowledge_purchase", token)
			var already_owned: bool = (sku == "remove_ads" and SaveManager.ads_removed)
			_grant_product(sku, "", not (is_query and already_owned))
			granted_any = granted_any or not already_owned
	return granted_any

func _extract_product_id(purchase_dict: Dictionary) -> String:
	var ids_var: Variant = purchase_dict.get("product_ids", [])
	if ids_var is Array and not (ids_var as Array).is_empty(): return str((ids_var as Array)[0])
	return ""

func _on_consume_purchase_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	var token: String = str(response.get("token", ""))
	if token == "" or _processed_tokens.has(token): return
	var sku: String = str(_pending_consume_skus.get(token, ""))
	_pending_consume_skus.erase(token)
	if code == RESPONSE_OK and sku != "":
		_processed_tokens[token] = true
		_grant_product(sku)
	elif sku != "":
		purchase_failed.emit(sku, _format_error(code, str(response.get("debug_message", ""))))

func _on_acknowledge_purchase_response(_response: Dictionary) -> void:
	store_updated.emit()
