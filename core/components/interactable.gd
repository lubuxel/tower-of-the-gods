class_name Interactable
extends Area2D
## Something the player can use with the interact key (campfire, chest,
## door, weapon rack...). Override _on_interact or connect `interacted`.

signal interacted(player: Node)

@export var prompt_key: String = "PROMPT_INTERACT"
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = 64
	collision_mask = 0
	monitoring = false


func interact(player: Node) -> void:
	if not enabled:
		return
	_on_interact(player)
	interacted.emit(player)


func _on_interact(_player: Node) -> void:
	pass


func get_prompt() -> String:
	return tr(prompt_key)
