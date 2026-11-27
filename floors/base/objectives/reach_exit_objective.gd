class_name ReachExitObjective
extends FloorObjective
## Complete when the player enters `exit_zone`.

@export var exit_zone: Area2D


func _on_activate() -> void:
	exit_zone.body_entered.connect(func(body: Node) -> void:
		if is_active and body is Player and _open():
			complete())
	if exit_zone.has_signal(&"opened"):
		exit_zone.opened.connect(_check_inside)
	_check_inside()


func _open() -> bool:
	return not exit_zone.has_method(&"is_open") or exit_zone.is_open()


func _check_inside() -> void:
	if not _open():
		return
	for body in exit_zone.get_overlapping_bodies():
		if body is Player:
			complete()


func get_text() -> String:
	if not is_complete and not _open():
		return tr("OBJ_EXIT_SEALED")
	return tr("OBJ_REACH_EXIT_DONE") if is_complete else tr("OBJ_REACH_EXIT")
