extends EnemyVisual
## Placeholder Ogre: big green-grey brute with a club.

const SKIN := Color("7f9a6a")
const SKIN_DARK := Color("5a6e4a")
const CLOTH := Color("6b4a2c")
const CLUB := Color("8a6a44")


func draw_body(f: float) -> void:
	var skin := SKIN
	if enemy.enraged:
		skin = SKIN.lerp(Color("d05a4a"), 0.45)
	# legs, body, head
	draw_rect(Rect2(-11, -10, 9, 10), SKIN_DARK)
	draw_rect(Rect2(2, -10, 9, 10), SKIN_DARK)
	draw_rect(Rect2(-13, -32, 26, 24), skin)
	draw_rect(Rect2(-13, -14, 26, 6), CLOTH)
	draw_rect(Rect2(-8 + f * 3, -42, 16, 11), skin)
	draw_rect(Rect2(f * 6 - 1, -39, 3, 3), Color.BLACK)
	draw_rect(Rect2(f * 3 - 3, -33, 6, 2), Color("e8e0c0"))  # tusks
	# club: raised during wind-up, forward when swinging
	var hand := Vector2(f * 13, -24)
	var tip: Vector2
	match enemy.attack_phase:
		Enemy.AttackPhase.WINDUP:
			tip = hand + Vector2(-f * 8, -26)
		Enemy.AttackPhase.ACTIVE:
			tip = hand + Vector2(f * 26, 10)
		_:
			tip = hand + Vector2(f * 14, -14)
	draw_line(hand, tip, CLUB, 5.0)
	draw_circle(tip, 5.0, CLUB.darkened(0.2))
