extends RefCounted

const CarRecords = preload("res://scripts/utilities/car_records.gd")
const RunReceipt = preload("res://scripts/world/run_receipt.gd")


func run_all(runner: SceneTree) -> void:
	_test_car_records_and_persistence(runner)
	_test_run_receipt_tags(runner)
	_test_world_receipt_and_garage(runner)


func _test_car_records_and_persistence(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	save_mgr.call("reset_stats")
	save_mgr.set("coins", 300)
	save_mgr.set("unlocked_cars", PackedStringArray(["rally", "buggy", "hyper"]))
	save_mgr.set("unlocked_arenas", PackedStringArray(["desert", "tarmac"]))
	save_mgr.call("save_data")

	# Runs <= 10.0s do not track best_time / clean_best_time or trigger NEW BEST
	var r0a: Dictionary = (save_mgr.call("record_run_detailed", 100, 8.0, 1, 1, "rally", true) as Dictionary)["car_record"] as Dictionary
	var r0b: Dictionary = (save_mgr.call("record_run_detailed", 120, 10.0, 1, 1, "rally", true) as Dictionary)["car_record"] as Dictionary
	runner.call("_assert", float(r0a["best_time"]) == 0.0 and float(r0b["best_time"]) == 0.0 and float(r0b["clean_best_time"]) == 0.0, "Runs <= 10.0s do not set best_time or clean_best_time")
	runner.call("_assert", str(r0a["time_best_tag"]) == "" and str(r0b["time_best_tag"]) == "", "Runs <= 10.0s do not trigger NEW BEST badge")
	var rec0: Dictionary = save_mgr.call("get_car_record", "rally") as Dictionary
	runner.call("_assert", int(rec0["runs"]) == 2 and int(rec0["best_score"]) == 120, "Runs <= 10.0s still update runs and best_score")
	runner.call("_assert", str(CarRecords.format_garage_best(rec0)["text"]) == "BEST --:--", "Garage stays BEST --:-- when all runs <= 10.0s")

	# First tracked run > 10.0s (45.0s): sets records and shows NEW BEST
	var r1: Dictionary = (save_mgr.call("record_run_detailed", 400, 45.0, 2, 2, "rally", true) as Dictionary)["car_record"] as Dictionary
	runner.call("_assert", is_equal_approx(float(r1["best_time"]), 45.0) and is_equal_approx(float(r1["clean_best_time"]), 45.0), "First >10s clean run sets best_time and clean_best_time to 45.0")
	runner.call("_assert", str(r1["time_best_tag"]) == "NEW BEST" and bool(r1["beat_overall_time"]), "First >10s run triggers NEW BEST badge")
	var rec1: Dictionary = save_mgr.call("get_car_record", "rally") as Dictionary
	runner.call("_assert", int(rec1["runs"]) == 3 and int(rec1["best_score"]) == 400, "First >10s run increments runs and sets best_score")
	runner.call("_assert", str(CarRecords.format_garage_best(rec1)["text"]) == "BEST 00:45  (CLEAN)", "Garage formats first clean record as BEST 00:45  (CLEAN)")

	# Second clean run (70.0s): beats overall record
	var r2: Dictionary = (save_mgr.call("record_run_detailed", 700, 70.0, 5, 3, "rally", true) as Dictionary)["car_record"] as Dictionary
	runner.call("_assert", str(r2["time_best_tag"]) == "NEW BEST" and bool(r2["beat_overall_time"]), "Second longer clean run triggers NEW BEST")
	runner.call("_assert", str(CarRecords.format_garage_best(save_mgr.call("get_car_record", "rally"))["text"]) == "BEST 01:10  (CLEAN)", "Garage updates clean best to BEST 01:10  (CLEAN)")

	# Sub-second tie (70.6s): stores float, suppresses NEW BEST
	var r3: Dictionary = (save_mgr.call("record_run_detailed", 710, 70.6, 5, 3, "rally", true) as Dictionary)["car_record"] as Dictionary
	runner.call("_assert", is_equal_approx(float(r3["best_time"]), 70.6) and is_equal_approx(float(r3["clean_best_time"]), 70.6), "Sub-second improvement updates stored float times")
	runner.call("_assert", str(r3["time_best_tag"]) == "", "Sub-second tie in displayed second suppresses NEW BEST")

	# Revived run (128.0s): updates best_time only, triggers NEW BEST
	var r4: Dictionary = (save_mgr.call("record_run_detailed", 1200, 128.0, 10, 4, "rally", false) as Dictionary)["car_record"] as Dictionary
	runner.call("_assert", is_equal_approx(float(r4["best_time"]), 128.0) and is_equal_approx(float(r4["clean_best_time"]), 70.6), "Revived run updates best_time without overwriting clean_best_time")
	runner.call("_assert", str(r4["time_best_tag"]) == "NEW BEST", "Revived run beating overall triggers NEW BEST")
	runner.call("_assert", str(CarRecords.format_garage_best(save_mgr.call("get_car_record", "rally"))["text"]) == "CLEAN 01:10  |  ANY 02:08", "Garage segregates CLEAN 01:10  |  ANY 02:08")

	# Clean run (105.0s): beats clean PB below revived overall -> CLEAN PB
	var r5: Dictionary = (save_mgr.call("record_run_detailed", 900, 105.0, 8, 4, "rally", true) as Dictionary)["car_record"] as Dictionary
	runner.call("_assert", is_equal_approx(float(r5["best_time"]), 128.0) and is_equal_approx(float(r5["clean_best_time"]), 105.0), "Clean run below overall updates clean_best_time only")
	runner.call("_assert", str(r5["time_best_tag"]) == "CLEAN PB" and bool(r5["beat_clean_time"]) and not bool(r5["beat_overall_time"]), "Clean run beating clean PB triggers CLEAN PB")
	runner.call("_assert", str(CarRecords.format_garage_best(save_mgr.call("get_car_record", "rally"))["text"]) == "CLEAN 01:45  |  ANY 02:08", "Garage updates to CLEAN 01:45  |  ANY 02:08")

	# Separate car unaffected, assisted-only run formats as (ANY)
	var buggy0: Dictionary = save_mgr.call("get_car_record", "buggy") as Dictionary
	runner.call("_assert", str(CarRecords.format_garage_best(buggy0)["text"]) == "BEST --:--", "Unplayed buggy formats as BEST --:--")
	save_mgr.call("record_run_detailed", 300, 35.0, 1, 1, "buggy", false)
	var buggy1: Dictionary = save_mgr.call("get_car_record", "buggy") as Dictionary
	runner.call("_assert", str(CarRecords.format_garage_best(buggy1)["text"]) == "BEST 00:35  (ANY)", "Assisted-only buggy formats as BEST 00:35  (ANY)")

	# Reload preserves per-car records
	save_mgr.call("clear_car_records")
	save_mgr.call("load_data")
	var rally_reloaded: Dictionary = save_mgr.call("get_car_record", "rally") as Dictionary
	var buggy_reloaded: Dictionary = save_mgr.call("get_car_record", "buggy") as Dictionary
	runner.call("_assert", is_equal_approx(float(rally_reloaded["best_time"]), 128.0) and is_equal_approx(float(rally_reloaded["clean_best_time"]), 105.0) and int(rally_reloaded["runs"]) == 7, "SaveManager reload preserves rally segregated records and runs")
	runner.call("_assert", is_equal_approx(float(buggy_reloaded["best_time"]), 35.0) and is_equal_approx(float(buggy_reloaded["clean_best_time"]), 0.0), "SaveManager reload preserves buggy assisted-only record")

	# Reset stats clears per-car records while keeping coins, cars, arenas
	save_mgr.call("reset_stats")
	var rally_reset: Dictionary = save_mgr.call("get_car_record", "rally") as Dictionary
	runner.call("_assert", float(rally_reset["best_time"]) == 0.0 and int(rally_reset["runs"]) == 0, "reset_stats clears per-car records")
	runner.call("_assert", int(save_mgr.get("coins")) == 300 and bool(save_mgr.call("is_car_unlocked", "buggy")) and bool(save_mgr.call("is_arena_unlocked", "tarmac")), "reset_stats preserves coins, cars, and arenas")


func _test_run_receipt_tags(runner: SceneTree) -> void:
	runner.call("_assert", str(RunReceipt.format_run_tag(0)["text"]) == "CLEAN RUN", "RunReceipt formats 0 revives no powerups as CLEAN RUN")
	var shield_only: PackedStringArray = PackedStringArray([RunReceipt.POWERUP_HEAD_START_SHIELD])
	runner.call("_assert", str(RunReceipt.format_run_tag(0, shield_only)["text"]) == "ASSISTED  |  +SHIELD", "RunReceipt formats 0 revives + shield as ASSISTED  |  +SHIELD")
	runner.call("_assert", str(RunReceipt.format_run_tag(2, shield_only)["text"]) == "REVIVED x2  |  +SHIELD", "RunReceipt formats 2 revives + shield as REVIVED x2  |  +SHIELD")
	var multi: PackedStringArray = PackedStringArray([RunReceipt.POWERUP_HEAD_START_SHIELD, "turbo_start"])
	runner.call("_assert", str(RunReceipt.format_run_tag(2, multi)["text"]) == "REVIVED x2  |  +SHIELD +TURBO START", "RunReceipt formats extensible future power-ups")


func _test_world_receipt_and_garage(runner: SceneTree) -> void:
	var save_mgr: Node = runner.root.get_node("SaveManager")
	save_mgr.call("reset_stats")
	save_mgr.set("coins", 200)
	save_mgr.set("unlocked_cars", PackedStringArray(["rally", "buggy", "hyper"]))
	save_mgr.set("head_start_shield_armed", false)
	save_mgr.call("select_car", "rally")

	var world: Node2D = (load("res://scenes/world/world.tscn") as PackedScene).instantiate() as Node2D
	runner.root.add_child(world)
	var over: Control = world.get_node("UILayer/GameOver") as Control
	var garage: Control = world.get_node("UILayer/GaragePanel") as Control
	var router: RefCounted = world.get("_ui") as RefCounted
	var player: Node2D = world.get("player") as Node2D
	var director: Node = world.get("game_director") as Node
	var car_lbl: Label = over.get("_car_lbl") as Label
	var run_tag: Label = over.get("_run_tag_lbl") as Label
	var badge_panel: PanelContainer = over.get("_time_badge_panel") as PanelContainer
	var badge_lbl: Label = over.get("_time_badge_lbl") as Label
	var score_badge_panel: PanelContainer = over.get("_score_badge_panel") as PanelContainer
	var score_badge_lbl: Label = over.get("_score_badge_lbl") as Label
	var garage_best: Label = garage.get("_best_lbl") as Label

	runner.call("_assert", over.get("_car_icon") == null, "GameOver omits car icon next to car name")
	runner.call("_assert", over.get("_best_val") == null and over.get("_new_best_lbl") == null, "GameOver removes HI-SCORE row and top NEW HI-SCORE banner")

	# Short clean runs <= 10.0s in rally do not track best time or show NEW BEST
	world.call("_start_new_run")
	director.set("survival_time", 8.0)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", car_lbl.text == "RALLY COUPE" and run_tag.text == "CLEAN RUN" and not badge_panel.visible, "Short rally run (8.0s) shows RALLY COUPE, CLEAN RUN, no time badge")
	world.call("_start_new_run")
	director.set("survival_time", 9.5)
	player.call("handle_hazard_hit", "OBSTACLE")
	runner.call("_assert", not badge_panel.visible and float((save_mgr.call("get_car_record", "rally") as Dictionary)["best_time"]) == 0.0, "Sub-10s rally run (9.5s) does not track best_time or show badge")

	# First >10s clean run in rally (11.0s) with new high score -> both NEW BEST badges visible
	world.call("_start_new_run")
	(world.get("_score") as ScoreTracker).add_bonus(500)
	director.set("survival_time", 11.0)
	player.call("handle_hazard_hit", "OBSTACLE")
	world.call("_finalize_game_over")
	runner.call("_assert", badge_panel.visible and badge_lbl.text == "NEW BEST", "First >10s rally run (11.0s) shows NEW BEST badge")
	runner.call("_assert", score_badge_panel.visible and score_badge_lbl.text == "NEW BEST", "New high score shows inline NEW BEST badge beside SCORE")

	# Lower-score run hides SCORE NEW BEST badge
	world.call("_start_new_run")
	(world.get("_score") as ScoreTracker).add_bonus(100)
	director.set("survival_time", 8.0)
	player.call("handle_hazard_hit", "MISSILE")
	runner.call("_assert", not score_badge_panel.visible, "Lower score hides inline NEW BEST badge beside SCORE")

	# Bought head-start shield run on rally (14.0s) -> ASSISTED | +SHIELD, does not overwrite clean_best_time
	save_mgr.set("coins", 200)
	save_mgr.set("head_start_shield_armed", true)
	world.call("_start_new_run")
	player.set("has_shield", false)
	player.set("invuln_timer", 0.0)
	director.set("survival_time", 14.0)
	player.call("handle_hazard_hit", "MISSILE")
	world.call("_finalize_game_over")
	runner.call("_assert", run_tag.text == "ASSISTED  |  +SHIELD", "Bought head-start shield run shows ASSISTED  |  +SHIELD")
	var rally_rec: Dictionary = save_mgr.call("get_car_record", "rally") as Dictionary
	runner.call("_assert", is_equal_approx(float(rally_rec["best_time"]), 14.0) and is_equal_approx(float(rally_rec["clean_best_time"]), 11.0), "Shielded run updates best_time without overwriting clean_best_time")

	# Innate-shield car (hyper, 12.0s) stays CLEAN RUN and records best time
	save_mgr.call("select_car", "hyper")
	save_mgr.set("head_start_shield_armed", true)
	world.call("_start_new_run")
	player.set("has_shield", false)
	player.set("invuln_timer", 0.0)
	director.set("survival_time", 12.0)
	player.call("handle_hazard_hit", "MISSILE")
	world.call("_finalize_game_over")
	runner.call("_assert", car_lbl.text == "HYPER PROTOTYPE" and run_tag.text == "CLEAN RUN", "Innate-shield hyper run stays CLEAN RUN without +SHIELD")

	# Open Garage from Game Over, switch to rally, close Garage -> Game Over keeps HYPER PROTOTYPE
	router.call("open_garage", true)
	runner.call("_assert", garage_best.text == "BEST 00:12  (CLEAN)", "Garage displays hyper best time BEST 00:12  (CLEAN)")
	save_mgr.call("select_car", "rally")
	garage.call("open_panel")
	runner.call("_assert", garage_best.text == "CLEAN 00:11  |  ANY 00:14", "Garage displays rally segregated best CLEAN 00:11  |  ANY 00:14")
	garage.call("_step_browse", 1)
	runner.call("_assert", garage_best.text == "BEST --:--", "Garage displays BEST --:-- for unplayed buggy")
	router.call("close_garage")
	runner.call("_assert", over.visible and car_lbl.text == "HYPER PROTOTYPE", "Switching cars in Garage from Game Over does not mutate finished run receipt")

	runner.paused = false
	world.free()
