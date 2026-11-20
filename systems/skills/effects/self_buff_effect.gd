extends SkillEffect
## Temporary self buff and/or heal. params: modifiers (Array of
## [stat, value, type]), duration, heal_ratio (of max HP), cleanse

func _run() -> void:
	var heal: float = p("heal_ratio", 0.0)
	if heal > 0.0:
		caster.health.heal(caster.health.max_value * heal)
	if p("cleanse", false):
		caster.status_effects.clear()
	var mods: Array = p("modifiers", [])
	if not mods.is_empty():
		var effect := StatusEffectData.new()
		effect.id = StringName("skill_" + String(skill.id))
		effect.duration = p("duration", 5.0)
		for m: Array in mods:
			effect.modifiers.append(StatModifier.create(StringName(m[0]), m[1], m[2] if m.size() > 2 else StatModifier.Type.FLAT))
		caster.status_effects.apply(effect, caster)
	_flash()


func _flash() -> void:
	var tween := create_tween()
	modulate.a = 1.0
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


func _process(_delta: float) -> void:
	# follows the caster where it is drawn (its interpolated position)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if is_instance_valid(caster):
		global_position = caster.get_global_transform_interpolated().origin
	queue_redraw()


func _draw() -> void:
	if has_effect_sprite():
		return
	draw_arc(Vector2(0, -11), 16, 0, TAU, 24, skill.color, 2.0)
