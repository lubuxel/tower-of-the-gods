extends SkillEffect
## Damages everything in a circle (ground slam, nova...).
## params: damage_mult, radius, offset_x (forward), knockback, status_effect, delay

var _radius := 40.0
var _time := 0.0
const SHOW := 0.35


func _run() -> void:
	_radius = p("radius", 40.0)
	global_position += Vector2(caster.facing * float(p("offset_x", 0.0)), -10)
	var delay: float = p("delay", 0.0)
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	hit_circle(global_position, _radius, p("damage_mult", 1.5), p("knockback", 160.0))


func _effect_length() -> float:
	return SHOW + float(skill.param("delay", 0.0))


## Area images stand on the ground (this node sits 10 px above the feet).
func _effect_anchor_y(height: float) -> float:
	return 10.0 - height / 2.0


func _process(delta: float) -> void:
	_time += delta
	if has_effect_sprite():
		var t := clampf((_time - float(p("delay", 0.0))) / SHOW, 0.0, 1.0)
		effect_sprite.modulate.a = 1.0 - t * t
	queue_redraw()
	if _time > SHOW + float(p("delay", 0.0)):
		queue_free()


func _draw() -> void:
	if has_effect_sprite():
		return
	var t := clampf((_time - float(p("delay", 0.0))) / SHOW, 0.0, 1.0)
	if t <= 0.0:
		draw_arc(Vector2.ZERO, _radius, 0, TAU, 32, Color(skill.color, 0.4), 1.0)
		return
	draw_circle(Vector2.ZERO, _radius * (0.4 + 0.6 * t), Color(skill.color, 0.35 * (1.0 - t)))
	draw_arc(Vector2.ZERO, _radius * (0.4 + 0.6 * t), 0, TAU, 32, Color(skill.color, 1.0 - t), 2.0)
