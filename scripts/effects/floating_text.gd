extends Node2D

@onready var label: Label = $Label

var _initialized: bool = false


func _ready() -> void:
	if not _initialized:
		_animate()


func setup(text: String, color: Color, font_size: int = 22) -> void:
	_initialized = true
	if label == null:
		label = $Label
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.1, 0.95))
	label.add_theme_constant_override("outline_size", 5)
	_animate()


func _animate() -> void:
	scale = Vector2(0.75, 0.75)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", position.y - 52.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.85).set_delay(0.18)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
