class_name AffixData
extends Resource
## One possible random bonus line on an item ("+12 HP", "+3% crit"...).
## Files: res://data/affixes/. Value is rolled in [min, max] then grows
## with the item level.

@export var id: StringName
## A Stat id; attributes (str/agi/int/luck) count as attribute points.
@export var stat: StringName
@export var type: StatModifier.Type = StatModifier.Type.FLAT
@export var min_value: float = 1.0
@export var max_value: float = 2.0
## +this fraction of the value per item level above 1.
@export var per_level: float = 0.05
## Integer values (attribute points, flat HP...).
@export var whole: bool = false
## Item slots it can roll on (empty = all equipment).
@export var slots: Array[ItemData.Slot] = []
@export var weight: float = 1.0


func is_attribute() -> bool:
	return stat in CharacterData.ATTRIBUTE_IDS


func fits(slot: ItemData.Slot) -> bool:
	return slots.is_empty() or slot in slots


func roll(level: int, rng: RandomNumberGenerator) -> float:
	var v := rng.randf_range(min_value, max_value) * (1.0 + per_level * (level - 1))
	return maxf(roundf(v), 1.0) if whole else snappedf(v, 0.001)
