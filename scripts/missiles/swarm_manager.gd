extends Node2D

func _ready() -> void:
	# The instant they spawn, the manager looks at their local visual positions
	for child in get_children():
		if child.is_in_group("mini_missile"):
			# We multiply by 3.0 to force them to spread out WIDER than how you placed them in the editor.
			child.formation_offset = child.position * 3.0 

func _process(_delta: float) -> void:
	# This constantly checks how many mini-missiles are left alive.
	if get_child_count() == 0:
		# Deletes the invisible container, freeing up the Spawner slot!
		queue_free()
