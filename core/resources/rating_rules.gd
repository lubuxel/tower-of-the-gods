class_name RatingRules
extends Resource
## How a floor is graded (0..1). >= REWARD_THRESHOLD gives a god's buff.
## HP 40% / time 30% / skill 30% by default.

const REWARD_THRESHOLD := 0.6
const GRADES := [[0.9, "S"], [0.75, "A"], [0.6, "B"], [0.4, "C"], [0.0, "D"]]

@export_range(0.0, 1.0) var hp_weight: float = 0.4
@export_range(0.0, 1.0) var time_weight: float = 0.3
@export_range(0.0, 1.0) var skill_weight: float = 0.3
@export_group("HP")
## Damage taken (as a fraction of max HP) that drops the HP score to 0.
@export var damage_tolerance: float = 1.0
@export_group("Time")
## Seconds for a full time score.
@export var par_time: float = 60.0
## Seconds at which the time score reaches 0.
@export var max_time: float = 180.0
@export_group("Skill")
## Starting skill score; events below add or remove from it.
@export var skill_base: float = 0.7
@export var parry_bonus: float = 0.1
@export var hit_penalty: float = 0.05
@export var status_penalty: float = 0.1


func hp_score(damage_taken: float, max_hp: float) -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(1.0 - damage_taken / (max_hp * damage_tolerance), 0.0, 1.0)


func time_score(seconds: float) -> float:
	if seconds <= par_time:
		return 1.0
	return clampf(1.0 - (seconds - par_time) / maxf(max_time - par_time, 0.001), 0.0, 1.0)


func skill_score(parries: int, hits_taken: int, statuses_taken: int) -> float:
	return clampf(skill_base + parries * parry_bonus - hits_taken * hit_penalty - statuses_taken * status_penalty, 0.0, 1.0)


func total(hp: float, time: float, skill: float) -> float:
	var w := hp_weight + time_weight + skill_weight
	return (hp * hp_weight + time * time_weight + skill * skill_weight) / w if w > 0.0 else 0.0


static func grade(score: float) -> String:
	for g in GRADES:
		if score >= g[0]:
			return g[1]
	return "D"
