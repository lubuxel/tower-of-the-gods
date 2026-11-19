extends PlayerState
## Rising part of a jump. Releasing jump early cuts height (variable jump).

var _cut := false


func enter(_msg: Dictionary = {}) -> void:
	_cut = false


func physics_update(delta: float) -> void:
	if not _cut and not Input.is_action_pressed(&"jump") and player.velocity.y < 0.0:
		player.velocity.y *= player.jump_cut_mult
		_cut = true
	player.apply_gravity(delta)
	player.move_horizontal(delta)
	player.move_and_slide()
	if try_actions():
		return
	if player.try_jump():  # double jump
		_cut = false
	elif player.velocity.y >= 0.0:
		transition_to(&"fall")
