extends EnemyVisual
## Placeholder Frost Wraith: a pale hooded ghost with a ragged tail, cold
## eyes. Fades to two faint eyes in the dark (FrostWraith.lit).

const ROBE := Color("bcd8f0")
const ROBE_DARK := Color("6f8fb8")
const EYE := Color("8ff0ff")

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	super._process(delta)
	var w := enemy as FrostWraith
	if w and not enemy.health.is_dead:
		modulate.a = lerpf(0.12, 1.0, w.lit)


func draw_body(f: float) -> void:
	var c := Vector2(0, -14 + sin(_t * 3.0) * 2.0)
	var a := enemy.current_attack
	var reach := a and enemy.attack_phase == Enemy.AttackPhase.ACTIVE
	# ragged tail
	var pts := PackedVector2Array([c + Vector2(-7, 0), c + Vector2(7, 0)])
	for i in 4:
		var x := 6.0 - i * 4.0
		pts.append(c + Vector2(x, 12 + sin(_t * 6.0 + i) * 2.0 + (i % 2) * 3.0))
	draw_colored_polygon(pts, Color(ROBE, 0.8))
	# hood
	draw_circle(c, 7.0, ROBE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(0, -12), c + Vector2(7, 0)]), ROBE)
	draw_circle(c + Vector2(f * 1.5, 0), 4.5, Color("1a2238"))
	# eyes (always faintly visible)
	draw_rect(Rect2(c + Vector2(f * 1.0 - 2.5, -1), Vector2(2, 2)), EYE)
	draw_rect(Rect2(c + Vector2(f * 1.0 + 1.0, -1), Vector2(2, 2)), EYE)
	# reaching claw
	var hand := c + Vector2(f * (14.0 if reach else 8.0), 4)
	draw_line(c + Vector2(f * 5, 3), hand, ROBE_DARK, 2.0)
	for i in 3:
		draw_line(hand, hand + Vector2(f * 3, -2 + i * 2), EYE, 1.0)
