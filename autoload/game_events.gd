extends Node

signal player_died(cause: String)
signal missile_destroyed(pos: Vector2, color: Color, cause: String, base_points: int)
signal missile_collision_kill(pos: Vector2, color: Color, base_points: int)
signal pickup_collected(pos: Vector2, pickup_type: int, label: String, color: Color, bonus_points: int)
signal coin_collected(pos: Vector2, amount: int)
signal car_selected(car_id: String)
signal emp_triggered(origin: Vector2, radius: float)
signal shield_broken(pos: Vector2)
signal phase_changed(phase_name: String)
signal control_mode_changed(mode: String)
signal settings_changed()
signal camera_shake_requested(intensity: float)
