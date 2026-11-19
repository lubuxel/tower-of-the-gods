extends Node
## State of the current run (the character being played).
## Filled in by character creation (phase 3) and saved by SaveManager.

const DIFFICULTY_DIR := "res://data/difficulty/"

var current_floor: int = 1
var difficulty: DifficultyData
var primary_attribute: StringName = &""


func load_difficulty(id: StringName) -> DifficultyData:
	var path := DIFFICULTY_DIR + String(id) + ".tres"
	if not ResourceLoader.exists(path):
		push_error("GameState: difficulty '%s' not found" % id)
		return null
	return load(path) as DifficultyData


func start_new_run(difficulty_id: StringName, primary: StringName) -> void:
	difficulty = load_difficulty(difficulty_id)
	primary_attribute = primary
	current_floor = 1
