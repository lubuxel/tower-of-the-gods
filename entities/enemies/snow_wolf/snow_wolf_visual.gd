extends EnemyVisual
## Placeholder Snow Wolf: low grey-white body, pointed ears, tail; head up
## while howling, stretched out in a pounce. `alpha`: twice the size with an
## icy mane (the Frost Alpha), mane glows when enraged.

@export var alpha: bool = false

const FUR := Color("d8e2ee")
const FUR_DARK := Color("8ea0b8")
const EYE := Color("6ff0ff")
const MANE := Color("bfe6ff")

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	super._process(delta)


func draw_body(f: float) -> void:
	var s := 2.0 if alpha else 1.0
	var a := enemy.current_attack
	var phase := enemy.attack_phase
	var howl := a and (a.buff_allies_speed > 0.0 or a.summon_scene or a.call_blizzard) and phase != Enemy.AttackPhase.NONE
	var pounce := a and a.leap and phase == Enemy.AttackPhase.ACTIVE
	var run := absf(enemy.velocity.x) > 20.0
	var step := sin(_t * 18.0) * (2.0 if run else 0.0)
	var fur := FUR if not enemy.is_hasted() else FUR.lerp(Color("ffd0a0"), 0.3)
	# legs
	if not pounce:
		draw_rect(Rect2(Vector2(-9 + step, -6) * s, Vector2(3, 6) * s), FUR_DARK)
		draw_rect(Rect2(Vector2(6 - step, -6) * s, Vector2(3, 6) * s), FUR_DARK)
	# tail
	draw_line(Vector2(-f * 10, -10) * s, Vector2(-f * 17, (-14 if howl else -8)) * s, FUR_DARK, 3.0 * s)
	# body (stretched in a pounce)
	var body := Rect2(Vector2(-11, -14) * s, Vector2(22, 8) * s)
	if pounce:
		body = Rect2(Vector2(-13, -12) * s, Vector2(26, 6) * s)
	draw_rect(body, fur)
	# head: raised while howling
	var head := Vector2(f * 12, -16 if not howl else -22) * s
	draw_rect(Rect2(head + Vector2(-4, -4) * s, Vector2(8, 7) * s), fur)
	draw_rect(Rect2(head + Vector2((f * 3) - (0 if f > 0 else 4), 0) * s, Vector2(5, 3) * s), fur)  # snout
	draw_colored_polygon(PackedVector2Array([head + Vector2(-3, -4) * s, head + Vector2(-1, -9) * s, head + Vector2(1, -4) * s]), fur)
	draw_rect(Rect2(head + Vector2(f * 1.5 - 1, -2) * s, Vector2(2, 2) * s), EYE)
	if alpha:
		var glow := MANE if not enemy.enraged else MANE.lerp(Color("ffffff"), 0.5 + 0.5 * sin(_t * 8.0))
		for i in 4:
			var x := -f * (2.0 + i * 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2, -14) * s, Vector2(x + 2, -14) * s, Vector2(x - f * 2, -19 - (i % 2) * 2) * s]), glow)
