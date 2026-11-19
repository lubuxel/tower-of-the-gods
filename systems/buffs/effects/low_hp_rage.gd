extends BuffEffect
## Death god: below 30% HP, damage x2 (x2.5 / x3 at higher levels).

const THRESHOLD := 0.3
const SOURCE := &"buff_effect:low_hp_rage"


func _on_attach() -> void:
	player.health.changed.connect(_on_hp_changed)
	_on_hp_changed(player.health.value, player.health.max_value)


func _on_detach() -> void:
	if player.health.changed.is_connected(_on_hp_changed):
		player.health.changed.disconnect(_on_hp_changed)
	player.stats.remove_modifiers(SOURCE)


func _on_hp_changed(value: float, max_value: float) -> void:
	var raging := max_value > 0.0 and value / max_value < THRESHOLD and value > 0.0
	if raging and not player.stats.has_source(SOURCE):
		var mods: Array[StatModifier] = [StatModifier.create(Stat.DAMAGE_MULT, 1.5 + 0.5 * level, StatModifier.Type.MULTIPLY)]
		player.stats.set_modifiers(SOURCE, mods)
	elif not raging and player.stats.has_source(SOURCE):
		player.stats.remove_modifiers(SOURCE)
