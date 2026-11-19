extends PlayerState
## Knockback after taking a hit.

const DURATION := 0.25
var _timer := 0.0


func enter(msg: Dictionary = {}) -> void:
	_timer = DURATION
	player.velocity = msg.get("knockback", Vector2.ZERO)


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, 400.0 * delta)
	player.move_and_slide()
	_timer -= delta
	if _timer <= 0.0:
		to_free_state()
