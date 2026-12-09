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
## Not used above this difficulty (a stronger version takes over).
@export_range(0, 3) var max_difficulty: int = 3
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
## The lunge flies straight at the player (dives of flyers), not sideways.
@export var lunge_aimed: bool = false
## At the start of the wind-up, blink to this offset behind the player
## (x away from where they face, y up). Zero = no teleport.
@export var teleport_behind: Vector2 = Vector2.ZERO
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
## Rain: drop the projectiles from above the player instead (spread over
## `spawn_area_width`, `spawn_height` px up, falling at `spawn_speed`).
@export var spawn_at_target: bool = false
@export var spawn_area_width: float = 180.0
@export var spawn_height: float = 220.0

@export_group("Summon")
## Enemies spawned next to the caster when the active phase starts.
@export var summon_scene: PackedScene
@export var summon_count: int = 2
## Not chosen while this many summons are still alive.
@export var summon_max: int = 4

@export_group("Combo")
## Starts right after this attack's recovery (pounce -> pounce -> pounce).
@export var chain: EnemyAttackData

@export_group("Frost")
## Leaves slippery ice (IcePatch) along the lunge.
@export var ice_trail: bool = false
## Freezes the ground around it at the active phase: chilling ice this wide.
@export var frost_patch_width: float = 0.0
## Calls up the arena blizzard (group "arena_blizzard").
@export var call_blizzard: bool = false

@export_group("Spells")
## Hitting the caster during the wind-up breaks the spell.
@export var interruptible: bool = false
## Wraps this many allies (nearest first) in an ice shield of `shield_hits`.
@export var shield_allies: int = 0
@export var shield_hits: int = 3
## Ice spikes erupting from the ground at / around the player.
@export var ground_spikes: int = 0
## Weakens the focus (Sacred Flame) by this fraction of its strength.
@export var focus_damage: float = 0.0

@export_group("Support")
## Allies in `heal_radius` move this much faster for `buff_time` s (howl).
@export var buff_allies_speed: float = 0.0
@export var buff_time: float = 4.0
## Heals allies (and itself) in `heal_radius` by this fraction of their max
## HP when the active phase starts. Only chosen while someone is hurt.
@export_range(0.0, 1.0) var heal_allies: float = 0.0
@export var heal_radius: float = 160.0
