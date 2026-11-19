extends EnemyState


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.brake(delta)
	enemy.move_and_slide()
