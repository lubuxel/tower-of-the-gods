extends EnemyState
## Waits until the player comes into range.


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.brake(delta)
	enemy.move_and_slide()
	if enemy.is_target_in_aggro():
		transition_to(&"chase")
