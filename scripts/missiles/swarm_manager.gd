extends Node2D


func _ready() -> void:
	var target: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	for child in get_children():
		if child.is_in_group("mini_missile"):
			child.formation_offset = child.position * 4.0
			if target != null:
				child.rotation = child.global_position.direction_to(target.global_position).angle()


func _process(_delta: float) -> void:
	if get_child_count() == 0:
		queue_free()
