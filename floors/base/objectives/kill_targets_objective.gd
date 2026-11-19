class_name KillTargetsObjective
extends FloorObjective
## Complete when every node in `target_group` (inside the floor) has died.
## Targets need a HealthComponent child.

@export var target_group: StringName = &"floor_target"

var _total := 0
var _killed := 0


func _on_activate() -> void:
	var targets := floor_node.get_tree().get_nodes_in_group(target_group).filter(func(n: Node) -> bool: return floor_node.is_ancestor_of(n))
	_total = targets.size()
	for t in targets:
		var hp := Components.find(t, HealthComponent) as HealthComponent
		if hp == null:
			_total -= 1
			continue
		if hp.is_dead:
			_killed += 1
		else:
			hp.died.connect(_on_target_died, CONNECT_ONE_SHOT)
	_check()


func _on_target_died() -> void:
	_killed += 1
	progress_changed.emit(self)
	_check()


func _check() -> void:
	if _killed >= _total:
		complete()


func get_text() -> String:
	return tr("OBJ_KILL_TARGETS") % [_killed, _total]
