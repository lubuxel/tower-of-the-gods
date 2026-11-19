class_name PlayerBlockState
extends PlayerState
## Hold to block with a shield. Damage from the front drains stamina instead
## of HP (see Player._guard). Stamina does not regenerate while blocking.


func enter(_msg: Dictionary = {}) -> void:
	player.stamina.regen_paused = true


func exit() -> void:
	player.stamina.regen_paused = false


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta, player.current_weapon().block_move_mult, false)
	player.move_and_slide()
	if Input.is_action_just_pressed(&"parry"):
		transition_to(&"parry")
	elif not Input.is_action_pressed(&"block") or not player.can_block() or not player.is_on_floor():
		to_free_state()
