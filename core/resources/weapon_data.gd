class_name WeaponData
extends Resource
## One weapon. Files live in res://data/weapons/.
## Phase 9 adds rarity, level, requirements and the Hero label on top of this.

enum WeaponType { LONGSWORD, SWORD_SHIELD, SPEAR, HAMMER, BOW, STAFF, GREAT_SHIELD, GAUNTLET }

@export var id: StringName
@export var display_name_key: String
@export var weapon_type: WeaponType = WeaponType.LONGSWORD

@export_group("Attack")
@export var damage_mult: float = 1.0
## Damage multiplier per combo hit; its size is the combo length.
@export var combo_damage: Array[float] = [1.0, 1.1, 1.4]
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
