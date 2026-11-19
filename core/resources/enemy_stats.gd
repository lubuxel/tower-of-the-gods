class_name EnemyStats
extends Resource
## Base numbers of one enemy type (Normal difficulty). The floor multiplies
## them by the run's DifficultyData. Files: res://data/enemies/.

@export var id: StringName
@export var display_name_key: String
@export var max_hp: float = 100.0
@export var armor: float = 0.0
@export var damage: float = 10.0
@export var move_speed: float = 80.0
## Distance at which the enemy notices the player.
@export var aggro_range: float = 400.0
## Gold given to the player on kill.
@export var gold: int = 5
## EXP given to the player on kill.
@export var exp: int = 5
## Below this HP ratio the enemy enrages (0 = never).
@export_range(0.0, 1.0) var rage_threshold: float = 0.0
## Speed multiplier while enraged (move + attack).
@export var rage_speed_mult: float = 1.25
## Attack cooldown multiplier while enraged.
@export var rage_cooldown_mult: float = 0.7
