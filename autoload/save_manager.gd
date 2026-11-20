extends Node
## Character save slots as JSON files in user://saves/.

signal slot_changed(slot: int)

const SLOT_COUNT := 3

## Overridable (tests use a separate folder).
var save_dir: String = "user://saves/"


func slot_path(slot: int) -> String:
	return save_dir.path_join("slot_%d.json" % slot)


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func save_character(c: CharacterData) -> bool:
	if (c.slot < 0 or c.slot >= SLOT_COUNT) and c.slot != ADMIN_SLOT:
		push_error("SaveManager: invalid slot %d" % c.slot)
		return false
	DirAccess.make_dir_recursive_absolute(save_dir)
	var now := Time.get_unix_time_from_system()
	if c.created_at <= 0.0:
		c.created_at = now
	c.updated_at = now
	# Write to a temp file first so a crash can't corrupt the save.
	var tmp := slot_path(c.slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write %s" % tmp)
		return false
	f.store_string(JSON.stringify(c.to_dict(), "\t"))
	f.close()
	var err := DirAccess.rename_absolute(tmp, slot_path(c.slot))
	slot_changed.emit(c.slot)
	return err == OK


func load_character(slot: int) -> CharacterData:
	if not has_save(slot):
		return null
	var text := FileAccess.get_file_as_string(slot_path(slot))
	var data = JSON.parse_string(text)
	if not data is Dictionary:
		push_error("SaveManager: corrupted save in slot %d" % slot)
		return null
	var c := CharacterData.from_dict(data)
	c.slot = slot
	return c


func delete_slot(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))
		slot_changed.emit(slot)


## Extra slot for the admin test character (outside the 3 player slots).
const ADMIN_SLOT := 9


## Slot with the most recently updated save, or -1.
func latest_slot() -> int:
	var best := -1
	var best_time := -1.0
	for i in SLOT_COUNT:
		var c := load_character(i)
		if c and c.updated_at > best_time:
			best = i
			best_time = c.updated_at
	return best


func first_empty_slot() -> int:
	for i in SLOT_COUNT:
		if not has_save(i):
			return i
	return -1
