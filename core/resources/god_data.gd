class_name GodData
extends Resource
## A god that grants buffs. Dark gods give big power with a price.

enum Alignment { DIVINE, DARK }

@export var id: StringName
@export var name_key: String
@export var title_key: String
@export var order: int = 0
@export var alignment: Alignment = Alignment.DIVINE
@export var color: Color = Color.WHITE
## Relative chance to appear in an offer.
@export var base_weight: float = 10.0
## Extra weight per point of LUCK (Fate god grows a lot with luck).
@export var luck_weight: float = 0.0


func get_weight(luck: float) -> float:
	return maxf(base_weight + luck_weight * luck, 0.0)
