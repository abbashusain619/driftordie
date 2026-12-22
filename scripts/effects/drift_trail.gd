extends Line2D

const MIN_POINT_DIST: float = 6.0
const MAX_POINTS: int = 55
const FADE_DURATION: float = 2.2

var _is_fading: bool = false
var _custom_color_set: bool = false


func setup(color: Color) -> void:
	_custom_color_set = true
	default_color = color


func _ready() -> void:
	top_level = true
	width = 4.0
	begin_cap_mode = Line2D.LINE_CAP_BOX
	end_cap_mode = Line2D.LINE_CAP_BOX
	joint_mode = Line2D.LINE_JOINT_SHARP
	antialiased = false
	if not _custom_color_set:
		default_color = Color(0.290, 0.216, 0.157, 0.55)


func append_world_point(world_pos: Vector2) -> void:
	if _is_fading:
		return
	var count: int = get_point_count()
	if count > 0 and get_point_position(count - 1).distance_to(world_pos) < MIN_POINT_DIST:
		return
	add_point(world_pos)
	if get_point_count() > MAX_POINTS:
		remove_point(0)


func finish_and_fade() -> void:
	if _is_fading:
		return
	_is_fading = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	tween.tween_callback(queue_free)
