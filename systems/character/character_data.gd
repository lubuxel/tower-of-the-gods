class_name CharacterData
extends RefCounted
## Everything saved about one character (one save slot). Plain data + JSON.

const FORMAT_VERSION := 1
const ATTRIBUTE_IDS: Array[StringName] = [&"str", &"agi", &"int", &"luck"]

var slot: int = -1
var name: String = "Hero"
var difficulty_id: StringName = &"normal"
var primary: StringName = &"str"
var roll_tier: int = -1
## Rolled at creation (the "base" stats).
var base_attributes: Dictionary = {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
## Points spent later (campfire) and bonus LUCK from special rewards.
var allocated: Dictionary = {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
var unspent_points: int = 0
var weapon_ids: Array[StringName] = []
var current_floor: int = 1
var highest_floor: int = 1
var gold: int = 0
var buff_ids: Array[StringName] = []
var skill_ids: Array[StringName] = []
## Snapshot of this character the first time each Save Point was reached.
var save_point: Dictionary = {}
var created_at: float = 0.0
var updated_at: float = 0.0
var play_time: float = 0.0


func is_rolled() -> bool:
	return roll_tier >= 0


## Creation finished (rolled + weapon picked).
func is_complete() -> bool:
	return is_rolled() and not weapon_ids.is_empty()


func get_attribute(id: StringName) -> int:
	return int(base_attributes.get(id, 0)) + int(allocated.get(id, 0))


func get_attribute_points() -> Dictionary:
	var result := {}
	for id in ATTRIBUTE_IDS:
		result[id] = get_attribute(id)
	return result


func get_difficulty() -> DifficultyData:
	return DataRegistry.difficulty(difficulty_id)


func to_dict() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"slot": slot,
		"name": name,
		"difficulty_id": String(difficulty_id),
		"primary": String(primary),
		"roll_tier": roll_tier,
		"base_attributes": _str_keys(base_attributes),
		"allocated": _str_keys(allocated),
		"unspent_points": unspent_points,
		"weapon_ids": weapon_ids.map(func(id: StringName) -> String: return String(id)),
		"current_floor": current_floor,
		"highest_floor": highest_floor,
		"gold": gold,
		"buff_ids": buff_ids.map(func(id: StringName) -> String: return String(id)),
		"skill_ids": skill_ids.map(func(id: StringName) -> String: return String(id)),
		"save_point": save_point,
		"created_at": created_at,
		"updated_at": updated_at,
		"play_time": play_time,
	}


static func from_dict(d: Dictionary) -> CharacterData:
	var c := CharacterData.new()
	c.slot = int(d.get("slot", -1))
	c.name = str(d.get("name", "Hero"))
	c.difficulty_id = StringName(d.get("difficulty_id", "normal"))
	c.primary = StringName(d.get("primary", "str"))
	c.roll_tier = int(d.get("roll_tier", -1))
	c.base_attributes = _name_keys(d.get("base_attributes", {}))
	c.allocated = _name_keys(d.get("allocated", {}))
	c.unspent_points = int(d.get("unspent_points", 0))
	c.weapon_ids.assign(d.get("weapon_ids", []).map(func(s: String) -> StringName: return StringName(s)))
	c.current_floor = int(d.get("current_floor", 1))
	c.highest_floor = int(d.get("highest_floor", 1))
	c.gold = int(d.get("gold", 0))
	c.buff_ids.assign(d.get("buff_ids", []).map(func(s: String) -> StringName: return StringName(s)))
	c.skill_ids.assign(d.get("skill_ids", []).map(func(s: String) -> StringName: return StringName(s)))
	c.save_point = d.get("save_point", {})
	c.created_at = float(d.get("created_at", 0.0))
	c.updated_at = float(d.get("updated_at", 0.0))
	c.play_time = float(d.get("play_time", 0.0))
	return c


static func _str_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out


static func _name_keys(d: Dictionary) -> Dictionary:
	var out := {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
	for k in d:
		out[StringName(k)] = int(d[k])
	return out
