class_name BuffData
extends Resource
## A blessing from a god. Taking the same buff again raises its level
## (modifiers are multiplied by the level) up to max_level.

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }
const RARITY_KEYS := ["RARITY_COMMON", "RARITY_RARE", "RARITY_EPIC", "RARITY_LEGENDARY"]
const RARITY_COLORS := [Color("c8c8d0"), Color("6aa8ff"), Color("b38cff"), Color("ffb43a")]
## Base offer weights per rarity (LUCK raises the rare ones).
const RARITY_WEIGHTS := [60.0, 28.0, 10.0, 2.0]

@export var id: StringName
@export var god: GodData
@export var name_key: String
## Extra text for special effects (stat changes are listed automatically).
@export var description_key: String
@export var rarity: Rarity = Rarity.COMMON
@export var max_level: int = 3
## Stat bonuses per level.
@export var benefits: Array[StatModifier] = []
## The price (dark gods), per level.
@export var costs: Array[StatModifier] = []
## Permanent attribute points per level, e.g. { &"luck": 1 }.
@export var attribute_bonus: Dictionary[StringName, int] = {}
## Active skill granted (once).
@export var grants_skill: SkillData
## Hero weapon put in the bag when taken (once).
@export var grants_weapon: WeaponData
## Special behaviour (script extending BuffEffect).
@export var effect_script: Script


func is_dark() -> bool:
	return god != null and god.alignment == GodData.Alignment.DARK


func get_modifiers(level: int) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	for m in benefits + costs:
		var scaled := m
		if level > 1:
			scaled = StatModifier.create(m.stat, m.value * level if m.type != StatModifier.Type.MULTIPLY else pow(m.value, level), m.type)
		result.append(scaled)
	return result
