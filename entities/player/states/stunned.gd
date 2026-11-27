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
	_struggle()
	var effect_active := player.status_effects.is_stunned()
	if (_until_effect_ends and not effect_active) or (not _until_effect_ends and _timer <= 0.0 and not effect_active):
		to_free_state()


## Frozen: every button press breaks the ice a little faster.
func _struggle() -> void:
	var pressed := false
	for action: StringName in [&"jump", &"attack", &"move_left", &"move_right", &"dash"]:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			pressed = true
	if not pressed:
		return
	for e: Dictionary in player.status_effects.get_active():
		var data: StatusEffectData = e.data
		if data.mash_to_break > 0.0:
			player.status_effects.shorten(data.id, data.mash_to_break)
			player.shake(1.0, 0.08)
