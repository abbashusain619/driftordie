extends RefCounted

const RESPONSE_OK: int = 0
const RESPONSE_USER_CANCELED: int = 1
const UNFETCHED_PRODUCT_NOT_FOUND: int = 3
const UNFETCHED_NO_ELIGIBLE_OFFER: int = 4


static func format_error(code: int, msg: String) -> String:
	if code == RESPONSE_USER_CANCELED:
		return "PURCHASE CANCELLED"
	if msg != "":
		return msg.to_upper().substr(0, 32)
	return "STORE ERROR (%d)" % code


static func format_missing_sku_error(sku_id: String, last_catalog_error: String, unfetched_codes: Dictionary) -> String:
	if last_catalog_error != "":
		return last_catalog_error
	if unfetched_codes.has(sku_id):
		var sc: int = int(unfetched_codes[sku_id])
		if sc == UNFETCHED_PRODUCT_NOT_FOUND:
			return "ITEM NOT SYNCED YET (3)"
		if sc == UNFETCHED_NO_ELIGIBLE_OFFER:
			return "NO OFFER IN REGION (4)"
		return "ITEM UNAVAILABLE (%d)" % sc
	return "ITEM NOT AVAILABLE YET"


static func format_store_status(
	live_ready: bool,
	mock_mode: bool,
	has_client: bool,
	loaded_count: int,
	in_flight: bool,
	queried: bool,
	last_error: String,
	unfetched_codes: Dictionary
) -> String:
	if live_ready:
		if loaded_count > 0:
			return "GOOGLE PLAY STORE"
		if in_flight or not queried:
			return "GOOGLE PLAY - LOADING ITEMS..."
		if last_error != "":
			return "PLAY STORE: " + last_error
		if not unfetched_codes.is_empty():
			return "PLAY ITEMS SYNCING - TRY SOON"
		return "GOOGLE PLAY STORE"
	if mock_mode:
		return "TEST STORE (DEBUG)"
	return "CONNECTING TO GOOGLE PLAY..." if has_client else "STORE OFFLINE - WATCH AD FOR COINS"


static func extract_product_id(purchase_dict: Dictionary) -> String:
	var ids_var: Variant = purchase_dict.get("product_ids", null)
	if ids_var is PackedStringArray:
		var psa: PackedStringArray = ids_var as PackedStringArray
		return psa[0] if not psa.is_empty() else ""
	if ids_var is Array:
		var arr: Array = ids_var as Array
		return str(arr[0]) if not arr.is_empty() else ""
	if ids_var is String:
		return ids_var as String
	return ""


static func apply_product_details_response(
	response: Dictionary,
	loaded_products: Dictionary,
	localized_prices: Dictionary,
	purchase_option_ids: Dictionary,
	unfetched_codes: Dictionary
) -> String:
	var code: int = int(response.get("response_code", -1))
	if code != RESPONSE_OK:
		return format_error(code, str(response.get("debug_message", "")))
	unfetched_codes.clear()
	var details_var: Variant = response.get("product_details", [])
	if details_var is Array:
		for item in details_var as Array:
			if item is Dictionary:
				_parse_product_entry(item as Dictionary, loaded_products, localized_prices, purchase_option_ids)
	var unfetched_var: Variant = response.get("unfetched_products", [])
	if unfetched_var is Array:
		for u in unfetched_var as Array:
			if u is Dictionary:
				var uid: String = str((u as Dictionary).get("product_id", ""))
				if uid != "":
					unfetched_codes[uid] = int((u as Dictionary).get("status_code", 0))
	return ""


static func _parse_product_entry(
	d: Dictionary,
	loaded_products: Dictionary,
	localized_prices: Dictionary,
	purchase_option_ids: Dictionary
) -> void:
	var pid: String = str(d.get("product_id", ""))
	if pid == "":
		return
	loaded_products[pid] = true
	var offers_var: Variant = d.get("one_time_purchase_offer_details_list", [])
	if not (offers_var is Array) or (offers_var as Array).is_empty():
		return
	var offers: Array = offers_var as Array
	var chosen: Dictionary = {}
	for entry in offers:
		if entry is Dictionary and (entry as Dictionary).get("offer_id", null) == null:
			chosen = entry as Dictionary
			break
	if chosen.is_empty() and offers[0] is Dictionary:
		chosen = offers[0] as Dictionary
	if chosen.is_empty():
		return
	var price_var: Variant = chosen.get("formatted_price", "")
	if price_var is String and (price_var as String) != "":
		localized_prices[pid] = price_var as String
	var opt_var: Variant = chosen.get("purchase_option_id", null)
	var tok_var: Variant = chosen.get("offer_token", null)
	if chosen.get("offer_id", null) == null and opt_var is String and (opt_var as String) != "" and tok_var is String and (tok_var as String) != "":
		purchase_option_ids[pid] = opt_var as String
