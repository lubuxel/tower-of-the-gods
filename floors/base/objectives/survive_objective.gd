class_name SurviveObjective
extends FloorObjective
## Complete after surviving `duration` seconds once the challenge starts.

@export var duration: float = 30.0

var _left := 0.0


func _on_activate() -> void:
	_left = duration


func _process(delta: float) -> void:
	if is_active and not is_complete:
		_left -= delta
		if _left <= 0.0:
			complete()


func get_text() -> String:
	return tr("OBJ_SURVIVE") % ceili(maxf(_left, 0.0))
