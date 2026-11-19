class_name FloorObjective
extends Node
## One goal of a floor. The floor is cleared when every objective under the
## floor's "Objectives" node is complete. Subclass and call complete().

signal completed(objective: FloorObjective)
signal progress_changed(objective: FloorObjective)

var is_complete: bool = false
var is_active: bool = false
var floor_node: Node


func activate(p_floor: Node) -> void:
	floor_node = p_floor
	is_active = true
	_on_activate()


func complete() -> void:
	if is_complete:
		return
	is_complete = true
	progress_changed.emit(self)
	completed.emit(self)


## Short text for the HUD, e.g. "Defeat targets 1/3".
func get_text() -> String:
	return ""


func _on_activate() -> void:
	pass
