extends EnemyVisual
## Placeholder lizards: the Lizard King (crown, long tail, frill that turns
## red when enraged) or, with `small`, a hatchling.

@export var small: bool = false

const SCALE := Color("3f9e7a")
const SCALE_DARK := Color("2a6b52")
const BELLY := Color("d8d08a")
const CROWN := Color("ffd36b")
const RAGE := Color("e0503a")
const VENOM := Color("8cf24c")


func draw_body(f: float) -> void:
	if small:
		_draw_hatchling(f)
		return
	var a := enemy.current_attack
	var phase := enemy.attack_phase
	var skin := SCALE.lerp(Color("6a8a3a"), 0.4) if enemy.enraged else SCALE
	# tail: sweeps forward low during the tail attack
	var tail_tip := Vector2(-f * 34, -6)
	if a and a.id == &"tail_sweep":
		if phase == Enemy.AttackPhase.WINDUP:
			tail_tip = Vector2(-f * 40, -18)
		elif phase == Enemy.AttackPhase.ACTIVE:
			tail_tip = Vector2(f * 52, -4)
	draw_line(Vector2(-f * 8, -10), tail_tip, SCALE_DARK, 6.0)
	draw_circle(tail_tip, 3.0, SCALE_DARK)
	# legs, body, belly
	draw_rect(Rect2(-14, -9, 9, 9), SCALE_DARK)
	draw_rect(Rect2(5, -9, 9, 9), SCALE_DARK)
	draw_rect(Rect2(-15, -30, 30, 22), skin)
	draw_rect(Rect2(-9 + f * 4, -27, 18, 16), BELLY)
	# frill behind the head (red when enraged)
	var frill := RAGE if enemy.enraged else SCALE_DARK
	draw_colored_polygon(PackedVector2Array([Vector2(-f * 2, -40), Vector2(-f * 14, -44), Vector2(-f * 12, -28)]), frill)
	# head with a long snout, mouth opens for spits / bites
	var open := phase == Enemy.AttackPhase.WINDUP and a and (a.spawn_scene != null or a.id == &"venom_lunge")
	draw_rect(Rect2(-6 + f * 4, -42, 14, 12), skin)
	draw_rect(Rect2(Vector2(f * 10 - (0 if f > 0 else 14), -38), Vector2(14, 5)), skin)
	if open:
		draw_rect(Rect2(Vector2(f * 10 - (0 if f > 0 else 14), -32), Vector2(14, 3)), skin)
		draw_circle(Vector2(f * 22, -33), 3.0, VENOM)
	draw_rect(Rect2(f * 6 - 1, -40, 3, 3), Color("ffe14a"))
	# crown
	var cx := f * 1.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 7, -42), Vector2(cx - 7, -48), Vector2(cx - 3, -45), Vector2(cx, -50),
		Vector2(cx + 3, -45), Vector2(cx + 7, -48), Vector2(cx + 7, -42)]), CROWN)
	# claws forward on swipes
	if a and a.id == &"claw_swipe" and phase == Enemy.AttackPhase.ACTIVE:
		for i in 3:
			draw_line(Vector2(f * 18, -26 + i * 5), Vector2(f * 40, -30 + i * 7), Color.WHITE, 1.5)
	# shed skin (Hell): pale glow while healing
	if a and a.heal_allies > 0.0 and phase == Enemy.AttackPhase.WINDUP:
		draw_arc(Vector2(0, -22), 26.0, 0, TAU, 24, Color(VENOM, 0.6), 2.0)


func _draw_hatchling(f: float) -> void:
	draw_line(Vector2(-f * 6, -4), Vector2(-f * 16, -2), SCALE_DARK, 3.0)
	draw_rect(Rect2(-8, -10, 16, 8), SCALE)
	draw_rect(Rect2(-7, -3, 4, 3), SCALE_DARK)
	draw_rect(Rect2(3, -3, 4, 3), SCALE_DARK)
	draw_rect(Rect2(Vector2(f * 6 - (0 if f > 0 else 7), -11), Vector2(7, 6)), SCALE)
	draw_rect(Rect2(f * 9 - 1, -10, 2, 2), Color("ffe14a"))
