class_name RatingTracker
extends Node
## Records what happens during a floor challenge and grades it.

var running: bool = false
var elapsed: float = 0.0
var damage_taken: float = 0.0
var hits_taken: int = 0
var statuses_taken: int = 0
var parries: int = 0
## Extra deductions from the total (Sacred Flame going out...).
var penalty: float = 0.0
var _player: Player


func start(player: Player) -> void:
	_player = player
	running = true
	elapsed = 0.0
	damage_taken = 0.0
	hits_taken = 0
	statuses_taken = 0
	penalty = 0.0
	parries = 0
	if not player.health.damaged.is_connected(_on_damaged):
		player.health.damaged.connect(_on_damaged)
	if not EventBus.player_damaged.is_connected(_on_hit):
		EventBus.player_damaged.connect(_on_hit)
		EventBus.player_parried.connect(_on_parry)


func stop() -> void:
	running = false


func _process(delta: float) -> void:
	if running:
		elapsed += delta


func _on_damaged(_info: DamageInfo, amount: float) -> void:
	if running:
		damage_taken += amount


func _on_hit(info: DamageInfo) -> void:
	if running:
		hits_taken += 1
		if not info.status_effects.is_empty():
			statuses_taken += 1


func _on_parry(_info: DamageInfo) -> void:
	if running:
		parries += 1


## { hp, time, skill, total, grade, seconds, damage, hits, parries }
func compute(rules: RatingRules, max_hp: float) -> Dictionary:
	var hp := rules.hp_score(damage_taken, max_hp)
	var time := rules.time_score(elapsed)
	var skill := rules.skill_score(parries, hits_taken, statuses_taken)
	var total := maxf(rules.total(hp, time, skill) - penalty, 0.0)
	return {
		"hp": hp, "time": time, "skill": skill, "total": total,
		"grade": RatingRules.grade(total), "seconds": elapsed,
		"damage": damage_taken, "hits": hits_taken, "parries": parries,
		"passed": total >= RatingRules.REWARD_THRESHOLD,
	}


func add_penalty(amount: float) -> void:
	if running:
		penalty += amount
