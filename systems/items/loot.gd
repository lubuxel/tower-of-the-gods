class_name Loot
## Rolls items: rarity (LUCK + difficulty raise the rare ones), template,
## level (around the floor number) and bonus lines. Used by chests, shops
## and enemy drops.


## Rarity order 0..4. `min_order` / `max_order` clamp the result.
static func roll_rarity(luck: int, rng: RandomNumberGenerator, rare_mult: float = 1.0, min_order: int = 0, max_order: int = 4) -> int:
	var options: Array = DataRegistry.rarities().filter(func(r: RarityData) -> bool: return r.order >= min_order and r.order <= max_order)
	var total := 0.0
	for r: RarityData in options:
		total += r.weight_for(luck, rare_mult)
	var x := rng.randf() * total
	for r: RarityData in options:
		x -= r.weight_for(luck, rare_mult)
		if x <= 0.0:
			return r.order
	return (options[-1] as RarityData).order if not options.is_empty() else 0


## Droppable equipment templates for a floor (starting weapons included).
static func pool(floor_number: int, slots: Array = []) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for it: ItemData in DataRegistry.equipment_templates():
		if it.droppable and it.min_floor <= floor_number and (slots.is_empty() or it.slot in slots):
			out.append(it)
	return out


static func pick_template(candidates: Array[ItemData], rng: RandomNumberGenerator) -> ItemData:
	var total := 0.0
	for it in candidates:
		total += it.loot_weight
	var x := rng.randf() * total
	for it in candidates:
		x -= it.loot_weight
		if x <= 0.0:
			return it
	return candidates[-1] if not candidates.is_empty() else null


## One random item for this character on this floor.
static func roll_item(c: CharacterData, floor_number: int, rng: RandomNumberGenerator, min_order: int = 0, max_order: int = 4) -> ItemInstance:
	var template := pick_template(pool(floor_number), rng)
	if template == null:
		return null
	var luck := c.get_attribute(&"luck") if c else 0
	var diff := c.get_difficulty() if c else null
	var order := roll_rarity(luck, rng, diff.rare_reward_mult if diff else 1.0, min_order, max_order)
	# Never above the floor number (gear needs character level >= item level).
	var level := maxi(1, floor_number + rng.randi_range(-1, 0))
	return make(template, order, level, rng)


## Instance with random bonus lines for its rarity.
static func make(template: ItemData, order: int, level: int, rng: RandomNumberGenerator) -> ItemInstance:
	var it := ItemInstance.create(template, order, level)
	var r := it.get_rarity()
	var count := r.affix_count if r else 0
	var choices: Array = DataRegistry.affixes().filter(func(a: AffixData) -> bool: return a.fits(template.slot))
	for i in count:
		if choices.is_empty():
			break
		var total := 0.0
		for a: AffixData in choices:
			total += a.weight
		var x := rng.randf() * total
		var picked: AffixData = choices[-1]
		for a: AffixData in choices:
			x -= a.weight
			if x <= 0.0:
				picked = a
				break
		choices.erase(picked)  # no duplicate lines
		it.affixes.append({"stat": picked.stat, "type": int(picked.type), "value": picked.roll(level, rng)})
	return it


## Gold from a chest / reward, scaled by floor and LUCK.
static func roll_gold(base: int, floor_number: int, luck: int, rng: RandomNumberGenerator) -> int:
	return roundi(base * (1.0 + 0.15 * (floor_number - 1)) * (1.0 + 0.03 * luck) * rng.randf_range(0.8, 1.2))
