class_name FloorData
extends Resource
## One floor of the tower. Files: res://data/floors/floor_NNN.tres.
## Adding a floor = a scene that inherits floors/base/base_floor.tscn + one of these.

@export var floor_number: int = 1
@export var display_name_key: String
@export var description_key: String
@export_file("*.tscn") var scene_path: String
@export var rating_rules: RatingRules
## Buffs that can be offered here. Empty = every buff.
@export var buff_pool: Array[BuffData] = []
@export var has_campfire: bool = true
## Reaching this floor stores a Save Point snapshot (floors 30, 60, 90).
@export var is_save_point: bool = false
## Gold for clearing the floor (x0.5 at 0% rating .. x1.5 at 100%).
@export var gold_reward: int = 20
## EXP for clearing the floor (x0.5 at 0% rating .. x1.5 at 100%).
@export var exp_reward: int = 40


func get_rules() -> RatingRules:
	return rating_rules if rating_rules else RatingRules.new()
