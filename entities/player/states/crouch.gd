extends PlayerState
## Smaller hitbox, slow crawl. Stays crouched under low ceilings.


func enter(_msg: Dictionary = {}) -> void:
	player.set_crouching(true)


func exit() -> void:
	player.set_crouching(false)


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta, player.crouch_speed_mult)
	player.move_and_slide()
	var can_stand := player.can_stand()
	if can_stand and try_actions():
		return
	if not player.is_on_floor():
		transition_to(&"fall")
	elif can_stand and player.try_jump():
		transition_to(&"jump")
	elif can_stand and not Input.is_action_pressed(&"crouch"):
		to_free_state()
