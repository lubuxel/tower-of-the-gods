extends EnemyVisual
## Placeholder goblins: one script, three looks (warrior / archer / mage).

enum Kind { WARRIOR, ARCHER, MAGE }

@export var kind: Kind = Kind.WARRIOR

const SKIN := Color("8fbf4a")
const SKIN_DARK := Color("5f8a2e")
const CLOTH := {Kind.WARRIOR: Color("8a5a3a"), Kind.ARCHER: Color("4a6e3a"), Kind.MAGE: Color("6a3e8e")}
const METAL := Color("c8c8d0")
const WOOD := Color("9a7448")
const MAGIC := Color("c77dff")


func draw_body(f: float) -> void:
	var a := enemy.current_attack
	var phase := enemy.attack_phase
	# Mend: green ring growing during the wind-up (hit the mage to cancel).
	if a and a.heal_allies > 0.0 and phase == Enemy.AttackPhase.WINDUP:
		draw_arc(Vector2(0, -12), 14.0 + 4.0 * sin(Time.get_ticks_msec() * 0.02), 0, TAU, 20, Color(HEAL, 0.7), 1.5)
	# legs, body, head with big ears
	draw_rect(Rect2(-6, -6, 5, 6), SKIN_DARK)
	draw_rect(Rect2(1, -6, 5, 6), SKIN_DARK)
	draw_rect(Rect2(-7, -17, 14, 12), CLOTH[kind])
	draw_rect(Rect2(-6 + f, -25, 12, 9), SKIN)
	draw_colored_polygon(PackedVector2Array([Vector2(-6 + f, -23), Vector2(-12 + f, -26), Vector2(-6 + f, -19)]), SKIN)
	draw_colored_polygon(PackedVector2Array([Vector2(6 + f, -23), Vector2(12 + f, -26), Vector2(6 + f, -19)]), SKIN)
	draw_rect(Rect2(f * 3 - 1, -22, 2, 2), Color("ffe14a"))
	if kind == Kind.MAGE:  # hood
		draw_colored_polygon(PackedVector2Array([Vector2(-7 + f, -24), Vector2(7 + f, -24), Vector2(f * 2, -32)]), CLOTH[kind])

	var hand := Vector2(f * 7, -12)
	match kind:
		Kind.WARRIOR:
			# shield on the back arm, blade forward
			draw_rect(Rect2(-f * 8 - 2, -17, 4, 10), WOOD)
			var tip := hand + Vector2(f * 10, -4)
			if phase == Enemy.AttackPhase.WINDUP:
				tip = hand + Vector2(-f * 3, -11)
			elif phase == Enemy.AttackPhase.ACTIVE:
				tip = hand + Vector2(f * 14, 1)
			draw_line(hand, tip, METAL, 2.0)
		Kind.ARCHER:
			var drawn := phase == Enemy.AttackPhase.WINDUP and a and a.spawn_scene != null
			var bow_x := f * (9.0 if drawn else 7.0)
			draw_arc(Vector2(bow_x, -14), 7.0, -PI / 2.0 if f > 0 else PI / 2.0, (PI / 2.0) if f > 0 else (PI * 1.5), 8, WOOD, 1.5)
			var string_x := bow_x - f * (5.0 if drawn else 0.0)
			draw_line(Vector2(bow_x, -21), Vector2(string_x, -14), Color.WHITE, 1.0)
			draw_line(Vector2(string_x, -14), Vector2(bow_x, -7), Color.WHITE, 1.0)
		Kind.MAGE:
			draw_line(hand + Vector2(0, 6), hand + Vector2(0, -12), WOOD, 2.0)
			var glow := MAGIC
			if a and a.heal_allies > 0.0:
				glow = HEAL
			var r := 3.0
			if phase == Enemy.AttackPhase.WINDUP:
				r = 3.0 + 2.0 * absf(sin(Time.get_ticks_msec() * 0.015))
			draw_circle(hand + Vector2(0, -13), r, glow)
