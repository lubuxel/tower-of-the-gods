class_name AttributeData
extends Resource
## One attribute (STR / AGI / INT / LUCK). Each point adds `per_point`;
## if it is the character's primary attribute it also adds `primary_per_point`
## (base damage, and cooldown reduction for INT). Files: res://data/attributes/.

@export var id: StringName
@export var name_key: String
@export var description_key: String
@export var order: int = 0
@export var color: Color = Color.WHITE
@export var can_be_primary: bool = true
## False for LUCK: it only grows through special rewards.
@export var can_spend_points: bool = true
## FLAT amount added per attribute point, always.
@export var per_point: Array[StatModifier] = []
## FLAT amount added per point only when this is the primary attribute.
@export var primary_per_point: Array[StatModifier] = []
