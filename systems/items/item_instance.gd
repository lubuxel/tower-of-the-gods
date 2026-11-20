class_name ItemInstance
extends RefCounted
## One owned item: a template (ItemData) + rarity + level + rolled bonus
## lines. Saved as a small dictionary.

## Damage / stats grow this much per level above 1.
const LEVEL_GROWTH := 0.04
## Selling gives this part of the price back.
const SELL_RATIO := 0.4

var item: ItemData
var rarity: int = 0
var level: int = 1
## [{ "stat": StringName, "type": int, "value": float }]
var affixes: Array[Dictionary] = []


static func create(p_item: ItemData, p_rarity: int = 0, p_level: int = 1) -> ItemInstance:
	var it := ItemInstance.new()
	it.item = p_item
	it.rarity = p_rarity
	it.level = maxi(p_level, 1)
	return it


func get_rarity() -> RarityData:
	return DataRegistry.rarity(rarity)


func get_color() -> Color:
	var r := get_rarity()
	return r.color if r else Color.WHITE


func is_weapon() -> bool:
	return item is WeaponData


func is_hero() -> bool:
	return item is WeaponData and (item as WeaponData).is_hero


## Rarity x level multiplier on base stats and weapon damage.
func power() -> float:
	var r := get_rarity()
	return (r.stat_mult if r else 1.0) * (1.0 + LEVEL_GROWTH * (level - 1))


## Letter shown in an icon cell when the item has no picture yet.
func icon_fallback_letter() -> String:
	if item is WeaponData or ResourceLoader.exists("res://art/icons/items/%s.png" % item.id):
		return ""
	return display_name().left(1)


func display_name() -> String:
	return TranslationServer.translate(item.display_name_key)


## Stat modifiers while equipped (base scaled by power + affixes).
func get_modifiers() -> Array[StatModifier]:
	var out: Array[StatModifier] = []
	var p := power()
	for m in item.modifiers:
		var v := m.value * p if m.type == StatModifier.Type.FLAT or m.type == StatModifier.Type.PERCENT_ADD else m.value
		out.append(StatModifier.create(m.stat, v, m.type))
	for a in affixes:
		if StringName(a.stat) not in CharacterData.ATTRIBUTE_IDS:
			out.append(StatModifier.create(StringName(a.stat), float(a.value), int(a.type) as StatModifier.Type))
	return out


## Attribute points while equipped (template + affixes).
func get_attribute_bonus() -> Dictionary:
	var out := {}
	for k in item.attribute_bonus:
		out[k] = int(out.get(k, 0)) + item.attribute_bonus[k]
	for a in affixes:
		var s := StringName(a.stat)
		if s in CharacterData.ATTRIBUTE_IDS:
			out[s] = int(out.get(s, 0)) + int(a.value)
	return out


## Weapons: attribute + value needed to equip ({} if none).
func get_requirement() -> Dictionary:
	if not item is WeaponData:
		return {}
	var need := WeaponData.required_attribute(level)
	if need <= 0:
		return {}
	return {"attr": (item as WeaponData).affinity, "value": need}


## Character level >= item level, and the weapon's attribute requirement.
func meets_requirement(c: CharacterData) -> bool:
	if c == null:
		return true
	if level > c.level:
		return false
	var req := get_requirement()
	return req.is_empty() or c.get_attribute(req.attr, false) >= int(req.value)


## A copy of the weapon template with damage scaled by rarity and level.
func get_weapon() -> WeaponData:
	if not item is WeaponData:
		return null
	var w := (item as WeaponData).duplicate() as WeaponData
	w.damage_mult = (item as WeaponData).damage_mult * power()
	return w


func price() -> int:
	var r := get_rarity()
	return maxi(1, roundi(item.base_price * (r.price_mult if r else 1.0) * (1.0 + 0.1 * (level - 1))))


func sell_price() -> int:
	return maxi(1, roundi(price() * SELL_RATIO))


## Text lines for tooltips: stats, bonus lines, requirement, hero conditions.
func describe(c: CharacterData = null) -> PackedStringArray:
	var lines := PackedStringArray()
	var r := get_rarity()
	var head := "%s · Lv%d" % [TranslationServer.translate(r.name_key) if r else "?", level]
	if is_hero():
		head += " · " + TranslationServer.translate("ITEM_HERO")
	lines.append(head)
	if item is WeaponData:
		lines.append(TranslationServer.translate("ITEM_DAMAGE") % (item.damage_mult * power()))
	for m in get_modifiers():
		lines.append(describe_modifier(m))
	var attrs := get_attribute_bonus()
	for k in attrs:
		var a := DataRegistry.attribute(k)
		lines.append("+%d %s" % [attrs[k], TranslationServer.translate(a.name_key) if a else String(k)])
	if level > 1:
		var low := c != null and c.level < level
		lines.append(("✗ " if low else "") + TranslationServer.translate("ITEM_REQUIRES_LEVEL") % level)
	var req := get_requirement()
	if not req.is_empty():
		var a := DataRegistry.attribute(req.attr)
		var text := TranslationServer.translate("ITEM_REQUIRES") % [TranslationServer.translate(a.name_key) if a else String(req.attr), req.value]
		var low_attr := c != null and c.get_attribute(req.attr, false) < int(req.value)
		lines.append(("✗ " if low_attr else "") + text)
	if is_hero():
		for cond in (item as WeaponData).hero_conditions:
			lines.append(TranslationServer.translate("ITEM_HERO_ONLY") % cond.describe())
	return lines


static func describe_modifier(m: StatModifier) -> String:
	var name := TranslationServer.translate("STAT_" + String(m.stat).to_upper())
	match m.type:
		StatModifier.Type.PERCENT_ADD:
			return "%+d%% %s" % [roundi(m.value * 100.0), name]
		StatModifier.Type.MULTIPLY:
			return "x%.2f %s" % [m.value, name]
	if m.stat in [Stat.CRIT_CHANCE, Stat.CRIT_DAMAGE, Stat.LIFESTEAL, Stat.COOLDOWN_REDUCTION, Stat.EXPLODE_CHANCE]:
		return "%+d%% %s" % [roundi(m.value * 100.0), name]
	if absf(m.value - roundf(m.value)) < 0.001:
		return "%+d %s" % [roundi(m.value), name]
	return ("%+.2f %s" if absf(m.value) < 0.1 else "%+.1f %s") % [m.value, name]


func to_dict() -> Dictionary:
	var out := []
	for a in affixes:
		out.append({"stat": String(a.stat), "type": int(a.type), "value": float(a.value)})
	return {"id": String(item.id), "rarity": rarity, "level": level, "affixes": out}


static func from_dict(d: Dictionary) -> ItemInstance:
	var data := DataRegistry.item(StringName(str(d.get("id", ""))))
	if data == null:
		return null
	var it := ItemInstance.create(data, int(d.get("rarity", 0)), int(d.get("level", 1)))
	for a in d.get("affixes", []):
		it.affixes.append({"stat": StringName(str(a.stat)), "type": int(a.type), "value": float(a.value)})
	return it
