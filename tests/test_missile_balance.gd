extends RefCounted

const MISSILE_SCENES: Array[String] = [
	"res://scenes/missiles/missile.tscn",
	"res://scenes/missiles/missile_v1.tscn",
	"res://scenes/missiles/missile_swerver.tscn",
	"res://scenes/missiles/missile_v_2.tscn",
	"res://scenes/missiles/missile_mini.tscn",
	"res://scenes/missiles/missile_speed_demon.tscn",
]
const BARRAGE_SCENE: String = "res://scenes/missiles/missile_barrage.tscn"


func run_all(runner: SceneTree) -> void:
	_test_car_vs_missile_matrix(runner)
	_test_progression_closing_gaps(runner)
	_test_boost_immunity(runner)
	_test_movement_and_fuel_timeout_cache(runner)
	_test_efficiency_clamp_safety(runner)


func _test_car_vs_missile_matrix(runner: SceneTree) -> void:
	var holder: Node2D = Node2D.new()
	runner.root.add_child(holder)
	var player: CharacterBody2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	player.global_position = Vector2(5000.0, 0.0)

	var missiles: Array[BaseMissile] = []
	for path in MISSILE_SCENES:
		var m: BaseMissile = (load(path) as PackedScene).instantiate() as BaseMissile
		holder.add_child(m)
		m.target = player
		missiles.append(m)
	var demon: BaseMissile = missiles[missiles.size() - 1]
	var barrage: BaseMissile = (load(BARRAGE_SCENE) as PackedScene).instantiate() as BaseMissile
	holder.add_child(barrage)
	barrage.target = player

	for car_id in CarCatalog.get_all_ids():
		var cfg: Dictionary = CarCatalog.get_car(car_id)
		var expected_base: float = float(cfg["max_speed"])
		player.call("apply_car_config", car_id)
		var player_base: float = float(player.call("get_base_max_speed"))
		runner.call("_assert", is_equal_approx(player_base, expected_base), "%s get_base_max_speed() == %.1f" % [car_id, expected_base])

		var demon_raw: float = demon.get_effective_speed()
		for m in missiles:
			var raw: float = m.get_effective_speed()
			var eff: float = raw * m.closing_efficiency
			runner.call("_assert", raw > player_base, "%s (%s) raw %.2f > car base %.1f" % [m.missile_name, car_id, raw, player_base])
			runner.call("_assert", eff >= player_base + 9.9, "%s (%s) eff %.2f >= car base + 9.9 (%.1f)" % [m.missile_name, car_id, eff, player_base + 9.9])
			runner.call("_assert", raw <= demon_raw + 0.01, "%s (%s) raw %.2f <= Speed Demon %.2f" % [m.missile_name, car_id, raw, demon_raw])
			if car_id == "buggy" or car_id == "rally":
				runner.call("_assert", is_equal_approx(raw, m.speed), "%s (%s) preserves unmodified base speed %.1f" % [m.missile_name, car_id, m.speed])

		var barrage_speed: float = barrage.get_effective_speed()
		runner.call("_assert", is_equal_approx(barrage_speed, 820.0), "Barrage (%s) stays unscaled at 820.0 (got %.2f)" % [car_id, barrage_speed])

	holder.free()


func _test_progression_closing_gaps(runner: SceneTree) -> void:
	var holder: Node2D = Node2D.new()
	runner.root.add_child(holder)
	var player: CharacterBody2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	player.global_position = Vector2(5000.0, 0.0)

	var test_cars: Array[String] = ["rally", "muscle", "formula", "hyper"]
	for idx in range(1, MISSILE_SCENES.size()):
		var m: BaseMissile = (load(MISSILE_SCENES[idx]) as PackedScene).instantiate() as BaseMissile
		holder.add_child(m)
		m.target = player
		var gaps: Array[float] = []
		for car_id in test_cars:
			player.call("apply_car_config", car_id)
			var pbase: float = float(player.call("get_base_max_speed"))
			gaps.append(m.get_effective_speed() * m.closing_efficiency - pbase)
		var strictly_decreasing: bool = gaps[0] > gaps[1] and gaps[1] > gaps[2] and gaps[2] > gaps[3] and gaps[3] >= 10.0
		runner.call("_assert", strictly_decreasing, "%s closing gap strictly shrinks rally->muscle->formula->hyper %s" % [m.missile_name, str(gaps)])

	holder.free()


func _test_boost_immunity(runner: SceneTree) -> void:
	var holder: Node2D = Node2D.new()
	runner.root.add_child(holder)
	var player: CharacterBody2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	player.global_position = Vector2(5000.0, 0.0)
	player.call("apply_car_config", "hyper")

	var v1: BaseMissile = (load("res://scenes/missiles/missile_v1.tscn") as PackedScene).instantiate() as BaseMissile
	var demon: BaseMissile = (load("res://scenes/missiles/missile_speed_demon.tscn") as PackedScene).instantiate() as BaseMissile
	holder.add_child(v1)
	holder.add_child(demon)
	v1.target = player
	demon.target = player

	var v1_before: float = v1.get_effective_speed()
	var demon_before: float = demon.get_effective_speed()
	player.call("grant_boost", 4.2)
	var v1_after: float = v1.get_effective_speed()
	var demon_after: float = demon.get_effective_speed()
	var hyper_boost: float = float(CarCatalog.get_car("hyper")["boost_speed"])

	runner.call("_assert", is_equal_approx(v1_before, v1_after), "V1 ignores player boost_timer (%.2f == %.2f)" % [v1_before, v1_after])
	runner.call("_assert", is_equal_approx(demon_before, demon_after), "Speed Demon ignores player boost_timer (%.2f == %.2f)" % [demon_before, demon_after])
	runner.call("_assert", hyper_boost > demon_after, "Hyper boost speed %.1f > Speed Demon %.2f" % [hyper_boost, demon_after])

	holder.free()


func _test_movement_and_fuel_timeout_cache(runner: SceneTree) -> void:
	var holder: Node2D = Node2D.new()
	runner.root.add_child(holder)
	var player: CharacterBody2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	player.global_position = Vector2(5000.0, 0.0)
	player.call("apply_car_config", "hyper")

	var v1: BaseMissile = (load("res://scenes/missiles/missile_v1.tscn") as PackedScene).instantiate() as BaseMissile
	holder.add_child(v1)
	v1.position = Vector2.ZERO
	v1.rotation = 0.0
	v1.target = player
	v1.call("_physics_process", 0.5)
	runner.call("_assert", v1.position.x > 255.0 and v1.position.x < 258.0, "V1 vs Hyper advances ~256.6px in 0.5s (got %.2f)" % v1.position.x)

	v1.call("_on_fuel_timer_timeout")
	var dying_speed: float = v1.get_effective_speed()
	runner.call("_assert", dying_speed > 512.0 and dying_speed < 514.5, "V1 retains cached speed after fuel timeout clears target (got %.2f)" % dying_speed)

	holder.free()


func _test_efficiency_clamp_safety(runner: SceneTree) -> void:
	var v: float = BaseMissile.compute_scaled_speed(450.0, 492.0, 0.0, true)
	runner.call("_assert", not is_nan(v) and not is_inf(v) and v > 492.0, "compute_scaled_speed clamps zero efficiency safely (got %.2f)" % v)
