extends EnemyState
## Short flinch (only enemies with flinch_on_hit).

var _timer := 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = 0.25


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.brake(delta, 500.0)
	enemy.move_and_slide()
	_timer -= delta
	if _timer <= 0.0:
		transition_to(&"chase")
