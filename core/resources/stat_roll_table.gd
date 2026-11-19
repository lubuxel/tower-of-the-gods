class_name StatRollTable
extends Resource
## Starting stat roll table. Tiers are checked in order; the last is the fallback.

@export var tiers: Array[StatRollTier] = []
## Primary attribute gets at least this share of the total (rounded up).
@export_range(0.0, 1.0) var primary_min_ratio: float = 0.4


func pick_tier(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	var acc := 0.0
	for i in tiers.size() - 1:
		acc += tiers[i].chance
		if r < acc:
			return i
	return tiers.size() - 1
