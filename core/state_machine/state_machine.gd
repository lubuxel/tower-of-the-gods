class_name StateMachine
extends Node
## Generic finite state machine. Child nodes extending State are the states;
## they are looked up by node name in lower case (e.g. "Idle" -> &"idle").

signal state_changed(from: StringName, to: StringName)

@export var initial_state: State
## Entity the states control. Defaults to this node's parent.
@export var actor: Node

var current_state: State
var states: Dictionary = {}


func _ready() -> void:
	if actor == null:
		actor = get_parent()
	for child in get_children():
		if child is State:
			states[StringName(child.name.to_lower())] = child
			child.state_machine = self
			child.actor = actor
	if initial_state == null and not states.is_empty():
		initial_state = states.values()[0]
	if initial_state:
		current_state = initial_state
		# Wait until the actor is fully ready before entering.
		if not actor.is_node_ready():
			await actor.ready
		current_state.enter()


func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)


func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	var key := StringName(String(state_name).to_lower())
	if not states.has(key):
		push_error("StateMachine: no state named '%s' on %s" % [state_name, actor.name])
		return
	var from := get_current_name()
	if current_state:
		current_state.exit()
	current_state = states[key]
	current_state.enter(msg)
	state_changed.emit(from, key)


func get_current_name() -> StringName:
	return StringName(current_state.name.to_lower()) if current_state else &""


func is_in(state_name: StringName) -> bool:
	return get_current_name() == StringName(String(state_name).to_lower())
