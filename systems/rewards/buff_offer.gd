class_name BuffOffer
## Picks 3 different buffs to offer after a good floor.
## God chance = base_weight + luck_weight * LUCK. Rarity weights grow with
## LUCK and the difficulty's rare_reward_mult.

const OFFER_SIZE := 3
## Each LUCK point multiplies rare/epic/legendary weights by (1 + this * rarity).
const LUCK_RARITY_BONUS := 0.06


static func roll(c: CharacterData, pool: Array = [], rng: RandomNumberGenerator = null) -> Array[BuffData]:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var luck := float(c.get_attribute(&"luck")) if c else 0.0
	var diff := c.get_difficulty() if c else null
	var rare_mult := diff.rare_reward_mult if diff else 1.0
	var candidates: Array[BuffData] = []
	for b: BuffData in (pool if not pool.is_empty() else DataRegistry.buffs()):
		if c == null or c.can_take_buff(b):
			candidates.append(b)

	var result: Array[BuffData] = []
	while result.size() < OFFER_SIZE and not candidates.is_empty():
		var weights: Array[float] = []
		for b in candidates:
			weights.append(get_weight(b, luck, rare_mult))
		var picked := candidates[_pick(weights, rng)]
		result.append(picked)
		candidates.erase(picked)
	return result


## God weight split across its buffs, times the rarity weight.
static func get_weight(b: BuffData, luck: float, rare_mult: float = 1.0) -> float:
	var god_w := b.god.get_weight(luck) if b.god else 10.0
	var r := int(b.rarity)
	var rarity_w: float = BuffData.RARITY_WEIGHTS[r] * pow(1.0 + LUCK_RARITY_BONUS * r, luck)
	if r > 0:
		rarity_w *= rare_mult
	return god_w * rarity_w


static func _pick(weights: Array[float], rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for x in weights:
		total += x
	var r := rng.randf() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return i
	return weights.size() - 1


## Human-readable stat changes, e.g. "+12% Damage", "-30% Max HP".
static func describe_modifiers(mods: Array, level: int = 1) -> PackedStringArray:
	var lines := PackedStringArray()
	for m: StatModifier in mods:
		var v := m.value * level
		var name := TranslationServer.translate("STAT_" + String(m.stat).to_upper())
		match m.type:
			StatModifier.Type.PERCENT_ADD:
				lines.append("%+d%% %s" % [roundi(v * 100.0), name])
			StatModifier.Type.MULTIPLY:
				lines.append("x%s %s" % [str(snappedf(pow(m.value, level), 0.01)), name])
			_:
				if m.stat in [Stat.CRIT_CHANCE, Stat.CRIT_DAMAGE, Stat.LIFESTEAL, Stat.EXPLODE_CHANCE, Stat.COOLDOWN_REDUCTION]:
					lines.append("%+d%% %s" % [roundi(v * 100.0), name])
				else:
					lines.append("%+d %s" % [roundi(v), name])
	return lines
