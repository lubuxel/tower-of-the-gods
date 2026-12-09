extends EnemyVisual
## Placeholder Snow Snuffer: big hunched snow beast with long arms and a huge
## snowball held over its head, swung down to smother the fire.

const FUR := Color("e4ecf6")
const FUR_DARK := Color("9aaec8")
const SNOW := Color("f8fbff")
const EYE := Color("2a3550")


func draw_body(f: float) -> void:
	var a := enemy.current_attack
	var phase := enemy.attack_phase
	var step := sin(Time.get_ticks_msec() * 0.008) * (2.0 if absf(enemy.velocity.x) > 5.0 else 0.0)
	# legs, body
	draw_rect(Rect2(-11 + step, -10, 8, 10), FUR_DARK)
	draw_rect(Rect2(3 - step, -10, 8, 10), FUR_DARK)
	draw_rect(Rect2(-14, -32, 28, 24), FUR)
	draw_rect(Rect2(-14, -32, 28, 3), SNOW)
	# head low in front
	draw_rect(Rect2(f * 8 - 6, -30, 12, 10), FUR)
	draw_rect(Rect2(f * 11 - 2, -27, 3, 2), EYE)
	# snowball: high on the wind-up, slammed forward on the hit
	var ball := Vector2(0, -46)
	if a and phase == Enemy.AttackPhase.WINDUP:
		ball = Vector2(-f * 4, -52)
	elif a and phase == Enemy.AttackPhase.ACTIVE:
		ball = Vector2(f * 18, -18)
	draw_line(Vector2(-f * 8, -28), ball + Vector2(-f * 6, 4), FUR_DARK, 4.0)
	draw_line(Vector2(f * 8, -28), ball + Vector2(f * 6, 4), FUR_DARK, 4.0)
	draw_circle(ball, 11.0, SNOW)
	draw_circle(ball + Vector2(-3, -3), 4.0, Color(1, 1, 1, 0.9))
