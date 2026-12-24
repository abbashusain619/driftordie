extends SceneTree

var _passed: int = 0
var _failed: int = 0
var _ran: bool = false
var _save_mgr: Node = null
var _audio_mgr: Node = null
var _ad_mgr: Node = null
var _billing_mgr: Node = null
var _events: Node = null


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_save_mgr = root.get_node("SaveManager")
	_audio_mgr = root.get_node("AudioManager")
	_ad_mgr = root.get_node("AdManager")
	_billing_mgr = root.get_node("BillingManager")
	_events = root.get_node("GameEvents")
	_run_all()
	return false


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", msg)


func _run_all() -> void:
	print("Running DriftOrDie headless test suite...")
	var save_path: String = "user://save_data.dat"
	var tmp_path: String = "user://save_data.dat.tmp"
	var legacy_path: String = "user://save_data.cfg"
	var legacy_tmp_path: String = "user://save_data.cfg.tmp"
	var backup_exists: bool = FileAccess.file_exists(save_path)
	var backup_bytes: PackedByteArray = FileAccess.get_file_as_bytes(save_path) if backup_exists else PackedByteArray()
	var legacy_exists: bool = FileAccess.file_exists(legacy_path)
	var legacy_bytes: PackedByteArray = FileAccess.get_file_as_bytes(legacy_path) if legacy_exists else PackedByteArray()
	_reset_save_state(save_path, tmp_path)
	_reset_save_state(legacy_path, legacy_tmp_path)
	_test_score_tracker()
	_test_catalog_and_sprites()
	_test_save_manager()
	_test_missile_mini_and_dead_player()
	_test_pickup_ignores_inactive_player()
	_test_visual_effects()
	_test_audio_manager_lazy_warmup()
	_test_ad_manager_gating()
	_test_billing_and_shop()
	_test_world_integration()
	var playtest_suite: RefCounted = (load("res://tests/test_playtest_improvements.gd") as GDScript).new() as RefCounted
	playtest_suite.call("run_all", self)
	var balance_suite: RefCounted = (load("res://tests/test_missile_balance.gd") as GDScript).new() as RefCounted
	balance_suite.call("run_all", self)
	var receipt_suite: RefCounted = (load("res://tests/test_run_receipt.gd") as GDScript).new() as RefCounted
	receipt_suite.call("run_all", self)
	var security_suite: RefCounted = (load("res://tests/test_security_and_hardening.gd") as GDScript).new() as RefCounted
	security_suite.call("run_all", self)
	_restore_save_file(legacy_path, legacy_tmp_path, legacy_exists, legacy_bytes)
	_restore_save_file(save_path, tmp_path, backup_exists, backup_bytes)
	_stop_audio_players()
	print("Tests finished: %d passed, %d failed." % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _reset_save_state(save_path: String, tmp_path: String) -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	_save_mgr.set("high_score", 0)
	_save_mgr.set("best_time", 0.0)
	_save_mgr.set("total_kills", 0)
	_save_mgr.set("best_combo", 1)
	_save_mgr.set("coins", 0)
	_save_mgr.set("total_coins_earned", 0)
	_save_mgr.set("selected_car", CarCatalog.DEFAULT_CAR_ID)
	_save_mgr.set("unlocked_cars", PackedStringArray([CarCatalog.DEFAULT_CAR_ID]))
	_save_mgr.set("selected_arena", ArenaCatalog.DEFAULT_ARENA_ID)
	_save_mgr.set("unlocked_arenas", PackedStringArray([ArenaCatalog.DEFAULT_ARENA_ID]))
	_save_mgr.set("ads_removed", false)
	_save_mgr.set("sfx_volume", 0.85)
	_save_mgr.set("head_start_shield_armed", false)
	_save_mgr.set("tamper_detected", false)
	_save_mgr.set("_processed_token_hashes", PackedStringArray())
	_save_mgr.set("_shop_ad_timestamps", PackedInt64Array())
	_save_mgr.call("clear_car_records")
	_save_mgr.set("_coins_dirty", false)
	_save_mgr.set("_settings_dirty", false)


func _restore_save_file(save_path: String, tmp_path: String, backup_exists: bool, backup_bytes: PackedByteArray) -> void:
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if backup_exists:
		var f: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(backup_bytes)
			f.close()
	elif FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	_save_mgr.call("load_data")


func _stop_audio_players() -> void:
	var players: Array = _audio_mgr.get("_players") as Array
	for p in players:
		if p is AudioStreamPlayer:
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null
	var skid: AudioStreamPlayer = _audio_mgr.get("_skid_player") as AudioStreamPlayer
	if skid != null:
		skid.stop()
		skid.stream = null
	(_audio_mgr.get("_clips") as Dictionary).clear()


func _test_score_tracker() -> void:
	var st: ScoreTracker = ScoreTracker.new()
	var t0: Dictionary = st.tick(1.0, false)
	_assert(st.get_score() == 10 and bool(t0["score_changed"]), "ScoreTracker normal survival tick == 10")
	st.tick(1.0, true)
	_assert(st.get_score() == 30, "ScoreTracker boost 2x survival tick == 30")
	var k1: int = st.record_combo_kill(100)
	_assert(k1 == 200 and st.combo == 2 and st.kills == 1, "ScoreTracker first combo kill x2")
	for _i in 12:
		st.record_combo_kill(10)
	_assert(st.combo == ScoreTracker.MAX_COMBO and st.max_combo == ScoreTracker.MAX_COMBO, "ScoreTracker MAX_COMBO cap == 8")
	st.tick(ScoreTracker.COMBO_WINDOW + 0.1, false)
	_assert(st.combo == 1, "ScoreTracker combo expires back to 1")
	var before: int = st.get_score()
	st.record_flat_kill(50)
	_assert(st.get_score() == before + 50, "ScoreTracker flat kill adds base points")
	_assert(st.add_coins(7) == 7, "ScoreTracker add_coins returns run total")
	st.reset()
	_assert(st.get_score() == 0 and st.kills == 0 and st.run_coins == 0 and st.combo == 1, "ScoreTracker reset clears state")


func _test_catalog_and_sprites() -> void:
	var ids: PackedStringArray = CarCatalog.get_all_ids()
	_assert(ids.size() == 10, "CarCatalog has 10 cars")
	var expected_prices: Array[int] = [0, 200, 475, 950, 1600, 2500, 4000, 6000, 9000, 12000]
	for i in ids.size():
		var p: int = int(CarCatalog.get_car(ids[i])["price"])
		_assert(p == expected_prices[i], "CarCatalog %s price == %d (got %d)" % [ids[i], expected_prices[i], p])
	_assert(bool(CarCatalog.get_car("hyper")["starts_with_shield"]), "CarCatalog hyper starts with shield")
	for cid in ids:
		var tex: ImageTexture = CarSprites.get_sprite(cid)
		_assert(tex != null and tex.get_width() == 32 and tex.get_height() == 18, "CarSprite %s is 32x18" % cid)
	for v in ObstacleSprites.VARIANT_COUNT:
		for arena_id in ArenaCatalog.get_all_ids():
			var obs_tex: ImageTexture = ObstacleSprites.get_sprite(v, arena_id)
			_assert(obs_tex != null and obs_tex.get_width() > 0, "ObstacleSprite %d (%s) valid" % [v, arena_id])
		var s1: Shape2D = ObstacleSprites.get_collision_shape(v)
		var s2: Shape2D = ObstacleSprites.get_collision_shape(v)
		_assert(s1 != null and s1 == s2, "ObstacleSprites shape %d is cached singleton" % v)
	var arena_ids: PackedStringArray = ArenaCatalog.get_all_ids()
	_assert(arena_ids.size() == 3, "ArenaCatalog has 3 arenas")
	_assert(not ArenaCatalog.is_valid_id("space"), "ArenaCatalog removed space arena")
	_assert(int(ArenaCatalog.get_arena("desert")["price"]) == 0 and int(ArenaCatalog.get_arena("tarmac")["price"]) == 250 and int(ArenaCatalog.get_arena("ice")["price"]) == 500, "ArenaCatalog prices are 0 / 250 / 500")
	_assert(ArenaCatalog.get_next_id("desert") == "tarmac" and ArenaCatalog.get_next_id("tarmac") == "ice" and ArenaCatalog.get_next_id("ice") == "desert", "ArenaCatalog cycles desert -> tarmac -> ice -> desert")
	_assert(ArenaCatalog.get_prev_id("desert") == "ice" and ArenaCatalog.get_prev_id("ice") == "tarmac" and ArenaCatalog.get_prev_id("tarmac") == "desert", "ArenaCatalog cycles backwards desert -> ice -> tarmac -> desert")
	for icon_kind in ["plus", "bag", "no_ads", "coins_pile", "coins_vault", "watch_ad"]:
		var icon_tex: ImageTexture = ShopSprites.get_icon(icon_kind)
		_assert(icon_tex != null and icon_tex.get_width() > 0, "ShopSprites icon %s valid" % icon_kind)
	_assert(PixelSprites.get_missile_sprite(Color.RED) != null, "PixelSprites missile sprite valid")
	for t in 3:
		_assert(PixelSprites.get_pickup_sprite(t) != null, "PixelSprites pickup %d valid" % t)
	for f in 4:
		_assert(PixelSprites.get_coin_frame(f) != null, "PixelSprites coin frame %d valid" % f)


func _test_save_manager() -> void:
	_save_mgr.call("add_coins", 250, false)
	_save_mgr.call("flush_coins")
	_assert(FileAccess.file_exists("user://save_data.dat"), "SaveManager wrote user://save_data.dat")
	_assert(not FileAccess.file_exists("user://save_data.dat.tmp"), "SaveManager cleaned up .tmp after atomic rename")
	_assert(not bool(_save_mgr.call("buy_car", "formula")), "SaveManager rejects unaffordable car")
	_assert(bool(_save_mgr.call("buy_car", "buggy")), "SaveManager buys affordable car")
	_assert(int(_save_mgr.get("coins")) == 50, "SaveManager deducted buggy price (250-200=50)")
	_save_mgr.call("record_run", 500, 30.0, 4, 3)
	_assert(not bool(_save_mgr.call("set_selected_arena", "space")), "SaveManager rejects removed space arena")
	_assert(not bool(_save_mgr.call("set_selected_arena", "tarmac")), "SaveManager rejects selecting locked tarmac arena")
	_assert(not bool(_save_mgr.call("buy_arena", "tarmac")), "SaveManager rejects unaffordable tarmac arena")
	_save_mgr.call("add_coins", 250, true)
	_assert(bool(_save_mgr.call("buy_arena", "tarmac")), "SaveManager buys affordable tarmac arena")
	_assert(int(_save_mgr.get("coins")) == 50, "SaveManager deducted tarmac price (300-250=50)")
	_assert(bool(_save_mgr.call("is_arena_unlocked", "tarmac")) and str(_save_mgr.get("selected_arena")) == "tarmac", "SaveManager unlocks and equips bought arena")
	_save_mgr.call("set_sfx_volume", 0.45, false)
	_save_mgr.call("flush_pending")
	_save_mgr.set("coins", 0)
	_save_mgr.set("selected_arena", "desert")
	_save_mgr.set("unlocked_arenas", PackedStringArray(["desert"]))
	_save_mgr.set("sfx_volume", 1.0)
	_save_mgr.call("load_data")
	_assert(int(_save_mgr.get("coins")) == 50, "SaveManager reload preserves coins")
	_assert(bool(_save_mgr.call("is_arena_unlocked", "tarmac")) and str(_save_mgr.get("selected_arena")) == "tarmac", "SaveManager reload preserves unlocked_arenas and selected_arena")
	_assert(is_equal_approx(float(_save_mgr.get("sfx_volume")), 0.45), "SaveManager deferred volume flush persists")
	_assert(bool(_save_mgr.call("is_car_unlocked", "buggy")), "SaveManager reload preserves unlocked car")
	_save_mgr.call("reset_stats")
	_assert(int(_save_mgr.get("high_score")) == 0 and int(_save_mgr.get("coins")) == 50 and bool(_save_mgr.call("is_car_unlocked", "buggy")) and bool(_save_mgr.call("is_arena_unlocked", "tarmac")), "SaveManager reset_stats preserves coins, cars, and arenas")


func _test_missile_mini_and_dead_player() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var mini_ps: PackedScene = load("res://scenes/missiles/missile_mini.tscn") as PackedScene
	var mini: Area2D = mini_ps.instantiate() as Area2D
	mini.position = Vector2.ZERO
	mini.rotation = 0.0
	holder.add_child(mini)
	mini.set("target", null)
	mini.call("_physics_process", 0.5)
	_assert(mini.position.x > 247.5 and mini.position.x < 252.5, "MissileMini moves ~250px in 0.5s (500 px/s), got %.2f" % mini.position.x)
	var player_ps: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	var fake_dead: CharacterBody2D = player_ps.instantiate() as CharacterBody2D
	holder.add_child(fake_dead)
	fake_dead.set("is_active", false)
	fake_dead.global_position = Vector2(500.0, 500.0)
	mini.set("target", fake_dead)
	var rot_before: float = mini.rotation
	mini.call("_physics_process", 0.1)
	_assert(is_equal_approx(mini.rotation, rot_before), "BaseMissile does not home onto inactive player")
	mini.call("_on_body_entered", fake_dead)
	_assert(not bool(mini.get("is_destroyed")), "BaseMissile ignores collision with inactive player")
	mini.rotation = 1.2
	_assert(not is_equal_approx(float(mini.get("_last_drawn_rot")), mini.global_rotation), "BaseMissile detects rotation mismatch before redraw")
	holder.free()


func _test_pickup_ignores_inactive_player() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var pkp_ps: PackedScene = load("res://scenes/world/pickup.tscn") as PackedScene
	var pkp: Area2D = pkp_ps.instantiate() as Area2D
	holder.add_child(pkp)
	var player_ps: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	var fake_dead: CharacterBody2D = player_ps.instantiate() as CharacterBody2D
	holder.add_child(fake_dead)
	fake_dead.set("is_active", false)
	var emitted: Array[bool] = [false]
	var cb: Callable = func(_pos: Vector2, _t: int, _lbl: String, _c: Color, _b: int) -> void: emitted[0] = true
	_events.connect("pickup_collected", cb)
	pkp.call("_on_body_entered", fake_dead)
	_events.disconnect("pickup_collected", cb)
	_assert(not emitted[0] and not bool(pkp.get("_collected")), "Pickup ignores inactive player body")
	holder.free()


func _test_visual_effects() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var custom_col: Color = Color(0.478, 0.231, 0.118, 0.62)
	var trail: Line2D = (load("res://scripts/effects/drift_trail.gd") as GDScript).new() as Line2D
	trail.call("setup", custom_col)
	holder.add_child(trail)
	_assert(trail.default_color.is_equal_approx(custom_col), "DriftTrail keeps custom boost color after _ready")
	var ft: Node2D = (load("res://scenes/effects/floating_text.tscn") as PackedScene).instantiate() as Node2D
	holder.add_child(ft)
	_assert(not bool(ft.get("_animated")), "FloatingText does not auto-animate in _ready")
	ft.call("setup", "+100", Color.YELLOW, 20)
	_assert(bool(ft.get("_animated")), "FloatingText animates on setup")
	var boom: Node2D = (load("res://scenes/effects/explosion.tscn") as PackedScene).instantiate() as Node2D
	var sparks: CPUParticles2D = boom.get_node("Sparks") as CPUParticles2D
	holder.add_child(boom)
	_assert(not sparks.emitting, "Explosion does not emit prematurely before setup")
	boom.call("setup", UIThemeHelper.COL_BLUE, 110.0, 0.45, true)
	_assert(bool(boom.get("process_mode") == Node.PROCESS_MODE_ALWAYS), "Explosion run_while_paused sets PROCESS_MODE_ALWAYS")
	_assert(is_equal_approx(float(boom.get("_max_radius")), 110.0), "Explosion preserves custom radius")
	_assert((boom.get("_tint_color") as Color).is_equal_approx(UIThemeHelper.COL_BLUE), "Explosion preserves tint color")
	holder.free()


func _test_audio_manager_lazy_warmup() -> void:
	var am_script: GDScript = load("res://autoload/audio_manager.gd") as GDScript
	var am: Node = am_script.new()
	var t0: int = Time.get_ticks_usec()
	root.add_child(am)
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_assert(elapsed_ms < 20.0, "AudioManager _ready < 20ms (got %.2f ms)" % elapsed_ms)
	_assert((am.get("_clips") as Dictionary).is_empty(), "AudioManager starts with empty lazy _clips cache")
	am.call("play", "ui_click")
	_assert((am.get("_clips") as Dictionary).has("ui_click"), "AudioManager play() synthesizes ui_click on demand")
	for _i in 12:
		am.call("_process", 0.016)
	_assert((am.get("_clips") as Dictionary).size() == 11, "AudioManager warmup populates all 11 clips")
	var skid: AudioStreamPlayer = am.get("_skid_player") as AudioStreamPlayer
	_assert(skid != null and skid.stream != null, "AudioManager warmup populates skid loop stream")
	_assert(not am.is_processing(), "AudioManager disables _process after warmup finishes")
	for p in (am.get("_players") as Array):
		if p is AudioStreamPlayer:
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null
	var am_skid: AudioStreamPlayer = am.get("_skid_player") as AudioStreamPlayer
	if am_skid != null:
		am_skid.stop()
		am_skid.stream = null
	(am.get("_clips") as Dictionary).clear()
	am.free()


func _test_ad_manager_gating() -> void:
	_assert(not _ad_mgr.has_method("get_app_id"), "AdManager dead get_app_id() removed")
	_assert(not bool(_ad_mgr.call("is_privacy_options_required")), "AdManager privacy options not required on desktop")
	_ad_mgr.set("_runs_since_interstitial", 0)
	_ad_mgr.set("_last_ad_sec", -999.0)
	_ad_mgr.set("_rewarded_watched_this_run", false)
	_assert(not bool(_ad_mgr.call("maybe_show_interstitial", 5.0)), "AdManager skips short run interstitial")
	_assert(not bool(_ad_mgr.call("maybe_show_interstitial", 20.0)), "AdManager skips run 2")
	_assert(not bool(_ad_mgr.call("maybe_show_interstitial", 20.0)), "AdManager skips run 3")
	var shown: bool = bool(_ad_mgr.call("maybe_show_interstitial", 20.0))
	_assert(shown, "AdManager shows interstitial on 4th run")
	_ad_mgr.call("_on_ad_finished", false)
	_ad_mgr.set("_runs_since_interstitial", 10)
	_assert(not bool(_ad_mgr.call("maybe_show_interstitial", 30.0)), "AdManager cooldown blocks immediate repeat interstitial")
	var adapter_script: GDScript = load("res://scripts/services/poing_admob_adapter.gd") as GDScript
	var adapter: RefCounted = adapter_script.new() as RefCounted
	var cb_state: Dictionary = {"count": 0}
	adapter.set("_on_state_changed", func() -> void: cb_state["count"] = int(cb_state["count"]) + 1)
	adapter.call("_finalize_consent_status")
	_assert(bool(adapter.get("_can_request_ads")), "PoingAdMobAdapter allows ads when UMP singletons are absent")
	_assert(int(cb_state["count"]) == 1, "PoingAdMobAdapter emits on_state_changed during consent finalize")


func _test_billing_and_shop() -> void:
	var products: Array = _billing_mgr.call("get_products") as Array
	_assert(products.size() == 4, "BillingManager defines 4 SKU products")
	_assert(bool(_billing_mgr.call("is_mock_mode")), "BillingManager uses mock mode on headless desktop")
	var coins_before: int = int(_save_mgr.get("coins"))
	_assert(bool(_billing_mgr.call("purchase", "coins_500")), "BillingManager mock coins_500 succeeds")
	_assert(int(_save_mgr.get("coins")) == coins_before + 500, "BillingManager coins_500 grants 500 coins")
	_assert(bool(_billing_mgr.call("purchase", "remove_ads")), "BillingManager mock remove_ads succeeds")
	_assert(bool(_save_mgr.get("ads_removed")), "BillingManager remove_ads sets SaveManager.ads_removed")
	_save_mgr.set("ads_removed", false)
	_save_mgr.call("load_data")
	_assert(bool(_save_mgr.get("ads_removed")), "SaveManager persists ads_removed across reload")
	_ad_mgr.set("_runs_since_interstitial", 10)
	_ad_mgr.set("_last_ad_sec", -999.0)
	_ad_mgr.set("_rewarded_watched_this_run", false)
	_assert(not bool(_ad_mgr.call("maybe_show_interstitial", 30.0)), "AdManager blocks interstitial when ads_removed is true")
	_save_mgr.call("set_ads_removed", false)
	# Verify GodotGooglePlayBilling v3.3.0 response dictionary protocol
	_billing_mgr.call("_on_query_product_details_response", {
		"response_code": 0,
		"product_details": [{
			"product_id": "coins_500",
			"one_time_purchase_offer_details_list": [{"formatted_price": "KES 129"}],
		}],
	})
	_assert(str(_billing_mgr.call("get_display_price", "coins_500")) == "KES 129", "BillingManager parses v3.3.0 formatted_price")
	var pre_pending_coins: int = int(_save_mgr.get("coins"))
	_billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["coins_500"], "purchase_token": "tok_pend", "purchase_state": 2, "is_acknowledged": false}],
	})
	_assert(int(_save_mgr.get("coins")) == pre_pending_coins, "BillingManager does not grant PENDING purchase")
	_billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": ["coins_500"], "purchase_token": "tok_c500", "purchase_state": 1, "is_acknowledged": false}],
	})
	_assert(int(_save_mgr.get("coins")) == pre_pending_coins, "BillingManager waits for consume_purchase_response before granting consumable")
	_billing_mgr.call("_on_consume_purchase_response", {"response_code": 0, "token": "tok_c500", "debug_message": ""})
	_assert(int(_save_mgr.get("coins")) == pre_pending_coins + 500, "BillingManager grants consumable on consume OK")
	_billing_mgr.call("_on_consume_purchase_response", {"response_code": 0, "token": "tok_c500", "debug_message": ""})
	_assert(int(_save_mgr.get("coins")) == pre_pending_coins + 500, "BillingManager deduplicates repeated consume token")
	_billing_mgr.call("_on_query_purchases_response", {
		"response_code": 0,
		"purchases": [{"product_ids": ["remove_ads"], "purchase_token": "tok_noads", "purchase_state": 1, "is_acknowledged": true}],
	})
	_assert(bool(_save_mgr.get("ads_removed")), "BillingManager restores remove_ads via v3.3.0 query_purchases_response")
	_save_mgr.call("set_ads_removed", false)
	# Verify PBL 9.1.0 purchase_option_id filtering, unfetched errors, deferred auto-launch, and cancel
	(_billing_mgr.get("_localized_prices") as Dictionary).clear()
	(_billing_mgr.get("_loaded_products") as Dictionary).clear()
	(_billing_mgr.get("_purchase_option_ids") as Dictionary).clear()
	(_billing_mgr.get("_unfetched_codes") as Dictionary).clear()
	var mock_client: MockBillingClient = MockBillingClient.new()
	_billing_mgr.set("_client", mock_client)
	_billing_mgr.set("_connected", true)
	var fails: Array[String] = []
	var fail_cb: Callable = func(_sku: String, reason: String) -> void: fails.append(reason)
	_billing_mgr.connect("purchase_failed", fail_cb)
	_billing_mgr.call("_on_query_product_details_response", {
		"response_code": 0,
		"product_details": [{
			"product_id": "coins_1500",
			"one_time_purchase_offer_details_list": [
				{"offer_id": "promo_10", "purchase_option_id": "promo_buy", "offer_token": "tok_p", "formatted_price": "$1.99"},
				{"offer_id": null, "purchase_option_id": "buy", "offer_token": "tok_b", "formatted_price": "$2.49"},
			],
		}, {
			"product_id": "remove_ads",
			"one_time_purchase_offer_details_list": [
				{"offer_id": "launch", "purchase_option_id": "promo_only", "offer_token": "tok_x", "formatted_price": "$1.99"},
			],
		}],
		"unfetched_products": [
			{"product_id": "coins_500", "status_code": 3},
			{"product_id": "coins_4000", "status_code": 4},
		],
	})
	var opt_ids: Dictionary = _billing_mgr.get("_purchase_option_ids") as Dictionary
	_assert(str(opt_ids.get("coins_1500", "")) == "buy", "BillingManager picks base offer purchase_option_id over promo offer")
	_assert(not opt_ids.has("remove_ads"), "BillingManager ignores purchase_option_id when offer_id is non-null")
	_assert(str(_billing_mgr.call("get_display_price", "coins_1500")) == "$2.49", "BillingManager displays base offer price")
	_billing_mgr.call("purchase", "coins_500")
	_assert(str(_billing_mgr.call("get_pending_purchase_sku")) == "coins_500" and mock_client.query_calls == 1, "BillingManager queues unfetched sku and queries catalog")
	_billing_mgr.call("_on_query_product_details_response", {"response_code": 0, "product_details": [], "unfetched_products": [{"product_id": "coins_500", "status_code": 3}]})
	_assert(fails.size() == 1 and fails[0] == "ITEM NOT SYNCED YET (3)", "BillingManager surfaces unfetched status 3 error")
	_billing_mgr.call("purchase", "coins_4000")
	_billing_mgr.call("_on_query_product_details_response", {"response_code": 0, "product_details": [], "unfetched_products": [{"product_id": "coins_4000", "status_code": 4}]})
	_assert(fails.size() == 2 and fails[1] == "NO OFFER IN REGION (4)", "BillingManager surfaces unfetched status 4 error")
	_billing_mgr.call("purchase", "coins_500")
	_billing_mgr.call("_on_query_product_details_response", {
		"response_code": 0,
		"product_details": [{
			"product_id": "coins_500",
			"one_time_purchase_offer_details_list": [{"offer_id": null, "purchase_option_id": "buy", "offer_token": "tok_500", "formatted_price": "$0.99"}],
		}],
		"unfetched_products": [],
	})
	_assert(mock_client.purchase_calls.size() == 1 and mock_client.purchase_calls[0][0] == "coins_500" and mock_client.purchase_calls[0][1] == "buy", "BillingManager auto-launches deferred purchase with purchase_option_id")
	_billing_mgr.call("purchase", "coins_4000")
	_billing_mgr.call("cancel_pending_purchase")
	_billing_mgr.call("_on_query_product_details_response", {
		"response_code": 0,
		"product_details": [{
			"product_id": "coins_4000",
			"one_time_purchase_offer_details_list": [{"offer_id": null, "purchase_option_id": "buy", "offer_token": "tok_4000", "formatted_price": "$4.99"}],
		}],
		"unfetched_products": [],
	})
	_assert(mock_client.purchase_calls.size() == 1, "BillingManager cancel_pending_purchase suppresses auto-launch")
	# Verify real Android JNI PackedStringArray product_ids, repeatable consumables, acknowledge, and ALREADY_OWNED recovery
	var successes: Array[String] = []
	var ok_cb: Callable = func(_sku: String, summary: String) -> void: successes.append(summary)
	_billing_mgr.connect("purchase_succeeded", ok_cb)
	var jni_coins_base: int = int(_save_mgr.get("coins"))
	_billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": PackedStringArray(["coins_500"]), "purchase_token": "tok_jni_1", "purchase_state": 1, "is_acknowledged": false}],
	})
	_assert(mock_client.consume_calls.size() == 1 and mock_client.consume_calls[0] == "tok_jni_1", "BillingManager consumes PackedStringArray consumable purchase")
	_assert(int(_save_mgr.get("coins")) == jni_coins_base, "BillingManager waits for consume OK before granting JNI coins_500")
	_billing_mgr.call("_on_consume_purchase_response", {"response_code": 0, "token": "tok_jni_1", "debug_message": ""})
	_assert(int(_save_mgr.get("coins")) == jni_coins_base + 500, "BillingManager grants +500 coins after JNI consume OK")
	_billing_mgr.call("_on_purchase_updated", {
		"response_code": 0,
		"purchases": [{"product_ids": PackedStringArray(["coins_500"]), "purchase_token": "tok_jni_2", "purchase_state": 1, "is_acknowledged": false}],
	})
	_billing_mgr.call("_on_consume_purchase_response", {"response_code": 0, "token": "tok_jni_2", "debug_message": ""})
	_assert(mock_client.consume_calls.size() == 2 and int(_save_mgr.get("coins")) == jni_coins_base + 1000, "BillingManager allows repeating coins_500 purchase")
	_save_mgr.call("set_ads_removed", false)
	_billing_mgr.call("_on_query_purchases_response", {
		"response_code": 0,
		"purchases": [{"product_ids": PackedStringArray(["remove_ads"]), "purchase_token": "tok_jni_noads", "purchase_state": 1, "is_acknowledged": false}],
	})
	_assert(mock_client.acknowledge_calls.size() == 1 and mock_client.acknowledge_calls[0] == "tok_jni_noads" and not bool(_save_mgr.get("ads_removed")), "BillingManager waits for acknowledge_purchase OK before granting remove_ads")
	_billing_mgr.call("_on_acknowledge_purchase_response", {"response_code": 0, "token": "tok_jni_noads", "debug_message": ""})
	_assert(bool(_save_mgr.get("ads_removed")), "BillingManager grants PackedStringArray remove_ads after acknowledge OK")
	_save_mgr.call("set_ads_removed", false)
	var ok_before_recover: int = successes.size()
	var qp_before: int = mock_client.query_purchases_calls
	_billing_mgr.call("_on_purchase_updated", {"response_code": 7, "debug_message": "Item already owned"})
	_assert(mock_client.query_purchases_calls == qp_before + 1, "BillingManager queries purchases on ITEM_ALREADY_OWNED")
	_billing_mgr.call("_on_query_purchases_response", {
		"response_code": 0,
		"purchases": [{"product_ids": PackedStringArray(["coins_500"]), "purchase_token": "tok_jni_stuck", "purchase_state": 1, "is_acknowledged": false}],
	})
	_assert(mock_client.consume_calls.size() == 3 and mock_client.consume_calls[2] == "tok_jni_stuck", "BillingManager recovers stuck PackedStringArray consumable via consume_purchase")
	_assert(successes.size() == ok_before_recover, "BillingManager does not emit NOTHING TO RESTORE during async consume recovery")
	_billing_mgr.call("_on_consume_purchase_response", {"response_code": 0, "token": "tok_jni_stuck", "debug_message": ""})
	_assert(int(_save_mgr.get("coins")) == jni_coins_base + 1500, "BillingManager grants recovered stuck coins_500 on consume OK")
	_billing_mgr.disconnect("purchase_succeeded", ok_cb)
	_billing_mgr.disconnect("purchase_failed", fail_cb)
	_billing_mgr.set("_client", null)
	_billing_mgr.set("_connected", false)
	_billing_mgr.set("_restore_requested", false)
	_billing_mgr.set("_catalog_in_flight", false)
	_billing_mgr.set("_catalog_queried", false)
	_billing_mgr.set("_last_catalog_error", "")
	_billing_mgr.set("_pending_purchase_sku", "")
	mock_client.free()
	(_billing_mgr.get("_localized_prices") as Dictionary).clear()
	(_billing_mgr.get("_loaded_products") as Dictionary).clear()
	(_billing_mgr.get("_processed_tokens") as Dictionary).clear()
	(_billing_mgr.get("_pending_consume_skus") as Dictionary).clear()
	(_billing_mgr.get("_pending_ack_skus") as Dictionary).clear()
	(_billing_mgr.get("_pending_ack_notify") as Dictionary).clear()
	(_billing_mgr.get("_purchase_option_ids") as Dictionary).clear()
	(_billing_mgr.get("_unfetched_codes") as Dictionary).clear()


func _has_node_class(node: Node, target_class: String) -> bool:
	if node.get_class() == target_class:
		return true
	for child in node.get_children():
		if _has_node_class(child, target_class):
			return true
	return false


func _collect_button_texts(node: Node, out: Array[String]) -> void:
	if node is Button:
		out.append((node as Button).text)
	for child in node.get_children():
		_collect_button_texts(child, out)


func _test_world_integration() -> void:
	var world_ps: PackedScene = load("res://scenes/world/world.tscn") as PackedScene
	var world: Node2D = world_ps.instantiate() as Node2D
	root.add_child(world)
	# Verify feedback items: HOME label (no TITLE), no volume HSlider, Arena shader mode, ShopPanel routing & ad reward
	var pause_btns: Array[String] = []
	_collect_button_texts(world.get_node("UILayer/PauseMenu"), pause_btns)
	_assert("HOME" in pause_btns and not ("TITLE" in pause_btns), "PauseMenu uses HOME instead of TITLE")
	var over_btns: Array[String] = []
	_collect_button_texts(world.get_node("UILayer/GameOver"), over_btns)
	_assert("HOME" in over_btns and not ("TITLE" in over_btns), "GameOver uses HOME instead of TITLE")
	_assert("SHOP" in over_btns, "GameOver shows SHOP button")
	var settings_node: Node = world.get_node("UILayer/SettingsPanel")
	_assert(not _has_node_class(settings_node, "HSlider"), "SettingsPanel has no volume HSlider")
	var settings_btns: Array[String] = []
	_collect_button_texts(settings_node, settings_btns)
	_assert("PRIVACY" in settings_btns and "TERMS" in settings_btns, "SettingsPanel includes PRIVACY and TERMS buttons")
	_assert(str(settings_node.get("PRIVACY_URL")) == "https://abbashusain619.github.io/driftordie/privacy-policy.html", "SettingsPanel PRIVACY_URL matches GitHub Pages URL")
	_assert(str(settings_node.get("TERMS_URL")) == "https://abbashusain619.github.io/driftordie/terms.html", "SettingsPanel TERMS_URL matches GitHub Pages URL")
	var ground_mat: ShaderMaterial = world.get_node("BackgroundLayer/GroundRect").material as ShaderMaterial
	world.call("_on_arena_selected", "desert")
	_assert(int(ground_mat.get_shader_parameter("arena_mode")) == 0, "World sets shader arena_mode 0 for desert")
	world.call("_on_arena_selected", "tarmac")
	_assert(int(ground_mat.get_shader_parameter("arena_mode")) == 1, "World sets shader arena_mode 1 for tarmac")
	world.call("_on_arena_selected", "ice")
	_assert(int(ground_mat.get_shader_parameter("arena_mode")) == 2, "World sets shader arena_mode 2 for ice")
	_assert(str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")) == "gl_compatibility", "Project uses gl_compatibility renderer")
	_assert(str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", "")) == "gl_compatibility", "Project uses gl_compatibility renderer on mobile")
	_assert(bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false)), "Project enables physics interpolation")
	var shop_node: Control = world.get_node("UILayer/ShopPanel") as Control
	var router: RefCounted = world.get("_ui") as RefCounted
	var saved_mock_overlay: Variant = _ad_mgr.get("_mock_overlay")
	_ad_mgr.set("_mock_overlay", null)
	router.call("open_shop", "menu")
	_assert(shop_node.visible, "UIRouter opens ShopPanel")
	var ad_btn: Button = shop_node.get("_ad_btn") as Button
	_assert(ad_btn != null and ad_btn.text == "LOADING" and ad_btn.disabled, "ShopPanel WATCH AD starts disabled LOADING when ad not ready")
	_ad_mgr.set("_mock_overlay", saved_mock_overlay)
	_events.emit_signal("ad_availability_changed")
	_assert(ad_btn.text == "WATCH AD" and not ad_btn.disabled, "ShopPanel WATCH AD enables automatically on ad_availability_changed")
	_ad_mgr.set("_mock_overlay", null)
	_events.emit_signal("ad_closed", "rewarded", true)
	_assert(ad_btn.text == "LOADING" and ad_btn.disabled, "ShopPanel WATCH AD returns to LOADING on ad_closed while reloading")
	_ad_mgr.set("_mock_overlay", saved_mock_overlay)
	_events.emit_signal("ad_availability_changed")
	_assert(ad_btn.text == "WATCH AD" and not ad_btn.disabled, "ShopPanel WATCH AD re-enables automatically after reload")
	var c0: int = int(_save_mgr.get("coins"))
	shop_node.set("_pending_ad_reward", true)
	_events.emit_signal("ad_reward_granted", "shop_coins")
	_assert(int(_save_mgr.get("coins")) == c0 + 50, "ShopPanel grants +50 coins on shop_coins rewarded ad")
	router.call("close_shop")
	_assert(not shop_node.visible and (world.get_node("UILayer/MainMenu") as Control).visible, "UIRouter returns to MainMenu from ShopPanel")
	var bg_layer: CanvasLayer = world.get_node("BackgroundLayer") as CanvasLayer
	_assert(bg_layer != null and bg_layer.follow_viewport_enabled, "BackgroundLayer enables follow_viewport_enabled for zero-lag ground")
	var cam_menu: Camera2D = (world.get("player") as Node2D).get("game_camera") as Camera2D
	_assert(cam_menu != null and cam_menu.top_level and cam_menu.offset == Vector2.ZERO, "Camera uses top_level and zero offset for physics interpolation")
	_assert(cam_menu != null and is_equal_approx(cam_menu.zoom.x, 0.86), "Camera starts zoomed out at 0.86 on menu")
	_assert(cam_menu != null and cam_menu.process_callback == Camera2D.CAMERA2D_PROCESS_PHYSICS, "Camera uses physics process callback")
	_save_mgr.set("unlocked_arenas", PackedStringArray(["desert"]))
	_save_mgr.set("selected_arena", "desert")
	world.call("_apply_arena_theme", "ice")
	_assert(int(ground_mat.get_shader_parameter("arena_mode")) == 2 and not bool(_save_mgr.call("is_arena_unlocked", "ice")), "Locked arena preview updates shader without unlocking")
	world.call("_start_new_run")
	_assert(int(ground_mat.get_shader_parameter("arena_mode")) == 0, "Starting run reverts locked preview to selected_arena shader")
	_assert(cam_menu != null and is_equal_approx(cam_menu.zoom.x, 0.86), "Camera stays zoomed out at 0.86 on run start")
	var obs_mgr: Node2D = world.get("obstacle_manager") as Node2D
	_assert((obs_mgr.get("_chunks") as Dictionary).size() == 25, "ObstacleManager populates 5x5 chunks synchronously on reset")
	var player_node: Node2D = world.get("player") as Node2D
	player_node.global_position = Vector2(730.0, 0.0)
	obs_mgr.call("_physics_process", 0.016)
	var pending_after_1: int = (obs_mgr.get("_pending_chunks") as Array).size()
	_assert(pending_after_1 == 3, "ObstacleManager drains 2 of 5 queued chunks on first physics tick (got %d left)" % pending_after_1)
	obs_mgr.call("_physics_process", 0.016)
	obs_mgr.call("_physics_process", 0.016)
	_assert((obs_mgr.get("_pending_chunks") as Array).is_empty(), "ObstacleManager finishes draining queued chunks across physics ticks")
	var combat: RefCounted = world.get("_combat") as RefCounted
	var score_tracker: ScoreTracker = world.get("_score") as ScoreTracker
	var col_shape: CollisionShape2D = player_node.get_node("CollisionShape2D") as CollisionShape2D
	_assert(combat != null and bool(combat.get("is_active")), "World activates CombatFeedback on run start")
	_assert(not paused, "World unpauses tree on run start")
	_events.emit_signal("missile_collision_kill", Vector2.ZERO, Color.RED, 100)
	_events.emit_signal("coin_collected", Vector2.ZERO, 2)
	var score_before_death: int = score_tracker.get_score()
	var kills_before_death: int = score_tracker.kills
	_assert(kills_before_death == 1 and score_tracker.run_coins == 2, "CombatFeedback records active kill and coin")
	world.get("game_director").set("survival_time", 5.0)
	player_node.call("handle_hazard_hit", "MISSILE")
	_assert(paused, "World pauses tree on GAME_OVER")
	_assert(not bool(combat.get("is_active")), "World deactivates CombatFeedback on death")
	_assert(col_shape.disabled or not bool(player_node.get("is_active")), "Player disabled on death")
	_events.emit_signal("missile_collision_kill", Vector2.ZERO, Color.RED, 500)
	_assert(score_tracker.get_score() == score_before_death and score_tracker.kills == kills_before_death, "Post-death missile collision does not mutate score or kills")
	var preview: Control = world.get_node("UILayer/GaragePanel").get("_preview") as Control
	_assert(preview != null and not preview.is_visible_in_tree(), "GaragePreview is not visible in tree when GaragePanel closed")
	# Test EMP cancels telegraphed barrage warning
	var barrage_ps: PackedScene = load("res://scenes/missiles/barrage_manager.tscn") as PackedScene
	var barrage: Node2D = barrage_ps.instantiate() as Node2D
	barrage.global_position = Vector2.ZERO
	world.get("missiles_root").add_child(barrage)
	for child in barrage.get_children():
		child.global_position = Vector2(100.0, 0.0)
		child.rotation = 0.0
	barrage.call("cancel_warning_in_radius", Vector2.ZERO, 500.0)
	_assert(not bool(barrage.get("_warning_active")), "EMP cancels telegraphed BarrageManager warning")
	paused = false
	world.free()


class MockBillingClient extends Node:
	var query_calls: int = 0
	var start_calls: int = 0
	var query_purchases_calls: int = 0
	var purchase_calls: Array[Array] = []
	var consume_calls: Array[String] = []
	var acknowledge_calls: Array[String] = []

	func start_connection() -> void:
		start_calls += 1

	func query_product_details(_skus: PackedStringArray, _type: int) -> void:
		query_calls += 1

	func query_purchases(_type: int) -> void:
		query_purchases_calls += 1

	func consume_purchase(token: String) -> void:
		consume_calls.append(token)

	func acknowledge_purchase(token: String) -> void:
		acknowledge_calls.append(token)

	func purchase(sku: String, opt: String = "") -> Dictionary:
		purchase_calls.append([sku, opt])
		return {"response_code": 0, "debug_message": ""}
