extends Node
## The run currently being played: which character, which floor.
## Scenes read GameState.character; SaveManager persists it.

## Shown when the character's floor has no scene yet (end of built content).
const TOWER_END_SCENE := "res://ui/tower_end/tower_end.tscn"
const CREATION_SCENE := "res://ui/character_creation/character_creation.tscn"

var character: CharacterData
## Slot chosen on the slot screen for a character being created.
var pending_slot: int = -1
## Tests turn this off so floor transitions don't replace the test scene.
var scene_changes_enabled: bool = true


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
		enter_current_floor()
	else:
		pending_slot = slot
		get_tree().change_scene_to_file(CREATION_SCENE)


func create_in_slot(slot: int) -> void:
	character = null
	pending_slot = slot
	get_tree().change_scene_to_file(CREATION_SCENE)


func start_run(c: CharacterData) -> void:
	character = c
	if c.starting_weapon_ids.is_empty():
		c.starting_weapon_ids = c.weapon_ids.duplicate()
	if c.get_equipped_weapons().is_empty():
		c.ensure_equipment()
		c.add_consumable(&"hp_potion", 2)  # starting kit
	save()
	InputManager.disable_text_input()
	enter_current_floor()


## Loads the scene of the character's current floor.
func enter_current_floor() -> void:
	get_tree().paused = false
	if not scene_changes_enabled:
		return
	var fd := DataRegistry.floor_data(character.current_floor) if character else null
	if fd and ResourceLoader.exists(fd.scene_path):
		get_tree().change_scene_to_file(fd.scene_path)
	else:
		get_tree().change_scene_to_file(TOWER_END_SCENE)


func save() -> void:
	if character:
		SaveManager.save_character(character)


func _process(delta: float) -> void:
	if character and not get_tree().paused:
		character.play_time += delta
