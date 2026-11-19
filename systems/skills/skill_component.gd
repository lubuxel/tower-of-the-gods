class_name SkillComponent
extends Node
## 4 skill slots: 0-2 normal (U/I/O), 3 = ultimate (P). Handles costs,
## cooldowns (with cooldown reduction) and spawning the SkillEffect.

signal slots_changed
signal skill_cast(slot: int, skill: SkillData)

const SLOT_COUNT := 4
const ULTIMATE_SLOT := 3
const SLOT_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"ultimate"]

var slots: Array[SkillData] = [null, null, null, null]
var _cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]

@onready var player: Player = owner


func _process(delta: float) -> void:
	for i in SLOT_COUNT:
		_cooldowns[i] = maxf(_cooldowns[i] - delta, 0.0)


static func fits_slot(skill: SkillData, slot: int) -> bool:
	return skill == null or skill.is_ultimate == (slot == ULTIMATE_SLOT)


func set_slot(slot: int, skill: SkillData) -> void:
	if slot < 0 or slot >= SLOT_COUNT or not fits_slot(skill, slot):
		return
	slots[slot] = skill
	_cooldowns[slot] = 0.0
	slots_changed.emit()


func is_sealed(slot: int) -> bool:
	return slot < int(player.stats.get_stat(Stat.SEALED_SKILL_SLOTS)) and slot != ULTIMATE_SLOT


func get_cooldown(slot: int) -> float:
	return _cooldowns[slot]


func get_cooldown_ratio(slot: int) -> float:
	var s := slots[slot]
	if s == null or s.cooldown <= 0.0:
		return 0.0
	return _cooldowns[slot] / get_effective_cooldown(s)


func get_effective_cooldown(skill: SkillData) -> float:
	return skill.cooldown * (1.0 - player.stats.get_stat(Stat.COOLDOWN_REDUCTION))


func can_cast(slot: int) -> bool:
	var s := slots[slot]
	if s == null or is_sealed(slot) or _cooldowns[slot] > 0.0:
		return false
	return player.mana.can_consume(s.mana_cost) and player.stamina.can_consume(s.stamina_cost)


func cast(slot: int) -> bool:
	if not can_cast(slot):
		return false
	var s := slots[slot]
	player.mana.consume(s.mana_cost)
	if s.stamina_cost > 0.0:
		player.stamina.consume(s.stamina_cost)
	if s.hp_cost_ratio > 0.0:
		var cost := DamageInfo.create(player.health.value * s.hp_cost_ratio, player, DamageInfo.Type.TRUE)
		player.health.take_damage(cost)
	_cooldowns[slot] = get_effective_cooldown(s)
	if s.effect_script:
		var effect: SkillEffect = s.effect_script.new()
		player.get_parent().add_child(effect)
		effect.activate(player, s)
	skill_cast.emit(slot, s)
	return true
