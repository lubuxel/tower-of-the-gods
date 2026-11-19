extends PlayerState


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta)
	player.move_and_slide()
	if try_actions():
		return
	if not player.is_on_floor():
		transition_to(&"fall")
	elif player.try_jump():
		transition_to(&"jump")
	elif Input.is_action_pressed(&"crouch"):
		transition_to(&"crouch")
	elif player.get_input_x() == 0.0:
		transition_to(&"idle")
