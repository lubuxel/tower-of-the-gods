extends PlayerState


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta)
	player.move_and_slide()
	if try_actions():
		return
	if player.try_jump():
		transition_to(&"jump")
	elif player.is_on_floor():
		to_free_state()
