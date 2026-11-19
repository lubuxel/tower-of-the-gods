class_name CharacterData
extends RefCounted
## Everything saved about one character (one save slot). Plain data + JSON.

const FORMAT_VERSION := 2
const ATTRIBUTE_IDS: Array[StringName] = [&"str", &"agi", &"int", &"luck"]
const SPENDABLE: Array[StringName] = [&"str", &"agi", &"int"]
const SKILL_SLOTS := 4

var slot: int = -1
var name: String = "Hero"
var difficulty_id: StringName = &"normal"
var primary: StringName = &"str"
var roll_tier: int = -1
## Rolled at creation (the "base" stats).
var base_attributes: Dictionary = {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
## Points spent at campfires.
var allocated: Dictionary = {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
var unspent_points: int = 0
var starting_weapon_ids: Array[StringName] = []
var weapon_ids: Array[StringName] = []
var current_floor: int = 1
var highest_floor: int = 1
var gold: int = 0
## buff id -> level
var buffs: Dictionary = {}
var skill_ids: Array[StringName] = []
## Skill ids in slots U, I, O, P ("" = empty).
var skill_slots: Array[StringName] = [&"", &"", &"", &""]
## attribute -> number of training milestones already rewarded
var training_claimed: Dictionary = {&"str": 0, &"agi": 0, &"int": 0}
## floor number (as String) -> snapshot dictionary, taken on first arrival.
var save_points: Dictionary = {}
var deaths: int = 0
var created_at: float = 0.0
var updated_at: float = 0.0
var play_time: float = 0.0


func is_rolled() -> bool:
	return roll_tier >= 0


## Creation finished (rolled + weapon picked).
func is_complete() -> bool:
	return is_rolled() and not weapon_ids.is_empty()


func get_attribute(id: StringName) -> int:
	var total := int(base_attributes.get(id, 0)) + int(allocated.get(id, 0))
	for buff_id in buffs:
		var b := DataRegistry.buff(buff_id)
		if b:
			total += int(b.attribute_bonus.get(id, 0)) * int(buffs[buff_id])
	return total


func get_attribute_points() -> Dictionary:
	var result := {}
	for id in ATTRIBUTE_IDS:
		result[id] = get_attribute(id)
	return result


func get_difficulty() -> DifficultyData:
	return DataRegistry.difficulty(difficulty_id)


# --- Campfire ----------------------------------------------------------------

func spend_point(attr: StringName) -> bool:
	if unspent_points <= 0 or attr not in SPENDABLE:
		return false
	unspent_points -= 1
	allocated[attr] = int(allocated.get(attr, 0)) + 1
	return true


## First attribute whose training milestone is reached but not yet rewarded.
func get_pending_training() -> StringName:
	for attr in SPENDABLE:
		var track := DataRegistry.training_track(attr)
		if track and track.milestones_reached(get_attribute(attr)) > int(training_claimed.get(attr, 0)):
			if not get_training_choices(attr).is_empty():
				return attr
	return &""


## Up to 3 not-yet-owned skills from an attribute's training pool.
func get_training_choices(attr: StringName) -> Array[SkillData]:
	var result: Array[SkillData] = []
	var track := DataRegistry.training_track(attr)
	if track == null:
		return result
	for s in track.skill_pool:
		if s.id not in skill_ids:
			result.append(s)
	return result.slice(0, 3)


func claim_training(attr: StringName, skill: SkillData) -> void:
	training_claimed[attr] = int(training_claimed.get(attr, 0)) + 1
	if skill:
		add_skill(skill)


# --- Buffs & skills ------------------------------------------------------------

func get_buff_level(id: StringName) -> int:
	return int(buffs.get(id, 0))


func can_take_buff(b: BuffData) -> bool:
	return get_buff_level(b.id) < b.max_level


func add_buff(b: BuffData) -> void:
	buffs[b.id] = mini(get_buff_level(b.id) + 1, b.max_level)
	if b.grants_skill:
		add_skill(b.grants_skill)


## Owns the skill and puts it in the first fitting empty slot.
func add_skill(s: SkillData) -> void:
	if s.id in skill_ids:
		return
	skill_ids.append(s.id)
	for i in SKILL_SLOTS:
		if skill_slots[i] == &"" and SkillComponent.fits_slot(s, i):
			skill_slots[i] = s.id
			return


func set_skill_slot(i: int, id: StringName) -> void:
	for j in SKILL_SLOTS:
		if skill_slots[j] == id:
			skill_slots[j] = &""
	skill_slots[i] = id


# --- Floors, death, save points ----------------------------------------------

func advance_floor() -> void:
	current_floor += 1
	highest_floor = maxi(highest_floor, current_floor)


func reach_save_point(floor_number: int) -> void:
	var key := str(floor_number)
	if not save_points.has(key):
		var snap := to_dict()
		snap.erase("save_points")
		save_points[key] = snap


func get_latest_save_point() -> int:
	var best := 0
	for k in save_points:
		best = maxi(best, int(k))
	return best


## Death: back to the latest Save Point snapshot, or to floor 1 with only the
## rolled stats and starting weapon. Gold loss depends on the difficulty.
func apply_death() -> void:
	deaths += 1
	var diff := get_difficulty()
	var loss := diff.death_gold_loss if diff else 0.3
	var kept_gold := int(gold * (1.0 - loss))
	var sp := get_latest_save_point()
	if sp > 0:
		var snap: Dictionary = save_points[str(sp)]
		_restore_progress(CharacterData.from_dict(snap))
		gold = kept_gold
		current_floor = sp
	else:
		allocated = {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
		unspent_points = 0
		buffs = {}
		skill_ids = []
		skill_slots = [&"", &"", &"", &""]
		training_claimed = {&"str": 0, &"agi": 0, &"int": 0}
		weapon_ids = starting_weapon_ids.duplicate() if not starting_weapon_ids.is_empty() else weapon_ids
		gold = 0
		current_floor = 1


func _restore_progress(from: CharacterData) -> void:
	allocated = from.allocated
	unspent_points = from.unspent_points
	buffs = from.buffs
	skill_ids = from.skill_ids
	skill_slots = from.skill_slots
	training_claimed = from.training_claimed
	weapon_ids = from.weapon_ids


# --- JSON --------------------------------------------------------------------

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
		"starting_weapon_ids": _ids_out(starting_weapon_ids),
		"weapon_ids": _ids_out(weapon_ids),
		"current_floor": current_floor,
		"highest_floor": highest_floor,
		"gold": gold,
		"buffs": _str_keys(buffs),
		"skill_ids": _ids_out(skill_ids),
		"skill_slots": _ids_out(skill_slots),
		"training_claimed": _str_keys(training_claimed),
		"save_points": save_points,
		"deaths": deaths,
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
	c.base_attributes = _name_keys(d.get("base_attributes", {}), ATTRIBUTE_IDS)
	c.allocated = _name_keys(d.get("allocated", {}), ATTRIBUTE_IDS)
	c.unspent_points = int(d.get("unspent_points", 0))
	c.weapon_ids = _ids_in(d.get("weapon_ids", []))
	c.starting_weapon_ids = _ids_in(d.get("starting_weapon_ids", d.get("weapon_ids", [])))
	c.current_floor = int(d.get("current_floor", 1))
	c.highest_floor = int(d.get("highest_floor", 1))
	c.gold = int(d.get("gold", 0))
	c.buffs = _name_keys(d.get("buffs", {}), [])
	c.skill_ids = _ids_in(d.get("skill_ids", []))
	var slots := _ids_in(d.get("skill_slots", []))
	slots.resize(SKILL_SLOTS)  # new entries are &""
	c.skill_slots = slots
	c.training_claimed = _name_keys(d.get("training_claimed", {}), SPENDABLE)
	c.save_points = d.get("save_points", {})
	c.deaths = int(d.get("deaths", 0))
	c.created_at = float(d.get("created_at", 0.0))
	c.updated_at = float(d.get("updated_at", 0.0))
	c.play_time = float(d.get("play_time", 0.0))
	return c


static func _str_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out


static func _name_keys(d: Dictionary, defaults: Array) -> Dictionary:
	var out := {}
	for k in defaults:
		out[k] = 0
	for k in d:
		out[StringName(k)] = int(d[k])
	return out


static func _ids_out(ids: Array) -> Array:
	return ids.map(func(id) -> String: return String(id))


static func _ids_in(arr: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for s in arr:
		out.append(StringName(str(s)))
	return out
