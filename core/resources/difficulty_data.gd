class_name DifficultyData
extends Resource
## One difficulty level. Files live in res://data/difficulty/.

enum ItemLoss { NONE, BAG, BAG_AND_EQUIPPED }

@export var id: StringName
@export var display_name_key: String
@export var order: int = 0

@export_group("Enemy scaling")
@export var enemy_hp_mult: float = 1.0
@export var enemy_damage_mult: float = 1.0
@export var enemy_speed_mult: float = 1.0
@export var enemy_armor_mult: float = 1.0
@export var projectile_speed_mult: float = 1.0
@export var spawn_count_mult: float = 1.0
## Bosses unlock more abilities at higher tiers.
@export var boss_skill_tier: int = 1

@export_group("Rewards")
## EXP from enemies and floor clears.
@export var exp_mult: float = 1.0
@export var rare_reward_mult: float = 1.0

@export_group("Death penalty (Save Point)")
@export_range(0.0, 1.0) var death_gold_loss: float = 0.3
@export var death_item_loss: ItemLoss = ItemLoss.NONE
