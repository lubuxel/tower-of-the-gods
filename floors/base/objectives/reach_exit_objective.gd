class_name ReachExitObjective
extends FloorObjective
## Complete when the player enters `exit_zone`.

@export var exit_zone: Area2D


func _on_activate() -> void:
	exit_zone.body_entered.connect(func(body: Node) -> void:
		if is_active and body is Player:
			complete())
	for body in exit_zone.get_overlapping_bodies():
		if body is Player:
			complete()


func get_text() -> String:
	return tr("OBJ_REACH_EXIT_DONE") if is_complete else tr("OBJ_REACH_EXIT")
