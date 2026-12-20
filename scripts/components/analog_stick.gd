extends Control

var pos_vector: Vector2 = Vector2.ZERO
var knob_pos: Vector2 = Vector2.ZERO
var max_length: float = 60.0
var pressed: bool = false

func _ready() -> void:
	# Center the knob in the middle of our 150x150 control box
	knob_pos = size / 2

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			pressed = true
			update_joystick(event.position)
		else:
			# Snap back to center when released
			pressed = false
			knob_pos = size / 2
			pos_vector = Vector2.ZERO
			queue_redraw() # Forces the visuals to update
			
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and pressed:
		update_joystick(event.position)

func update_joystick(touch_pos: Vector2) -> void:
	var center = size / 2
	var vector = touch_pos - center
	
	# Clamp the distance so the knob doesn't leave the base circle
	if vector.length() > max_length:
		vector = vector.normalized() * max_length
		
	knob_pos = center + vector
	
	# This spits out a perfect -1.0 to 1.0 value that your player script can read!
	pos_vector = vector / max_length 
	queue_redraw()

# This built-in function draws the shapes with code! No PNGs required.
func _draw() -> void:
	var center = size / 2
	# Draw the dark, semi-transparent base circle
	draw_circle(center, max_length, Color(0.1, 0.1, 0.1, 0.5))
	# Draw the bright knob
	draw_circle(knob_pos, 25.0, Color(0.9, 0.9, 0.9, 0.8))
