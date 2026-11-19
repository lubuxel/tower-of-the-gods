class_name State
extends Node
## Base state. Override what you need. Call `transition_to()` to change state.
## `actor` is the entity being controlled (player, enemy, boss).

var state_machine: StateMachine
var actor: Node


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	state_machine.transition_to(state_name, msg)
