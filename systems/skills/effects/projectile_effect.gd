extends SkillEffect
## Fires projectiles. params: damage_mult, count, spread_deg, speed, gravity,
## pierce, from_sky (rain from above), color, length, thickness


func _run() -> void:
	var count: int = p("count", 1)
	var spread: float = deg_to_rad(p("spread_deg", 0.0))
	var speed: float = p("speed", 320.0)
	var from_sky: bool = p("from_sky", false)
	for i in count:
		var proj := Projectile.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 6)
		shape.shape = rect
		proj.add_child(shape)
		proj.color = skill.color
		proj.sprite_set = "skills/" + String(skill.id)  # art: .../skills/<id>/fly.png
		proj.length = p("length", 12.0)
		proj.thickness = p("thickness", 3.0)
		var vel: Vector2
		var pos: Vector2
		if from_sky:
			pos = caster.global_position + Vector2(caster.facing * (40.0 + i * 28.0), -180.0)
			vel = Vector2(caster.facing * 30.0, speed)
		else:
			var angle := 0.0 if count <= 1 else lerpf(-spread / 2.0, spread / 2.0, float(i) / (count - 1))
			vel = Vector2(caster.facing, 0).rotated(angle * caster.facing) * speed
			pos = caster.global_position + Vector2(caster.facing * 10.0, -13.0)
		var info := make_damage(p("damage_mult", 1.0))
		proj.setup(caster, info, vel, p("gravity", 0.0), p("pierce", 1), target_mask)
		proj.position = pos
		proj.hit.connect(func(h: HurtboxComponent, hit_info: DamageInfo) -> void:
			if is_instance_valid(caster):
				caster.on_damage_dealt(hit_info, h))
		caster.get_parent().add_child(proj)
		if from_sky:
			await get_tree().create_timer(0.08).timeout
	queue_free()
