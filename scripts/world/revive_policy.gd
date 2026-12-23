extends RefCounted

const MIN_SURVIVAL_TIME: float = 10.0
const COIN_COSTS: Array[int] = [50, 100, 200]
const MAX_COIN_REVIVES: int = 3
const HEAD_START_SHIELD_COST: int = 35

var run_id: int = 0
var ad_revived_this_run: bool = false
var coin_revives_used: int = 0
var total_revives_used: int = 0
var double_coins_claimed: bool = false
var pending_double_run_id: int = -1
var pending_double_coins: int = 0


func start_run() -> void:
	run_id += 1
	ad_revived_this_run = false
	coin_revives_used = 0
	total_revives_used = 0
	double_coins_claimed = false
	pending_double_run_id = -1
	pending_double_coins = 0


func get_next_coin_cost() -> int:
	var cap: int = mini(MAX_COIN_REVIVES, COIN_COSTS.size())
	if coin_revives_used >= 0 and coin_revives_used < cap:
		return COIN_COSTS[coin_revives_used]
	return 0


func can_ad_revive(ad_ready: bool) -> bool:
	return not ad_revived_this_run and ad_ready


func can_coin_revive(wallet_coins: int) -> bool:
	var cost: int = get_next_coin_cost()
	return cost > 0 and wallet_coins >= cost


func should_open_prompt(survival_time: float, ad_ready: bool, wallet_coins: int) -> bool:
	return survival_time >= MIN_SURVIVAL_TIME and (can_ad_revive(ad_ready) or can_coin_revive(wallet_coins))


func build_prompt_state(ad_ready: bool, wallet_coins: int) -> Dictionary:
	return {
		"can_ad": can_ad_revive(ad_ready),
		"coin_cost": get_next_coin_cost(),
		"can_afford_coin": can_coin_revive(wallet_coins),
		"wallet_coins": wallet_coins,
	}


func record_ad_revive() -> void:
	ad_revived_this_run = true
	total_revives_used += 1


func try_spend_coin_revive() -> bool:
	var cost: int = get_next_coin_cost()
	if cost <= 0 or not SaveManager.spend_coins(cost, true):
		return false
	coin_revives_used += 1
	total_revives_used += 1
	return true


func begin_double_coins(run_coins: int) -> bool:
	if double_coins_claimed or run_coins <= 0:
		return false
	pending_double_run_id = run_id
	pending_double_coins = run_coins
	return true


func cancel_pending_double_coins() -> void:
	pending_double_coins = 0


func claim_double_coins() -> Dictionary:
	if pending_double_coins <= 0:
		return {"granted": false, "bonus": 0, "is_current_run": false}
	if pending_double_run_id == run_id and double_coins_claimed:
		pending_double_coins = 0
		return {"granted": false, "bonus": 0, "is_current_run": true}
	var bonus: int = pending_double_coins
	pending_double_coins = 0
	var is_current: bool = pending_double_run_id == run_id
	if is_current:
		double_coins_claimed = true
	return {"granted": true, "bonus": bonus, "is_current_run": is_current}


static func car_starts_shielded(car_id: String = "") -> bool:
	var cid: String = SaveManager.selected_car if car_id == "" else car_id
	return bool(CarCatalog.get_car(cid).get("starts_with_shield", false))


static func sync_head_start_shield() -> bool:
	if car_starts_shielded() or SaveManager.coins < HEAD_START_SHIELD_COST:
		SaveManager.head_start_shield_armed = false
	return SaveManager.head_start_shield_armed


static func toggle_head_start_shield() -> Dictionary:
	if car_starts_shielded():
		SaveManager.head_start_shield_armed = false
		return {"changed": false, "armed": false, "denied": false}
	if SaveManager.head_start_shield_armed:
		SaveManager.head_start_shield_armed = false
		return {"changed": true, "armed": false, "denied": false}
	if SaveManager.coins < HEAD_START_SHIELD_COST:
		return {"changed": false, "armed": false, "denied": true}
	SaveManager.head_start_shield_armed = true
	return {"changed": true, "armed": true, "denied": false}


static func apply_head_start_shield(player: Node2D) -> bool:
	if car_starts_shielded():
		return false
	if not SaveManager.head_start_shield_armed:
		return false
	if SaveManager.coins < HEAD_START_SHIELD_COST or not SaveManager.spend_coins(HEAD_START_SHIELD_COST, true):
		SaveManager.head_start_shield_armed = false
		return false
	if player != null and player.has_method("grant_shield"):
		player.call("grant_shield")
	if SaveManager.coins < HEAD_START_SHIELD_COST:
		SaveManager.head_start_shield_armed = false
	return true
