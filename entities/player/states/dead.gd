extends PlayerState


func enter(_msg: Dictionary = {}) -> void:
	player.hitbox.deactivate()
	player.hurtbox.enabled = false
	player.velocity.x = 0.0


func exit() -> void:
	player.hurtbox.enabled = true


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.brake(delta)
	player.move_and_slide()
