class_name HealthComponent
extends PoolComponent
## HP pool with armor and invulnerability. Emits `died` once when HP hits 0.

signal damaged(info: DamageInfo, final_amount: float)
signal healed(amount: float)
signal died
## HP reached `floor_value` (only while it is above 0): a boss's bar ran out
## but the fight goes on (another bar, a phase change) - it does not die.
signal floor_reached

## Flat armor. Damage reduction = armor / (armor + ARMOR_CONSTANT).
@export var armor: float = 0.0
const ARMOR_CONSTANT := 100.0

var invulnerable: bool = false
var is_dead: bool = false
## While > 0, damage never takes HP below this (see floor_reached).
var floor_value: float = 0.0


## Returns the damage actually dealt (after armor).
func take_damage(info: DamageInfo) -> float:
	if is_dead or invulnerable or info.amount <= 0.0:
		return 0.0
	var final_amount := calculate_damage(info)
	if floor_value > 0.0:
		final_amount = minf(final_amount, maxf(value - floor_value, 0.0))
	_regen_cooldown = regen_delay
	_set_value(value - final_amount)
	damaged.emit(info, final_amount)
	if floor_value > 0.0:
		if value <= floor_value:
			floor_reached.emit()
		return final_amount
	if value <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
	return final_amount


func calculate_damage(info: DamageInfo) -> float:
	match info.type:
		DamageInfo.Type.TRUE, DamageInfo.Type.POISON:
			return info.amount
		_:
			var reduction := armor / (armor + ARMOR_CONSTANT) if armor > 0.0 else 0.0
			return info.amount * (1.0 - reduction)


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	restore(amount)
	healed.emit(amount)


func revive(ratio: float = 1.0) -> void:
	is_dead = false
	_set_value(max_value * ratio)


func tick(delta: float) -> void:
	if not is_dead:
		super.tick(delta)
