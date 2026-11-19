extends Node
## The run currently being played: which character, which floor.
## Scenes read GameState.character; SaveManager persists it.

## Where a loaded / new run starts. Phase 4 replaces this with the floor flow.
const RUN_SCENE := "res://floors/test_room/test_room.tscn"
const CREATION_SCENE := "res://ui/character_creation/character_creation.tscn"

var character: CharacterData
## Slot chosen on the slot screen for a character being created.
var pending_slot: int = -1


var difficulty: DifficultyData:
	get: return character.get_difficulty() if character else null


func load_difficulty(id: StringName) -> DifficultyData:
	return DataRegistry.difficulty(id)


## Loads a slot and enters the game (or finishes creation if incomplete).
func continue_slot(slot: int) -> void:
	var c := SaveManager.load_character(slot)
	if c == null:
		return
	character = c
	InputManager.disable_text_input()
	if c.is_complete():
		get_tree().change_scene_to_file(RUN_SCENE)
	else:
		pending_slot = slot
		get_tree().change_scene_to_file(CREATION_SCENE)


func create_in_slot(slot: int) -> void:
	character = null
	pending_slot = slot
	get_tree().change_scene_to_file(CREATION_SCENE)


func start_run(c: CharacterData) -> void:
	character = c
	save()
	InputManager.disable_text_input()
	get_tree().change_scene_to_file(RUN_SCENE)


func save() -> void:
	if character:
		SaveManager.save_character(character)


func _process(delta: float) -> void:
	if character and not get_tree().paused:
		character.play_time += delta
