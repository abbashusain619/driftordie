extends RefCounted


func run_all(runner: SceneTree) -> void:
	_test_auto_home_kill_coins(runner)
	_test_spend_coins(runner)
	_test_coin_continues_and_clean_run(runner)
	_test_head_start_shield(runner)


func _test_auto_home_kill_coins(runner: SceneTree) -> void:
	var holder: Node2D = Node2D.new()
	runner.root.add_child(holder)
	var player: CharacterBody2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	player.global_position = Vector2.ZERO
	player.set("is_active", true)
	player.velocity = Vector2(-500.0, 0.0)

	var cm: Node2D = Node2D.new()
	cm.set_script(load("res://scripts/managers/coin_manager.gd"))
	cm.set("player", player)
	cm.set("is_active", true)
	holder.add_child(cm)
	cm.call("_do_spawn_kill_coins", Vector2(360.0, 0.0), 2, false)
	runner.call("_assert", cm.get_child_count() == 2, "CoinManager spawns 2 kill-drop coins")
	var all_auto: bool = true
	for c in cm.get_children():
		if not bool(c.get("auto_home")):
			all_auto = false
	runner.call("_assert", all_auto, "CoinManager kill-drop coins have auto_home = true")

	var events: Node = runner.root.get_node("GameEvents")
	var collected: Array[int] = [0]
	var cb: Callable = func(_pos: Vector2, amt: int) -> void: collected[0] += amt
	events.connect("coin_collected", cb)

	var coin_ps: PackedScene = load("res://scenes/world/coin.tscn") as PackedScene
	var kill_coin: Area2D = coin_ps.instantiate() as Area2D
	var track_coin: Area2D = coin_ps.instantiate() as Area2D
	holder.add_child(kill_coin)
	holder.add_child(track_coin)
	kill_coin.global_position = Vector2(380.0, 0.0)
	track_coin.global_position = Vector2(380.0, 0.0)
	kill_coin.call("setup", 1, Vector2(120.0, 0.0), player, true)
	track_coin.call("setup", 1, Vector2.ZERO, player, false)
	var track_start: Vector2 = track_coin.global_position

	for _i in 3:
		kill_coin.call("_physics_process", 0.05)
		track_coin.call("_physics_process", 0.05)
	runner.call("_assert", not bool(kill_coin.get("_collected")) and kill_coin.global_position.x > 380.0, "Kill coin scatter-pops before auto-homing delay")

	var measured_step: float = -1.0
	for _i in 60:
		player.global_position += player.velocity * 0.05
		var pre_x: float = kill_coin.global_position.x
		var pre_age: float = float(kill_coin.get("age"))
		if not bool(kill_coin.get("_collected")):
			kill_coin.call("_physics_process", 0.05)
			if pre_age >= 0.25 and measured_step < 0.0 and not bool(kill_coin.get("_collected")):
				measured_step = pre_x - kill_coin.global_position.x
		track_coin.call("_physics_process", 0.05)
		if bool(kill_coin.get("_collected")):
			break
	runner.call("_assert", measured_step >= 38.5, "Kill coin homes at >= max(760, speed+280) = 780 px/s (step %.2f)" % measured_step)
	runner.call("_assert", bool(kill_coin.get("_collected")) and collected[0] >= 1, "Kill coin flies >300 px and collects on active fleeing player")
	runner.call("_assert", not bool(track_coin.get("_collected")) and track_coin.global_position.is_equal_approx(track_start), "Track coin does not auto-home from >300 px away")

	player.set("is_active", false)
	player.global_position = Vector2.ZERO
	player.velocity = Vector2.ZERO
	var dead_coin: Area2D = coin_ps.instantiate() as Area2D
	holder.add_child(dead_coin)
	dead_coin.global_position = Vector2(350.0, 0.0)
	dead_coin.call("setup", 1, Vector2.ZERO, player, true)
	for _i in 20:
		dead_coin.call("_physics_process", 0.05)
	runner.call("_assert", not bool(dead_coin.get("_collected")) and dead_coin.global_position.is_equal_approx(Vector2(350.0, 0.0)), "Auto-home coin ignores inactive player")

	events.disconnect("coin_collected", cb)
	holder.free()


func _test_spend_coins(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	var events: Node = runner.root.get_node("GameEvents")
	save_mgr.set("coins", 80)
	save_mgr.set("_coins_dirty", false)
	var emitted: Array[int] = []
	var cb: Callable = func(total: int) -> void: emitted.append(total)
	events.connect("wallet_changed", cb)

	runner.call("_assert", not bool(save_mgr.call("spend_coins", 0, true)), "spend_coins rejects 0")
	runner.call("_assert", not bool(save_mgr.call("spend_coins", -10, true)), "spend_coins rejects negative amount")
	runner.call("_assert", not bool(save_mgr.call("spend_coins", 81, true)), "spend_coins rejects insufficient funds")
	runner.call("_assert", int(save_mgr.get("coins")) == 80 and emitted.is_empty(), "Rejected spend_coins leaves wallet and signal untouched")

	runner.call("_assert", bool(save_mgr.call("spend_coins", 35, true)), "spend_coins accepts affordable amount")
	runner.call("_assert", int(save_mgr.get("coins")) == 45 and emitted == [45], "spend_coins deducts atomically and emits wallet_changed")
	runner.call("_assert", FileAccess.file_exists("user://save_data.cfg") and not FileAccess.file_exists("user://save_data.cfg.tmp"), "spend_coins performs atomic save without .tmp leftover")
	save_mgr.set("coins", 0)
	save_mgr.call("load_data")
	runner.call("_assert", int(save_mgr.get("coins")) == 45, "spend_coins persists deducted wallet across reload")
	events.disconnect("wallet_changed", cb)


func _test_coin_continues_and_clean_run(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	var ad_mgr: Node = runner.root.get_node("AdManager")
	var world: Node2D = (load("res://scenes/world/world.tscn") as PackedScene).instantiate() as Node2D
	runner.root.add_child(world)
	var prompt: Control = world.get_node("UILayer/RevivePrompt") as Control
	var over: Control = world.get_node("UILayer/GameOver") as Control
	var ad_btn: Button = prompt.get("_revive_btn") as Button
	var coin_btn: Button = prompt.get("_coin_btn") as Button
	var run_tag: Label = over.get("_run_tag_lbl") as Label
	var player: Node2D = world.get("player") as Node2D
	var director: Node = world.get("game_director") as Node

	save_mgr.set("coins", 400)
	world.call("_start_new_run")
	director.set("survival_time", 9.5)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", runner.paused and not prompt.visible and over.visible, "Death before 10.0s skips RevivePrompt")
	runner.call("_assert", run_tag.text == "CLEAN RUN", "GameOver shows CLEAN RUN with 0 revives")

	world.call("_start_new_run")
	save_mgr.set("coins", 400)
	director.set("survival_time", 10.5)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", prompt.visible and ad_btn.visible and not ad_btn.disabled, "Prompt shows ad revive at >= 10.0s")
	runner.call("_assert", coin_btn.visible and not coin_btn.disabled and coin_btn.text == "CONTINUE  -  50 COINS", "Prompt shows 50 coin continue alongside ad revive")
	world.call("_on_revive_requested")
	(ad_mgr.get("_mock_overlay") as CanvasLayer).call("_finish", true)
	runner.call("_assert", not runner.paused and bool(player.get("is_active")) and int(save_mgr.get("coins")) == 400, "Ad revive continues run without spending coins")

	var expected_costs: Array[int] = [50, 100, 200]
	var expected_wallets: Array[int] = [350, 250, 50]
	for idx in expected_costs.size():
		player.set("invuln_timer", 0.0)
		director.set("survival_time", 20.0 + float(idx) * 10.0)
		player.call("handle_hazard_hit", "OBSTACLE")
		runner.call("_assert", prompt.visible and not ad_btn.visible, "Prompt hides ad button after ad revive used (step %d)" % idx)
		runner.call("_assert", coin_btn.visible and not coin_btn.disabled and coin_btn.text == "CONTINUE  -  %d COINS" % expected_costs[idx], "Prompt escalates coin continue to %d" % expected_costs[idx])
		world.call("_on_coin_revive_requested")
		runner.call("_assert", not runner.paused and bool(player.get("is_active")) and int(save_mgr.get("coins")) == expected_wallets[idx], "Coin continue %d revives and leaves %d coins" % [expected_costs[idx], expected_wallets[idx]])

	save_mgr.set("coins", 1000)
	player.set("invuln_timer", 0.0)
	director.set("survival_time", 50.0)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", not prompt.visible and over.visible and runner.paused, "Coin continues cap at 3 per run")
	runner.call("_assert", run_tag.text == "REVIVED x4", "GameOver shows REVIVED x4 after 1 ad + 3 coin revives")

	var orig_mock: Variant = ad_mgr.get("_mock_overlay")
	ad_mgr.set("_mock_overlay", null)
	world.call("_start_new_run")
	save_mgr.set("coins", 50)
	director.set("survival_time", 10.5)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", prompt.visible and not ad_btn.visible and coin_btn.visible and not coin_btn.disabled, "Coin continue opens prompt when ad not ready")
	ad_mgr.set("_mock_overlay", orig_mock)

	world.call("_start_new_run")
	save_mgr.set("coins", 0)
	director.set("survival_time", 10.5)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", prompt.visible and ad_btn.visible and not ad_btn.disabled and coin_btn.visible and coin_btn.disabled, "Ad-ready + 0 coins enables ad button and disables coin continue")

	runner.paused = false
	world.free()


func _test_head_start_shield(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	var world: Node2D = (load("res://scenes/world/world.tscn") as PackedScene).instantiate() as Node2D
	runner.root.add_child(world)
	var menu: Control = world.get_node("UILayer/MainMenu") as Control
	var over: Control = world.get_node("UILayer/GameOver") as Control
	var hud: Control = world.get_node("UILayer/HUD") as Control
	var player: Node2D = world.get("player") as Node2D
	var menu_btn: Button = menu.get("_shield_btn") as Button
	var play_btn: Button = menu.get("_play_btn") as Button
	var garage_btn: Button = menu.get("_garage_btn") as Button
	var arena_btn: Button = menu.get("_arena_btn") as Button
	var shop_btn: Button = menu.get("_shop_btn") as Button
	var over_btn: Button = over.get("_shield_btn") as Button
	var shield_pill: PanelContainer = hud.get("_shield_pill") as PanelContainer
	save_mgr.set("unlocked_cars", PackedStringArray(["rally", "armored", "hyper"]))

	save_mgr.call("select_car", "rally")
	save_mgr.set("coins", 50)
	save_mgr.set("head_start_shield_armed", false)
	menu.call("refresh_stats")
	var gear_tex: ImageTexture = ShopSprites.get_icon("gear")
	runner.call("_assert", gear_tex != null and gear_tex.get_width() > 0 and gear_tex.get_height() > 0, "ShopSprites gear icon valid")
	runner.call("_assert", menu.get("_settings_btn") != null and menu.get("_controls_btn") == null, "MainMenu moves Options to top bar and drops controls clutter button")
	runner.call("_assert", garage_btn.get_parent() == arena_btn.get_parent().get_parent() and menu_btn.get_parent() == shop_btn.get_parent() and play_btn.get_parent() != garage_btn.get_parent() and play_btn.get_parent() != menu_btn.get_parent(), "MainMenu places START above GARAGE | ARENA and SHIELD | SHOP rows")
	runner.call("_assert", menu_btn.text == "SHIELD (35)", "MainMenu shows compact 35-coin head-start shield on non-shielded car")
	menu.call("_on_shield_btn_pressed")
	runner.call("_assert", bool(save_mgr.get("head_start_shield_armed")) and menu_btn.text == "SHIELD: ON", "MainMenu toggles head-start shield ON")
	world.call("_start_new_run")
	runner.call("_assert", int(save_mgr.get("coins")) == 15 and bool(player.get("has_shield")) and shield_pill.visible, "Armed head-start shield spends 35 coins and grants shield + HUD status")
	runner.call("_assert", not bool(save_mgr.get("head_start_shield_armed")), "Head-start shield auto-disarms when coins drop below 35")
	world.call("_start_new_run")
	runner.call("_assert", int(save_mgr.get("coins")) == 15 and not bool(player.get("has_shield")) and not shield_pill.visible, "Disarmed next run does not charge or grant shield")

	for cid in ["armored", "hyper"]:
		save_mgr.set("coins", 100)
		save_mgr.call("select_car", cid)
		save_mgr.set("head_start_shield_armed", true)
		menu.call("refresh_stats")
		over.call("refresh_wallet", 100)
		runner.call("_assert", menu_btn.text == "SHIELD: FREE" and menu_btn.disabled, "MainMenu shows SHIELD: FREE for %s" % cid)
		runner.call("_assert", over_btn.text == "SHIELD: INCLUDED" and over_btn.disabled, "GameOver shows SHIELD: INCLUDED for %s" % cid)
		save_mgr.set("head_start_shield_armed", true)
		world.call("_start_new_run")
		runner.call("_assert", int(save_mgr.get("coins")) == 100 and bool(player.get("has_shield")), "Shielded car %s charges 0 coins and starts shielded" % cid)

	save_mgr.call("select_car", "rally")
	save_mgr.set("coins", 70)
	save_mgr.set("head_start_shield_armed", false)
	over.call("set_waiting_for_ad", false)
	over.call("refresh_wallet", 70)
	over.call("_on_shield_btn_pressed")
	runner.call("_assert", bool(save_mgr.get("head_start_shield_armed")), "GameOver arms head-start shield before Retry")
	world.call("_start_new_run")
	runner.call("_assert", int(save_mgr.get("coins")) == 35 and bool(player.get("has_shield")) and bool(save_mgr.get("head_start_shield_armed")), "Retry with 70 coins spends 35 and stays armed for 35 remaining")
	world.call("_start_new_run")
	runner.call("_assert", int(save_mgr.get("coins")) == 0 and bool(player.get("has_shield")) and not bool(save_mgr.get("head_start_shield_armed")), "Second run spends final 35 coins and auto-disarms")

	runner.paused = false
	world.free()
