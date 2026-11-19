extends SkillEffect
## Dashes forward (invulnerable) hitting everything on the way once.
## params: damage_mult, distance, duration, width

var _hit: Array[HurtboxComponent] = []
var _elapsed := 0.0
var _duration := 0.2
var _speed := 0.0
var _trail: Array[Vector2] = []


func _effect_length() -> float:
	return float(skill.param("duration", 0.2)) + 0.25


func _run() -> void:
	_duration = p("duration", 0.2)
	_speed = float(p("distance", 120.0)) / _duration
	caster.dash_invulnerable = true
	top_level = true


func _physics_process(delta: float) -> void:
	if not is_instance_valid(caster):
		queue_free()
		return
	_elapsed += delta
	if _elapsed <= _duration:
		caster.velocity = Vector2(caster.facing * _speed, 0)
		caster.move_and_slide()
		_trail.append(caster.global_position)
		_damage_around(caster.global_position + Vector2(0, -11))
	else:
		caster.dash_invulnerable = false
		caster.velocity.x *= 0.3
		if _elapsed > _duration + 0.25:
			queue_free()
	queue_redraw()


func _damage_around(center: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, p("width", 24.0))
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, center)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = target_mask
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var hurtbox := hit.collider as HurtboxComponent
		if hurtbox and hurtbox not in _hit:
			_hit.append(hurtbox)
			var info := make_damage(p("damage_mult", 2.0))
			hurtbox.receive_hit(info)
			caster.on_damage_dealt(info, hurtbox)


func _exit_tree() -> void:
	if is_instance_valid(caster):
		caster.dash_invulnerable = false


func _draw() -> void:
	if has_effect_sprite():
		return
	var a := clampf(1.0 - (_elapsed - _duration) / 0.25, 0.0, 1.0)
	for i in range(1, _trail.size()):
		draw_line(_trail[i - 1] + Vector2(0, -11), _trail[i] + Vector2(0, -11), Color(skill.color, a * 0.8), 4.0)
