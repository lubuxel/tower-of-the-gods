class_name PlayerParryState
extends PlayerState
## Parry window. Success is decided by Player._guard(); if no hit lands in
## the window the player whiffs and is briefly vulnerable.

var _timer := 0.0
var _succeeded := false


func enter(_msg: Dictionary = {}) -> void:
	_timer = player.parry_window
	_succeeded = false


func is_parrying() -> bool:
	return _timer > 0.0


func on_parry_success() -> void:
	_succeeded = true
	_timer = maxf(_timer, 0.15)  # short grace to catch multi-hits


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.brake(delta)
	player.move_and_slide()
	_timer -= delta
	if _timer <= 0.0:
		if _succeeded:
			to_free_state()
		else:
			transition_to(&"parrywhiff")
