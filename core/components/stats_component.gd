class_name StatsComponent
extends Node
## Holds base stats plus modifiers grouped by source (buff id, item id, effect...).
## get_stat() = (base + FLAT) * (1 + PERCENT_ADD) * MULTIPLY
## Other components listen to `stat_changed` to update themselves.

signal stat_changed(stat: StringName, value: float)

## Initial base values, e.g. { &"max_hp": 100.0 }. Editable in the inspector.
@export var base_stats: Dictionary[StringName, float] = {}

## source (StringName) -> Array[StatModifier]
var _modifiers: Dictionary = {}
var _cache: Dictionary = {}


func _init() -> void:
	# Each instance owns its dictionary (scene-exported values may be shared).
	base_stats = base_stats.duplicate()


func _ready() -> void:
	base_stats = base_stats.duplicate()


func get_stat(stat: StringName, default: float = 0.0) -> float:
	if _cache.has(stat):
		return _cache[stat]
	var flat: float = base_stats.get(stat, default)
	var percent := 0.0
	var mult := 1.0
	for mods: Array in _modifiers.values():
		for m: StatModifier in mods:
			if m.stat != stat:
				continue
			match m.type:
				StatModifier.Type.FLAT:
					flat += m.value
				StatModifier.Type.PERCENT_ADD:
					percent += m.value
				StatModifier.Type.MULTIPLY:
					mult *= m.value
	var result := flat * (1.0 + percent) * mult
	_cache[stat] = result
	return result


func get_base(stat: StringName, default: float = 0.0) -> float:
	return base_stats.get(stat, default)


func set_base(stat: StringName, value: float) -> void:
	base_stats[stat] = value
	_invalidate([stat])


## Replaces every base value at once (e.g. after attribute changes).
func set_all_base(values: Dictionary) -> void:
	var touched: Array[StringName] = []
	for k in base_stats:
		touched.append(k)
	base_stats.clear()
	for k in values:
		base_stats[StringName(k)] = float(values[k])
		if StringName(k) not in touched:
			touched.append(StringName(k))
	_invalidate(touched)


func add_base(stat: StringName, amount: float) -> void:
	set_base(stat, get_base(stat) + amount)


## Adds (or replaces) all modifiers from one source.
func set_modifiers(source: StringName, modifiers: Array[StatModifier]) -> void:
	var touched := _stats_of(source)
	_modifiers[source] = modifiers.duplicate()
	touched.append_array(_stats_of(source))
	_invalidate(touched)


func remove_modifiers(source: StringName) -> void:
	if not _modifiers.has(source):
		return
	var touched := _stats_of(source)
	_modifiers.erase(source)
	_invalidate(touched)


func has_source(source: StringName) -> bool:
	return _modifiers.has(source)


func _stats_of(source: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for m: StatModifier in _modifiers.get(source, []):
		if m.stat not in result:
			result.append(m.stat)
	return result


func _invalidate(stats: Array[StringName]) -> void:
	for s in stats:
		_cache.erase(s)
	for s in stats:
		stat_changed.emit(s, get_stat(s))
