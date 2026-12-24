extends StaticBody2D

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

const SHADOW_WORLD_OFFSET: Vector2 = Vector2(5.0, 6.0)

var radius: float = 34.0
var theme_arena: String = ""
var _variant: int = 0
var _flash_timer: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_physics_process(false)
	_apply_shape()
	queue_redraw()


func setup(variant: int = 0, obs_rotation: float = 0.0) -> void:
	_variant = posmod(variant, ObstacleSprites.VARIANT_COUNT)
	var spec: Dictionary = ObstacleSprites.get_spec(_variant)
	radius = float(spec["bounding_radius"])
	rotation = obs_rotation if bool(spec["rotatable"]) else 0.0
	if is_node_ready():
		_apply_shape()
	queue_redraw()


func _apply_shape() -> void:
	if collision_shape == null:
		return
	collision_shape.shape = ObstacleSprites.get_collision_shape(_variant)


func flash_hit(_hit_color: Color) -> void:
	_flash_timer = 0.18
	set_physics_process(true)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		queue_redraw()
		if _flash_timer <= 0.0:
			set_physics_process(false)
	else:
		set_physics_process(false)


func _draw() -> void:
	var arena_id: String = theme_arena if theme_arena != "" else SaveManager.selected_arena
	var tex: ImageTexture = ObstacleSprites.get_sprite(_variant, arena_id)
	var shadow_col: Color = ArenaCatalog.get_arena(arena_id)["shadow_color"]
	var draw_size: Vector2 = Vector2(tex.get_width(), tex.get_height()) * ObstacleSprites.PIXEL_SCALE
	var half: Vector2 = draw_size * 0.5

	# Grounded world-space sunlight shadow regardless of prop rotation
	var shadow_off: Vector2 = SHADOW_WORLD_OFFSET.rotated(-rotation)
	draw_texture_rect(tex, Rect2(-half + shadow_off, draw_size), false, shadow_col)

	# Pixel-locked prop sprite with silhouette-accurate cream impact flash
	if _flash_timer > 0.0:
		draw_texture_rect(tex, Rect2(-half + Vector2(2.0, 0.0), draw_size), false, Color(1.0, 0.96, 0.85, 0.55))
		draw_texture_rect(tex, Rect2(-half, draw_size), false, Color(1.85, 1.75, 1.55, 1.0))
	else:
		draw_texture_rect(tex, Rect2(-half, draw_size), false, Color.WHITE)
