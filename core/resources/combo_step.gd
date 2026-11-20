class_name ComboStep
extends Resource
## How one hit of a weapon combo differs from the weapon's base swing.
## WeaponData.combo_steps[i] is hit i+1; a missing entry = base swing.
## Animation: art/sprites/player/attack_<weapon>_<n>.png.

## Swing length x this (finishers are slower, jabs faster).
@export var duration_mult: float = 1.0
## Forward push x this (0 = stand still).
@export var lunge_mult: float = 1.0
## Hitbox size x this, then moved by `hitbox_shift` (facing right).
@export var hitbox_scale: Vector2 = Vector2.ONE
@export var hitbox_shift: Vector2 = Vector2.ZERO
@export var knockback_mult: float = 1.0
## Active window override (0..1 of the swing); < 0 keeps the weapon's.
@export var active_start: float = -1.0
@export var active_end: float = -1.0
## Ranged weapons: projectiles fired by this hit (spread a little).
@export var projectile_count: int = 1
@export var projectile_pierce_bonus: int = 0
@export var projectile_speed_mult: float = 1.0
