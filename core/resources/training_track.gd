class_name TrainingTrack
extends Resource
## Self-training skills of one attribute. Each threshold reached lets the
## player pick 1 of 3 skills (not yet owned) from the pool.

@export var attribute: StringName
@export var thresholds: Array[int] = [10, 20, 35, 50]
@export var skill_pool: Array[SkillData] = []


func milestones_reached(points: int) -> int:
	var n := 0
	for t in thresholds:
		if points >= t:
			n += 1
	return n
