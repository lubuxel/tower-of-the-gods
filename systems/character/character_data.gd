class_name CharacterData
extends RefCounted
## Everything saved about one character (one save slot). Plain data + JSON.

const FORMAT_VERSION := 3
const ATTRIBUTE_IDS: Array[StringName] = [&"str", &"agi", &"int", &"luck"]
const SPENDABLE: Array[StringName] = [&"str", &"agi", &"int"]
const SKILL_SLOTS := 4
const BAG_SIZE := 24
## Each level: +1 stat point, and these to max HP / stamina.
const LEVEL_HP := 5.0
const LEVEL_STAMINA := 3.0
## Equipment slot -> item slot type. 2 weapons (swap with Q), 4 accessories.
const EQUIP_SLOTS := {
	&"weapon_1": ItemData.Slot.WEAPON, &"weapon_2": ItemData.Slot.WEAPON,
	&"helmet": ItemData.Slot.HELMET, &"armor": ItemData.Slot.ARMOR,
	&"pants": ItemData.Slot.PANTS, &"shoes": ItemData.Slot.SHOES,
	&"acc_1": ItemData.Slot.ACCESSORY, &"acc_2": ItemData.Slot.ACCESSORY,
	&"acc_3": ItemData.Slot.ACCESSORY, &"acc_4": ItemData.Slot.ACCESSORY,
}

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
## Weapon chosen at creation; turned into equipped items by ensure_equipment().
var weapon_ids: Array[StringName] = []
## Equipment slot -> ItemInstance (missing = empty).
var equipment: Dictionary = {}
## The bag (max BAG_SIZE).
var inventory: Array[ItemInstance] = []
## Potions: consumable id -> count.
var consumables: Dictionary = {}
## Chests opened on the current floor (cleared when the floor changes).
var opened_chests: Array[String] = []
## Merchant stock indices bought on the current floor.
var shop_bought: Array[int] = []
var level: int = 1
## EXP towards the next level.
var exp: int = 0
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
	return is_rolled() and (not weapon_ids.is_empty() or not get_equipped_weapons().is_empty())


## Attribute total. Equipment bonuses count unless `with_equipment` is false
## (weapon requirements ignore gear, so an item can't unlock itself).
func get_attribute(id: StringName, with_equipment: bool = true) -> int:
	var total := int(base_attributes.get(id, 0)) + int(allocated.get(id, 0))
	for buff_id in buffs:
		var b := DataRegistry.buff(buff_id)
		if b:
			total += int(b.attribute_bonus.get(id, 0)) * int(buffs[buff_id])
	if with_equipment:
		for it: ItemInstance in equipment.values():
			total += int(it.get_attribute_bonus().get(id, 0))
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
	var first_time := not buffs.has(b.id)
	buffs[b.id] = mini(get_buff_level(b.id) + 1, b.max_level)
	if b.grants_skill:
		add_skill(b.grants_skill)
	if b.grants_weapon and first_time:
		# A god's gift is never lost to a full bag: second weapon slot, else bag.
		var it := ItemInstance.create(b.grants_weapon, b.grants_weapon.hero_rarity, level)
		if not equipment.has(&"weapon_2"):
			equipment[&"weapon_2"] = it
		else:
			inventory.append(it)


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


# --- Level -------------------------------------------------------------------

## EXP needed to go from `lv` to `lv + 1`: 50, 81, 114, 149, 186...
static func exp_to_next(lv: int) -> int:
	return 50 + 30 * (lv - 1) + (lv - 1) * (lv - 1)


## Adds EXP (times the difficulty's exp_mult). Returns levels gained.
func add_exp(amount: int, apply_difficulty: bool = true) -> int:
	if amount <= 0:
		return 0
	var diff := get_difficulty()
	if apply_difficulty and diff:
		amount = maxi(1, roundi(amount * diff.exp_mult))
	exp += amount
	var gained := 0
	while exp >= exp_to_next(level):
		exp -= exp_to_next(level)
		level += 1
		unspent_points += 1
		gained += 1
	return gained


## Bonus stats from the level (applied by the Player).
func get_level_modifiers() -> Array[StatModifier]:
	var out: Array[StatModifier] = []
	if level > 1:
		out.append(StatModifier.create(Stat.MAX_HP, LEVEL_HP * (level - 1)))
		out.append(StatModifier.create(Stat.MAX_STAMINA, LEVEL_STAMINA * (level - 1)))
	return out


# --- Items -------------------------------------------------------------------

## Old saves / new characters: equip the chosen starting weapon(s).
func ensure_equipment() -> void:
	if not get_equipped_weapons().is_empty():
		return
	var slots := [&"weapon_1", &"weapon_2"]
	for i in mini(weapon_ids.size(), 2):
		var w := DataRegistry.item(weapon_ids[i])
		if w:
			equipment[slots[i]] = ItemInstance.create(w, 0, 1)


func get_equipped_weapons() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for s in [&"weapon_1", &"weapon_2"]:
		if equipment.has(s):
			out.append(equipment[s])
	return out


func get_equipped(slot: StringName) -> ItemInstance:
	return equipment.get(slot)


func is_bag_full() -> bool:
	return inventory.size() >= BAG_SIZE


func add_item(it: ItemInstance) -> bool:
	if it == null or is_bag_full():
		return false
	inventory.append(it)
	return true


func remove_item(it: ItemInstance) -> void:
	inventory.erase(it)


## Empty slot of the right type first, else the first one of that type.
func pick_slot(it: ItemInstance) -> StringName:
	var first := &""
	for s: StringName in EQUIP_SLOTS:
		if EQUIP_SLOTS[s] == it.item.slot:
			if first == &"":
				first = s
			if not equipment.has(s):
				return s
	return first


## "" if it can be equipped, else a translation key saying why.
func equip_error(it: ItemInstance, slot: StringName = &"") -> String:
	if not it.item.is_equipment():
		return "ITEM_NOT_EQUIPPABLE"
	if slot != &"" and EQUIP_SLOTS.get(slot, -1) != it.item.slot:
		return "ITEM_WRONG_SLOT"
	if it.level > level:
		return "ITEM_LEVEL_TOO_HIGH"
	if not it.meets_requirement(self):
		return "ITEM_REQ_NOT_MET"
	return ""


## Moves a bag item into a slot (the old one goes back to the bag).
func equip(it: ItemInstance, slot: StringName = &"") -> bool:
	if slot == &"":
		slot = pick_slot(it)
	if slot == &"" or equip_error(it, slot) != "":
		return false
	inventory.erase(it)
	var old: ItemInstance = equipment.get(slot)
	equipment[slot] = it
	if old:
		inventory.append(old)
	return true


## Moves an equipped item to the bag. The last weapon can't be removed.
func unequip(slot: StringName) -> bool:
	var it: ItemInstance = equipment.get(slot)
	if it == null or is_bag_full():
		return false
	if EQUIP_SLOTS[slot] == ItemData.Slot.WEAPON and get_equipped_weapons().size() <= 1:
		return false
	equipment.erase(slot)
	inventory.append(it)
	return true


func add_consumable(id: StringName, count: int = 1) -> void:
	consumables[id] = int(consumables.get(id, 0)) + count


func consumable_count(id: StringName) -> int:
	return int(consumables.get(id, 0))


func take_consumable(id: StringName) -> bool:
	if consumable_count(id) <= 0:
		return false
	consumables[id] = consumable_count(id) - 1
	if consumables[id] <= 0:
		consumables.erase(id)
	return true


## Sells a bag item; returns the gold received.
func sell(it: ItemInstance) -> int:
	if it not in inventory:
		return 0
	inventory.erase(it)
	var g := it.sell_price()
	gold += g
	return g


# --- Floors, death, save points ----------------------------------------------

func advance_floor() -> void:
	current_floor += 1
	highest_floor = maxi(highest_floor, current_floor)
	opened_chests.clear()
	shop_bought.clear()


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
	opened_chests.clear()
	shop_bought.clear()
	if sp > 0:
		var snap := CharacterData.from_dict(save_points[str(sp)])
		_restore_progress(snap)
		gold = kept_gold
		current_floor = sp
		# Items: Easy/Normal keep everything, Hard loses the bag,
		# Hell goes back to the snapshot's gear too.
		match diff.death_item_loss if diff else DifficultyData.ItemLoss.NONE:
			DifficultyData.ItemLoss.BAG:
				inventory.clear()
				consumables.clear()
			DifficultyData.ItemLoss.BAG_AND_EQUIPPED:
				inventory = snap.inventory
				consumables = snap.consumables
				equipment = snap.equipment
	else:
		allocated = {&"str": 0, &"agi": 0, &"int": 0, &"luck": 0}
		unspent_points = 0
		level = 1
		exp = 0
		buffs = {}
		skill_ids = []
		skill_slots = [&"", &"", &"", &""]
		training_claimed = {&"str": 0, &"agi": 0, &"int": 0}
		weapon_ids = starting_weapon_ids.duplicate() if not starting_weapon_ids.is_empty() else weapon_ids
		equipment = {}
		inventory.clear()
		consumables = {}
		ensure_equipment()
		gold = 0
		current_floor = 1


func _restore_progress(from: CharacterData) -> void:
	allocated = from.allocated
	unspent_points = from.unspent_points
	level = from.level
	exp = from.exp
	buffs = from.buffs
	skill_ids = from.skill_ids
	skill_slots = from.skill_slots
	training_claimed = from.training_claimed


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
		"level": level,
		"exp": exp,
		"current_floor": current_floor,
		"highest_floor": highest_floor,
		"gold": gold,
		"equipment": _equipment_out(),
		"inventory": inventory.map(func(it: ItemInstance) -> Dictionary: return it.to_dict()),
		"consumables": _str_keys(consumables),
		"opened_chests": opened_chests.duplicate(),
		"shop_bought": shop_bought.duplicate(),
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
	# Saves from before levels existed: about one level per floor.
	c.level = int(d.get("level", maxi(1, c.current_floor)))
	c.exp = int(d.get("exp", 0))
	c.highest_floor = int(d.get("highest_floor", 1))
	c.gold = int(d.get("gold", 0))
	var eq: Dictionary = d.get("equipment", {})
	for k in eq:
		var it := ItemInstance.from_dict(eq[k])
		if it and CharacterData.EQUIP_SLOTS.has(StringName(k)):
			c.equipment[StringName(k)] = it
	for entry in d.get("inventory", []):
		var it := ItemInstance.from_dict(entry)
		if it:
			c.inventory.append(it)
	c.consumables = _name_keys(d.get("consumables", {}), [])
	for s in d.get("opened_chests", []):
		c.opened_chests.append(str(s))
	for i in d.get("shop_bought", []):
		c.shop_bought.append(int(i))
	c.ensure_equipment()  # saves from before items existed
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


func _equipment_out() -> Dictionary:
	var out := {}
	for k in equipment:
		out[String(k)] = (equipment[k] as ItemInstance).to_dict()
	return out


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
