class_name StatRollTier
extends Resource
## One outcome of the starting stat roll.

@export var name_key: String
@export var color: Color = Color.WHITE
## Probability 0..1. The last tier of a table is the fallback (gets the rest).
@export var chance: float = 0.0
## STR + AGI + INT total.
@export var total_points: int = 8
@export var luck_min: int = 1
@export var luck_max: int = 1
