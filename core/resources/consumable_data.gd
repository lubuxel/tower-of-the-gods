class_name ConsumableData
extends ItemData
## Potions. Stack in CharacterData.consumables (id -> count).

## Fraction of max HP / mana restored instantly.
@export var heal_ratio: float = 0.0
@export var mana_ratio: float = 0.0
## Input action that drinks it in game (e.g. &"potion_hp").
@export var action: StringName


func _init() -> void:
	slot = Slot.CONSUMABLE
