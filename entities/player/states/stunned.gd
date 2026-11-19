extends PlayerState
## Can't act. Ends after `duration`, or when the stun status effect ends.

var _timer := 0.0
var _until_effect_ends := false


func enter(msg: Dictionary = {}) -> void:
	_timer = msg.get("duration", 0.0)
	_until_effect_ends = msg.get("until_effect_ends", false)


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.brake(delta)
	player.move_and_slide()
	_timer -= delta
	var effect_active := player.status_effects.is_stunned()
	if (_until_effect_ends and not effect_active) or (not _until_effect_ends and _timer <= 0.0 and not effect_active):
		to_free_state()
