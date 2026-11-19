class_name StaminaComponent
extends PoolComponent
## Stamina for dash, attacks and blocking. Pauses regen briefly after use.


func _init() -> void:
	regen_per_sec = 25.0
	regen_delay = 0.6
