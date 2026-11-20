class_name WeaponData
extends ItemData
## One weapon template. Starting weapons: res://data/weapons/; Hero weapons
## (given by gods): res://data/hero_weapons/. Rarity and level live on the
## ItemInstance; ItemInstance.get_weapon() returns a scaled copy of this.

enum WeaponType { LONGSWORD, SWORD_SHIELD, SPEAR, HAMMER, BOW, STAFF, GREAT_SHIELD, GAUNTLET }
enum AttackKind { MELEE, PROJECTILE }

@export var weapon_type: WeaponType = WeaponType.LONGSWORD
## Attribute this weapon suits: +AFFINITY_BONUS damage when it is the primary.
@export var affinity: StringName = &"str"

@export_group("Attack")
@export var attack_kind: AttackKind = AttackKind.MELEE
@export var damage_type: DamageInfo.Type = DamageInfo.Type.PHYSICAL
@export var damage_mult: float = 1.0
## Damage multiplier per combo hit; its size is the combo length.
@export var combo_damage: Array[float] = [1.0, 1.1, 1.4]
## Per-hit differences (range, lunge, speed...), see ComboStep.
@export var combo_steps: Array[ComboStep] = []
## Seconds per swing at attack speed 1.0.
@export var attack_duration: float = 0.35
## Part of the swing (0..1) during which the hitbox is active.
@export_range(0.0, 1.0) var active_start: float = 0.3
@export_range(0.0, 1.0) var active_end: float = 0.6
@export var hitbox_size: Vector2 = Vector2(26, 18)
## Hitbox center relative to the player's feet, facing right.
@export var hitbox_offset: Vector2 = Vector2(18, -12)
## Forward push at the start of each swing (ground only).
@export var lunge_speed: float = 60.0
@export var knockback: float = 140.0
## Mana spent per swing/shot (staff).
@export var mana_cost: float = 0.0
## Applied to the target by the last hit of the combo (e.g. hammer stun).
@export var finisher_effects: Array[StatusEffectData] = []

@export_group("Projectile")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 360.0
@export var projectile_gravity: float = 0.0
@export var projectile_pierce: int = 1
## Part of the swing (0..1) when the projectile is released.
@export_range(0.0, 1.0) var fire_at: float = 0.5
@export var projectile_offset: Vector2 = Vector2(8, -13)

@export_group("Stamina")
@export var base_stamina_cost: float = 8.0
## Heavy weapons cost more stamina per swing (hammer 1.6, gauntlet 0.5...).
@export var stamina_weight: float = 1.0

@export_group("Block")
@export var can_block: bool = false
## Stamina spent per point of damage blocked.
@export var block_stamina_ratio: float = 1.0
## Movement speed multiplier while blocking.
@export var block_move_mult: float = 0.0


@export_group("Hero")
## "Hero" label: given by a god, usable only while every condition holds.
@export var is_hero: bool = false
@export var hero_conditions: Array[HeroCondition] = []
## Rarity a Hero weapon is granted at.
@export var hero_rarity: int = 3


func _init() -> void:
	slot = Slot.WEAPON


## Combo hit `n` (1-based); a default step when none is set.
func combo_step(n: int) -> ComboStep:
	var i := n - 1
	if i >= 0 and i < combo_steps.size() and combo_steps[i]:
		return combo_steps[i]
	return WeaponCombos.step(weapon_type, n)


## Attribute needed to equip a weapon of this level (lv20 -> 15).
static func required_attribute(level: int) -> int:
	return floori(level * 0.75)


func hero_usable(player: Player, c: CharacterData) -> bool:
	if not is_hero:
		return true
	for cond in hero_conditions:
		if not cond.is_met(player, c):
			return false
	return true


func is_ranged() -> bool:
	return attack_kind == AttackKind.PROJECTILE
