class_name DamageInfo
extends RefCounted
## Everything about one hit. Created by a Hitbox, read by a Hurtbox / HealthComponent.

enum Type { PHYSICAL, MAGIC, POISON, TRUE }

var amount: float = 0.0
var type: Type = Type.PHYSICAL
var source: Node = null
var is_crit: bool = false
var knockback: Vector2 = Vector2.ZERO
var stun_time: float = 0.0
var can_be_parried: bool = true
var can_be_blocked: bool = true
## Arrows/bolts: a parry deflects them instead of punishing the shooter.
var is_ranged: bool = false
## Traps (spikes, pits, arrow launchers): the dash's i-frames don't avoid it.
var ignores_dodge: bool = false
var status_effects: Array[StatusEffectData] = []


static func create(p_amount: float, p_source: Node = null, p_type: Type = Type.PHYSICAL) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = p_amount
	info.source = p_source
	info.type = p_type
	return info


func duplicate_info() -> DamageInfo:
	var copy := DamageInfo.new()
	copy.amount = amount
	copy.type = type
	copy.source = source
	copy.is_crit = is_crit
	copy.knockback = knockback
	copy.stun_time = stun_time
	copy.can_be_parried = can_be_parried
	copy.can_be_blocked = can_be_blocked
	copy.is_ranged = is_ranged
	copy.ignores_dodge = ignores_dodge
	copy.status_effects = status_effects.duplicate()
	return copy
