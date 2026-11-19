class_name StatRoller
## Starting stat roll: picks a tier, gives the primary attribute at least
## `primary_min_ratio` of the points, spreads the rest randomly.

const DEFAULT_TABLE_PATH := "res://data/stat_roll/default.tres"
const SPENDABLE: Array[StringName] = [&"str", &"agi", &"int"]


## Returns { "tier": int, "points": { str, agi, int, luck } }
static func roll(primary: StringName, rng: RandomNumberGenerator = null, table: StatRollTable = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	if table == null:
		table = load(DEFAULT_TABLE_PATH)
	var tier_index := table.pick_tier(rng)
	var tier := table.tiers[tier_index]
	var total := tier.total_points
	var points := {&"str": 0, &"agi": 0, &"int": 0}
	var min_primary := ceili(total * table.primary_min_ratio)
	points[primary] = min_primary
	for i in total - min_primary:
		points[SPENDABLE[rng.randi_range(0, SPENDABLE.size() - 1)]] += 1
	points[&"luck"] = rng.randi_range(tier.luck_min, tier.luck_max)
	return {"tier": tier_index, "points": points}
