class_name Shop
## The merchant at the campfire. Stock depends on the character and floor
## (same items every time the menu opens on that floor); bought gear is
## remembered in CharacterData.shop_bought. Potions never run out.

const GEAR_COUNT := 4
const POTIONS: Array[StringName] = [&"hp_potion", &"mana_potion"]
## Shop prices are a bit above the item value.
const MARKUP := 1.5


static func gear_stock(c: CharacterData) -> Array[ItemInstance]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%d|%d" % [c.name, c.created_at, c.slot, c.current_floor])
	var out: Array[ItemInstance] = []
	for i in GEAR_COUNT:
		# Shops sell Common..Rare (Unique+ only from chests and gods).
		out.append(Loot.roll_item(c, c.current_floor, rng, 1, 2))
	return out


static func buy_price(it: ItemInstance) -> int:
	return roundi(it.price() * MARKUP)


static func potion_price(p: ConsumableData) -> int:
	return p.base_price


## Buys gear `index` of the stock. Returns "" or an error translation key.
static func buy_gear(c: CharacterData, index: int) -> String:
	var stock := gear_stock(c)
	if index < 0 or index >= stock.size() or index in c.shop_bought:
		return "SHOP_SOLD_OUT"
	var it := stock[index]
	if c.gold < buy_price(it):
		return "SHOP_NO_GOLD"
	if c.is_bag_full():
		return "BAG_FULL"
	c.gold -= buy_price(it)
	c.add_item(it)
	c.shop_bought.append(index)
	return ""


static func buy_potion(c: CharacterData, id: StringName) -> String:
	var p := DataRegistry.consumable(id)
	if p == null:
		return "SHOP_SOLD_OUT"
	if c.gold < potion_price(p):
		return "SHOP_NO_GOLD"
	c.gold -= potion_price(p)
	c.add_consumable(id)
	return ""
