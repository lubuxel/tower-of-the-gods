extends PlayerState
## Penalty for a missed parry: ~0.3s with no actions.

var _timer := 0.0


func enter(_msg: Dictionary = {}) -> void:
	AudioManager.play_sfx(&"whiff", -4.0)
	_timer = player.parry_whiff_time


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.brake(delta)
	player.move_and_slide()
	_timer -= delta
	if _timer <= 0.0:
		to_free_state()
