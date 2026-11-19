class_name DataRegistry
## Loads every resource in a data folder (works in exported builds too).
## Results are cached; sorted by `order` if present, else by file name.

const ATTRIBUTES_DIR := "res://data/attributes/"
const WEAPONS_DIR := "res://data/weapons/"
const DIFFICULTY_DIR := "res://data/difficulty/"
const GODS_DIR := "res://data/gods/"
const BUFFS_DIR := "res://data/buffs/"
const SKILLS_DIR := "res://data/skills/"
const TRAINING_DIR := "res://data/training/"
const FLOORS_DIR := "res://data/floors/"
const HERO_WEAPONS_DIR := "res://data/hero_weapons/"
const ITEMS_DIR := "res://data/items/"
const CONSUMABLES_DIR := "res://data/consumables/"
const AFFIXES_DIR := "res://data/affixes/"
const RARITY_DIR := "res://data/rarity/"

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
	elif not result.is_empty() and "floor_number" in result[0]:
		result.sort_custom(func(a, b) -> bool: return a.floor_number < b.floor_number)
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


static func gods() -> Array:
	return load_all(GODS_DIR)


static func buffs() -> Array:
	return load_all(BUFFS_DIR)


static func buff(id: StringName) -> BuffData:
	return find(BUFFS_DIR, id) as BuffData


static func skills() -> Array:
	return load_all(SKILLS_DIR)


static func skill(id: StringName) -> SkillData:
	return find(SKILLS_DIR, id) as SkillData


static func training_tracks() -> Array:
	return load_all(TRAINING_DIR)


static func training_track(attribute: StringName) -> TrainingTrack:
	for t: TrainingTrack in training_tracks():
		if t.attribute == attribute:
			return t
	return null


static func floors() -> Array:
	return load_all(FLOORS_DIR)


static func floor_data(number: int) -> FloorData:
	for f: FloorData in floors():
		if f.floor_number == number:
			return f
	return null


# --- Items ---------------------------------------------------------------------

static func rarities() -> Array:
	return load_all(RARITY_DIR)


static func rarity(order: int) -> RarityData:
	for r: RarityData in rarities():
		if r.order == order:
			return r
	return null


static func affixes() -> Array:
	return load_all(AFFIXES_DIR)


static func hero_weapons() -> Array:
	return load_all(HERO_WEAPONS_DIR)


static func consumables() -> Array:
	return load_all(CONSUMABLES_DIR)


static func consumable(id: StringName) -> ConsumableData:
	return find(CONSUMABLES_DIR, id) as ConsumableData


## Armour / accessories / weapons that can be rolled as loot.
static func equipment_templates() -> Array:
	return weapons() + load_all(ITEMS_DIR)


## Any item template by id (weapons, hero weapons, gear, potions).
static func item(id: StringName) -> ItemData:
	for dir in [WEAPONS_DIR, HERO_WEAPONS_DIR, ITEMS_DIR, CONSUMABLES_DIR]:
		var r := find(dir, id)
		if r:
			return r as ItemData
	return null
