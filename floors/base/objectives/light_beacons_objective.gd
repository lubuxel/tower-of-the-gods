class_name LightBeaconsObjective
extends FloorObjective
## Complete when enough beacons (Brazier with `beacon`) inside the floor are
## lit. How many: `required` per difficulty (Easy .. Hell), capped at the
## number of beacons.

@export var required: Array[int] = [2, 3, 3, 3]

var _need := 3


func _beacons() -> Array:
	return floor_node.get_tree().get_nodes_in_group(&"beacon").filter(func(n: Node) -> bool: return floor_node.is_ancestor_of(n))


func _on_activate() -> void:
	var d := GameState.difficulty
	var beacons := _beacons()
	_need = mini(required[clampi(d.order if d else 1, 0, required.size() - 1)], beacons.size())
	for b: Brazier in beacons:
		b.lit_changed.connect(func(_b: Brazier) -> void: _check())
	_check()


func lit_count() -> int:
	return _beacons().filter(func(b: Brazier) -> bool: return b.lit).size()


func needed() -> int:
	return _need


func _check() -> void:
	progress_changed.emit(self)
	if lit_count() >= _need:
		complete()


func get_text() -> String:
	return tr("OBJ_LIGHT_BEACONS") % [mini(lit_count(), _need), _need]
