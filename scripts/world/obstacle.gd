extends StaticBody2D

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

const SHADOW_OFFSET: Vector2 = Vector2(5.0, 6.0)
const CREAM: Color = Color(0.961, 0.914, 0.800, 1.0)

var radius: float = 38.0
var _variant: int = 0
var _flash_timer: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_apply_shape()
	queue_redraw()


func setup(obs_radius: float, variant: int = 0) -> void:
	radius = clampf(obs_radius, 20.0, 72.0)
	_variant = posmod(variant, 3)
	if is_node_ready():
		_apply_shape()
	queue_redraw()


func _apply_shape() -> void:
	if collision_shape == null:
		return
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	collision_shape.shape = circle


func flash_hit(_hit_color: Color) -> void:
	_flash_timer = 0.18
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var tex: ImageTexture = PixelSprites.get_obstacle_sprite(_variant)
	var draw_dim: float = radius * 2.15
	var draw_size: Vector2 = Vector2(draw_dim, draw_dim)
	var half: Vector2 = draw_size * 0.5

	# Hard grounded shadow sitting firmly in desert sand
	draw_texture_rect(tex, Rect2(-half + SHADOW_OFFSET, draw_size), false, Color(0.106, 0.078, 0.060, 0.42))

	# Crisp pixel-art desert obstacle (bright cream-white tint on missile hit)
	var tint: Color = Color(1.6, 1.5, 1.3, 1.0) if _flash_timer > 0.0 else Color.WHITE
	if _flash_timer > 0.0:
		draw_circle(Vector2.ZERO, radius * 1.04, Color(CREAM.r, CREAM.g, CREAM.b, 0.55))
	draw_texture_rect(tex, Rect2(-half, draw_size), false, tint)
