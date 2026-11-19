class_name DataRegistry
## Loads every resource in a data folder (works in exported builds too).
## Results are cached; sorted by `order` if present, else by file name.

const ATTRIBUTES_DIR := "res://data/attributes/"
const WEAPONS_DIR := "res://data/weapons/"
const DIFFICULTY_DIR := "res://data/difficulty/"

static var _cache: Dictionary = {}


static func load_all(dir: String) -> Array:
	if _cache.has(dir):
		return _cache[dir]
	var result: Array = []
	for file in ResourceLoader.list_directory(dir):
		if file.ends_with("/"):
			continue
		var res := load(dir.path_join(file))
		if res:
			result.append(res)
	if not result.is_empty() and "order" in result[0]:
		result.sort_custom(func(a, b) -> bool: return a.order < b.order)
	_cache[dir] = result
	return result


static func find(dir: String, id: StringName) -> Resource:
	for res in load_all(dir):
		if res.id == id:
			return res
	return null


static func attributes() -> Array:
	return load_all(ATTRIBUTES_DIR)


static func attribute(id: StringName) -> AttributeData:
	return find(ATTRIBUTES_DIR, id) as AttributeData


static func weapons() -> Array:
	return load_all(WEAPONS_DIR)


static func weapon(id: StringName) -> WeaponData:
	return find(WEAPONS_DIR, id) as WeaponData


static func difficulties() -> Array:
	return load_all(DIFFICULTY_DIR)


static func difficulty(id: StringName) -> DifficultyData:
	return find(DIFFICULTY_DIR, id) as DifficultyData
