class_name StatusEffectComponent
extends Node
## Applies StatusEffectData over time: damage ticks, stat modifiers, stuns.
## Point `health` and `stats` at the owner's components (both optional).

signal effect_applied(effect: StatusEffectData, stacks: int)
signal effect_removed(effect: StatusEffectData)

@export var health: HealthComponent
@export var stats: StatsComponent

## id -> { data, remaining, tick_timer, stacks }
var _active: Dictionary = {}


func _process(delta: float) -> void:
	tick(delta)


func apply(effect: StatusEffectData, source: Node = null) -> void:
	var entry: Dictionary = _active.get(effect.id, {})
	if entry.is_empty():
		entry = { "data": effect, "remaining": effect.get_duration(), "tick_timer": effect.tick_interval, "stacks": 1, "source": source }
		_active[effect.id] = entry
	else:
		entry.stacks = mini(entry.stacks + 1, effect.max_stacks)
		if effect.refresh_duration:
			entry.remaining = effect.get_duration()
	_refresh_modifiers(effect.id)
	effect_applied.emit(effect, entry.stacks)
	if effect.on_max_stacks and entry.stacks >= effect.max_stacks:
		remove(effect.id)
		apply(effect.on_max_stacks, source)


## Takes `seconds` off an active effect (struggling out of a freeze...).
func shorten(effect_id: StringName, seconds: float) -> void:
	if _active.has(effect_id):
		_active[effect_id].remaining -= seconds
		if _active[effect_id].remaining <= 0.0:
			remove(effect_id)


func remove(effect_id: StringName) -> void:
	if not _active.has(effect_id):
		return
	var effect: StatusEffectData = _active[effect_id].data
	_active.erase(effect_id)
	if stats:
		stats.remove_modifiers(_source_key(effect_id))
	effect_removed.emit(effect)


func clear() -> void:
	for id in _active.keys():
		remove(id)


func has_effect(effect_id: StringName) -> bool:
	return _active.has(effect_id)


func get_stacks(effect_id: StringName) -> int:
	return _active[effect_id].stacks if _active.has(effect_id) else 0


## [{ "data": StatusEffectData, "stacks": int, "remaining": float }, ...]
func get_active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _active.values():
		out.append({"data": entry.data, "stacks": entry.stacks, "remaining": entry.remaining})
	return out


func is_poisoned() -> bool:
	for entry: Dictionary in _active.values():
		if entry.data.damage_per_tick > 0.0 and entry.data.damage_type == DamageInfo.Type.POISON:
			return true
	return false


func is_stunned() -> bool:
	for entry: Dictionary in _active.values():
		if entry.data.stuns:
			return true
	return false


## Advances all effects. Public so tests can drive it deterministically.
func tick(delta: float) -> void:
	for id in _active.keys():
		var entry: Dictionary = _active[id]
		var data: StatusEffectData = entry.data
		if data.damage_per_tick > 0.0 and health:
			entry.tick_timer -= delta
			while entry.tick_timer <= 0.0:
				entry.tick_timer += data.tick_interval
				var info := DamageInfo.create(data.damage_per_tick * entry.stacks, entry.source, data.damage_type)
				info.can_be_parried = false
				info.can_be_blocked = false
				health.take_damage(info)
		entry.remaining -= delta
		if entry.remaining <= 0.0:
			remove(id)


func _refresh_modifiers(effect_id: StringName) -> void:
	if not stats:
		return
	var entry: Dictionary = _active[effect_id]
	var mods: Array[StatModifier] = []
	for i in entry.stacks:
		mods.append_array(entry.data.modifiers)
	stats.set_modifiers(_source_key(effect_id), mods)


func _source_key(effect_id: StringName) -> StringName:
	return StringName("effect:" + String(effect_id))
