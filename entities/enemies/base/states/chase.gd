extends EnemyState
## Walks toward the player and starts an attack when one fits the distance.

const THINK_TIME := 0.15
var _think := 0.0


func enter(_msg: Dictionary = {}) -> void:
	_think = randf_range(0.0, THINK_TIME)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	if enemy.get_target() == null:
		enemy.brake(delta)
		enemy.move_and_slide()
		transition_to(&"idle")
		return
	enemy.face_target()
	_think -= delta
	if _think <= 0.0:
		_think = THINK_TIME
		var a := enemy.choose_attack()
		if a:
			transition_to(&"attack", {"attack": a})
			return
	var dist := enemy.distance_to_target()
	if enemy.keep_distance > 0.0 and dist < enemy.keep_distance:
		# Back off (still facing the player); stand still against a wall.
		var away := -enemy.facing
		if enemy.is_on_wall() and signf(enemy.get_wall_normal().x) != away:
			enemy.brake(delta)
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, away * enemy.get_move_speed() * 0.8, 800.0 * delta)
	elif dist > enemy.preferred_range():
		enemy.velocity.x = move_toward(enemy.velocity.x, enemy.facing * enemy.get_move_speed(), 800.0 * delta)
	else:
		enemy.brake(delta)
	enemy.move_and_slide()
