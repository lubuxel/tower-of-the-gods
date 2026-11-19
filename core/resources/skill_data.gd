class_name SkillData
extends Resource
## An active skill (U / I / O, ultimate on P). Behaviour comes from
## `effect_script` (a SkillEffect) configured by `params`.

enum Source { GOD, TRAINING }

@export var id: StringName
@export var name_key: String
@export var description_key: String
@export var color: Color = Color.WHITE
@export var source: Source = Source.GOD
## Only fits the ultimate slot (P).
@export var is_ultimate: bool = false
@export var mana_cost: float = 10.0
@export var stamina_cost: float = 0.0
## Fraction of current HP paid to cast (blood skills).
@export var hp_cost_ratio: float = 0.0
@export var cooldown: float = 6.0
## Seconds the player is locked while casting.
@export var cast_time: float = 0.25
@export var effect_script: Script
## Effect settings, e.g. { "damage_mult": 2.0, "radius": 40 }.
@export var params: Dictionary = {}


func param(key: String, default: Variant) -> Variant:
	return params.get(key, default)
