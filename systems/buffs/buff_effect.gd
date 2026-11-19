class_name BuffEffect
extends RefCounted
## Special behaviour of a buff that plain stat modifiers can't express.
## Created by Player when the buff is owned; detached when stats refresh.

var player: Player
var buff: BuffData
var level: int = 1


func attach(p_player: Player, p_buff: BuffData, p_level: int) -> void:
	player = p_player
	buff = p_buff
	level = p_level
	_on_attach()


func detach() -> void:
	_on_detach()
	player = null


## Called while computing attributes; may change the points dictionary.
func modify_attributes(_points: Dictionary) -> void:
	pass


func _on_attach() -> void:
	pass


func _on_detach() -> void:
	pass
