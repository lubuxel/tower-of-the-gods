class_name StatModifier
extends Resource
## One change to one stat. Buffs, equipment and status effects are lists of these.
## Final stat = (base + sum(FLAT)) * (1 + sum(PERCENT_ADD)) * product(MULTIPLY)

enum Type { FLAT, PERCENT_ADD, MULTIPLY }

@export var stat: StringName
@export var type: Type = Type.FLAT
## FLAT: +value. PERCENT_ADD: 0.2 = +20%. MULTIPLY: 1.5 = x1.5
@export var value: float = 0.0


static func create(p_stat: StringName, p_value: float, p_type: Type = Type.FLAT) -> StatModifier:
	var m := StatModifier.new()
	m.stat = p_stat
	m.value = p_value
	m.type = p_type
	return m
