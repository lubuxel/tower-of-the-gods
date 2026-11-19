class_name StatBlock
extends Resource
## A set of base stat values plus optional caps.

@export var stats: Dictionary[StringName, float] = {}
## Upper limits applied after attributes (e.g. cooldown_reduction 0.4).
@export var caps: Dictionary[StringName, float] = {}
