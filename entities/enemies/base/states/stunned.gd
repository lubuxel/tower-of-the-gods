extends EnemyState
## Can't act while a stun status (parry, wall crash...) lasts.


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.brake(delta, 500.0)
	enemy.move_and_slide()
	if not enemy.status_effects.is_stunned():
		transition_to(&"chase")
