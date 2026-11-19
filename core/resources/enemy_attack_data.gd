class_name EnemyAttackData
extends Resource
## One enemy attack: wind-up (telegraph) -> active (hitbox / movement /
## projectiles) -> recovery. Reused by every melee enemy and boss.

@export var id: StringName
## Relative chance among the attacks usable right now.
@export var weight: float = 1.0
@export var cooldown: float = 2.0
@export var min_range: float = 0.0
@export var max_range: float = 50.0
## Only used on this difficulty or harder (0 Easy .. 3 Hell).
@export_range(0, 3) var min_difficulty: int = 0
## Only used while enraged.
@export var rage_only: bool = false

@export_group("Timing")
@export var windup: float = 0.5
@export var active: float = 0.15
@export var recovery: float = 0.5

@export_group("Hit")
@export var damage_mult: float = 1.0
@export var knockback: float = 200.0
@export var can_be_parried: bool = true
@export var can_be_blocked: bool = true
@export var status_effect: StatusEffectData
@export var damage_type: DamageInfo.Type = DamageInfo.Type.PHYSICAL
## Melee hitbox (zero size = no melee hit), facing right, from the feet.
@export var hitbox_size: Vector2 = Vector2(36, 24)
@export var hitbox_offset: Vector2 = Vector2(22, -14)

@export_group("Movement")
## Forward speed during the active phase (charges, lunges).
@export var lunge_speed: float = 0.0
## Stops when hitting a wall and stuns itself this long (0 = no).
@export var wall_stun: float = 0.0
## Jumps at the player; the active phase lasts until landing.
@export var leap: bool = false
@export var leap_height: float = 90.0

@export_group("Projectiles")
@export var spawn_scene: PackedScene
## Spawn when the active phase starts, or on landing for leaps.
@export var spawn_count: int = 1
@export var spawn_both_sides: bool = false
@export var spawn_speed: float = 200.0
@export var spawn_gravity: float = 0.0
@export var spawn_offset: Vector2 = Vector2(16, 0)
@export var spawn_damage_mult: float = 1.0
## Aim projectiles at the player instead of straight ahead.
@export var spawn_aimed: bool = false
@export var spawn_spread_deg: float = 0.0
@export var spawn_pierce: int = 99

@export_group("Support")
## Heals allies (and itself) in `heal_radius` by this fraction of their max
## HP when the active phase starts. Only chosen while someone is hurt.
@export_range(0.0, 1.0) var heal_allies: float = 0.0
@export var heal_radius: float = 160.0
