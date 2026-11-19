class_name PlayerState
extends State
## Base for player states: typed `player` access + shared action checks.

var player: Player:
	get: return actor as Player


## Checks combat/ability inputs in priority order and transitions if one fires.
## Returns true when the state changed (caller should stop processing).
func try_actions() -> bool:
	if Input.is_action_just_pressed(&"dash") and player.can_dash():
		transition_to(&"dash")
		return true
	for i in SkillComponent.SLOT_COUNT:
		if Input.is_action_just_pressed(SkillComponent.SLOT_ACTIONS[i]) and player.try_cast_skill(i):
			return true
	if Input.is_action_just_pressed(&"parry"):
		transition_to(&"parry")
		return true
	if Input.is_action_just_pressed(&"attack") and player.can_attack():
		transition_to(&"attack")
		return true
	if Input.is_action_pressed(&"block") and player.is_on_floor() and player.can_block():
		transition_to(&"block")
		return true
	if Input.is_action_just_pressed(&"interact") and player.is_on_floor() and player.try_interact():
		return false
	if Input.is_action_just_pressed(&"swap_weapon"):
		player.swap_weapon()
	return false


## Picks the right "free" state after an action ends.
func to_free_state() -> void:
	if not player.is_on_floor():
		transition_to(&"fall")
	elif Input.is_action_pressed(&"crouch"):
		transition_to(&"crouch")
	elif player.get_input_x() != 0.0:
		transition_to(&"run")
	else:
		transition_to(&"idle")
