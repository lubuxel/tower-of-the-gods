class_name ItemData
extends Resource
## Base of everything that goes in the bag: weapons, armour, accessories,
## potions. Item files are templates; what the player owns is an
## ItemInstance (template + rarity + level + random bonus lines).
## Folders: data/weapons (starting 8), data/hero_weapons, data/items,
## data/consumables.

enum Slot { WEAPON, HELMET, ARMOR, PANTS, SHOES, ACCESSORY, CONSUMABLE }

@export var id: StringName
@export var display_name_key: String
@export var description_key: String
@export var order: int = 0
@export var slot: Slot = Slot.WEAPON
## Price at level 1, Junk/Common; rarity and level raise it.
@export var base_price: int = 20
## Stats at level 1 (scaled by rarity and level).
@export var modifiers: Array[StatModifier] = []
## Attribute points while equipped, e.g. { &"luck": 1 } (not scaled).
@export var attribute_bonus: Dictionary[StringName, int] = {}

@export_group("Loot")
## Can appear in chests / shops.
@export var droppable: bool = true
## First floor where it can drop.
@export var min_floor: int = 1
@export var loot_weight: float = 1.0
## Placeholder icon colour.
@export var icon_color: Color = Color("c8c8d0")


func is_equipment() -> bool:
	return slot != Slot.CONSUMABLE
