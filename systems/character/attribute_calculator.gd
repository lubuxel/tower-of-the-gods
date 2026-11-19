class_name AttributeCalculator
## Turns attribute points into base stats.
## Base damage only grows from the PRIMARY attribute; other attributes still
## give their side stats (HP, speed, mana...).

const BASE_STATS_PATH := "res://data/character/base_stats.tres"


## points: { &"str": 5, &"agi": 2, &"int": 1, &"luck": 1 }
static func compute(points: Dictionary, primary: StringName) -> Dictionary[StringName, float]:
	var base: StatBlock = load(BASE_STATS_PATH)
	var result: Dictionary[StringName, float] = base.stats.duplicate()
	for attr: AttributeData in DataRegistry.attributes():
		var p := float(points.get(attr.id, 0))
		result[attr.id] = p
		for m in attr.per_point:
			result[m.stat] = result.get(m.stat, 0.0) + m.value * p
		if attr.id == primary:
			for m in attr.primary_per_point:
				result[m.stat] = result.get(m.stat, 0.0) + m.value * p
	for stat in base.caps:
		if result.has(stat):
			result[stat] = minf(result[stat], base.caps[stat])
	return result
