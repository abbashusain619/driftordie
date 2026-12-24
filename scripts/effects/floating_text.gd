extends Node2D

@onready var label: Label = $Label

var _initialized: bool = false
var _animated: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func setup(text: String, color: Color, font_size: int = 22) -> void:
	_initialized = true
	if label == null:
		label = $Label
	label.text = text
	UIThemeHelper.style_label(label, font_size, color, 2)
	_animate()


func _animate() -> void:
	if _animated:
		return
	_animated = true
	scale = Vector2(0.75, 0.75)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", position.y - 52.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.85).set_delay(0.18)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
