class_name RarityData
extends Resource
## One item rarity: Junk -> Common -> Rare -> Unique -> Divine.
## Files: res://data/rarity/. "Hero" is a separate label (WeaponData.is_hero).

@export var id: StringName
@export var order: int = 0
@export var name_key: String
@export var color: Color = Color.WHITE
## Multiplies the item's base stats (and weapon damage).
@export var stat_mult: float = 1.0
## Number of random bonus lines (affixes).
@export var affix_count: int = 0
## Chance weight when rolling loot.
@export var weight: float = 1.0
## Each LUCK point multiplies the weight by (1 + luck_factor).
@export var luck_factor: float = 0.0
## Multiplies the item's base price.
@export var price_mult: float = 1.0


func weight_for(luck: int, rare_mult: float = 1.0) -> float:
	var w := weight * pow(1.0 + luck_factor, maxi(luck, 0))
	if order >= 2:
		w *= rare_mult
	return w
