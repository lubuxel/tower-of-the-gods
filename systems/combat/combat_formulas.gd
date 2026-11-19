class_name CombatFormulas
## Shared combat math. Every tuning number lives here or in data files.

enum ParryResult { NONE, COUNTERED, EXECUTED, STUNNED }

const PARRY_STUN := preload("res://data/status_effects/parry_stun.tres")
## Normal enemies below this HP ratio are executed by a parry.
const PARRY_EXECUTE_THRESHOLD := 0.5
## Damage = defender base damage x this.
const PARRY_BOSS_COUNTER_MULT := 2.0
const PARRY_STUN_DAMAGE_MULT := 3.0


## 0 = pure AGI, 1 = pure STR. 0.5 when both are 0.
static func str_ratio(stats: StatsComponent) -> float:
	var s := stats.get_stat(Stat.STR)
	var a := stats.get_stat(Stat.AGI)
	return 0.5 if s + a <= 0.0 else s / (s + a)


## High STR / low AGI = more stamina per swing; the reverse = less.
static func attack_stamina_cost(stats: StatsComponent, weapon: WeaponData) -> float:
	return weapon.base_stamina_cost * weapon.stamina_weight * (0.6 + 0.8 * str_ratio(stats))


## High STR = harder hits (x1.15), high AGI = lighter hits (x0.85).
static func str_agi_damage_mult(stats: StatsComponent) -> float:
	return 0.85 + 0.30 * str_ratio(stats)


## Applies the parry outcome to the attacker:
##   boss          -> counter damage
##   HP < 50%      -> executed
##   otherwise     -> stunned + heavy damage
static func resolve_parry(defender: Node, attacker: Node, defender_base_damage: float) -> ParryResult:
	var hp := Components.find(attacker, HealthComponent) as HealthComponent
	if hp == null or hp.is_dead:
		return ParryResult.NONE
	if attacker.is_in_group(&"boss"):
		hp.take_damage(DamageInfo.create(defender_base_damage * PARRY_BOSS_COUNTER_MULT, defender, DamageInfo.Type.TRUE))
		return ParryResult.COUNTERED
	if hp.get_ratio() < PARRY_EXECUTE_THRESHOLD:
		hp.take_damage(DamageInfo.create(hp.value + 1.0, defender, DamageInfo.Type.TRUE))
		return ParryResult.EXECUTED
	var fx := Components.find(attacker, StatusEffectComponent) as StatusEffectComponent
	if fx:
		fx.apply(PARRY_STUN, defender)
	hp.take_damage(DamageInfo.create(defender_base_damage * PARRY_STUN_DAMAGE_MULT, defender, DamageInfo.Type.TRUE))
	return ParryResult.STUNNED
