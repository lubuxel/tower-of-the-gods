extends PlayerState
## Short burst in one of 8 directions with i-frames. Costs stamina.

var _timer := 0.0
var _dir := Vector2.ZERO


func enter(_msg: Dictionary = {}) -> void:
	AudioManager.play_sfx(&"dash", -3.0)
	var aim := InputManager.get_aim_direction()
	_dir = Vector2(signf(aim.x), signf(aim.y))
	if player.is_on_floor() and _dir.y > 0.0:
		_dir.y = 0.0  # can't dash into the ground
	if _dir == Vector2.ZERO:
		_dir = Vector2(player.facing, 0)
	_dir = _dir.normalized()
	player.update_facing(_dir.x)
	player.stamina.consume(player.stats.get_stat(Stat.DASH_STAMINA_COST))
	if not player.is_on_floor():
		player.air_dashes_left -= 1
	player.velocity = _dir * player.dash_speed
	player.dash_invulnerable = true
	_timer = player.dash_duration


func exit() -> void:
	player.dash_invulnerable = false
	player.dash_cooldown_timer = player.dash_cooldown
	player.velocity.x *= 0.5
	if player.velocity.y < 0.0:
		player.velocity.y *= 0.4


func physics_update(delta: float) -> void:
	player.velocity = _dir * player.dash_speed
	player.move_and_slide()
	_timer -= delta
	if _timer <= 0.0:
		to_free_state()
