extends EnemyVisual
## Placeholder Frost Bat: dark blue body, icy flapping wings, cold eyes.
## Wings fold back during a dive; the mouth glows before an ice spit.
## `leader`: bigger, with an icy crown.

@export var leader: bool = false

const BODY := Color("2c3e6e")
const WING := Color("9fd8ff")
const WING_DARK := Color("5a8ac0")
const EYE := Color("e8fbff")
const ICE := Color("dff4ff")

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	super._process(delta)


func draw_body(f: float) -> void:
	var s := 1.6 if leader else 1.0
	var a := enemy.current_attack
	var phase := enemy.attack_phase
	var diving := a and a.lunge_aimed and phase == Enemy.AttackPhase.ACTIVE
	var c := Vector2(0, -10 * s)
	if not enemy.health.is_dead:
		c.y += sin(_t * 6.0) * 1.5
	# wings
	var flap := 0.0 if diving else sin(_t * (16.0 if not enemy.health.is_dead else 0.0))
	for side in [-1.0, 1.0]:
		var tip := c + Vector2(side * 16.0 * s, (-6.0 + flap * 7.0) * s)
		var mid := c + Vector2(side * 9.0 * s, (2.0 + flap * 3.0) * s)
		if diving:
			tip = c + Vector2(-f * 12.0 * s, side * 4.0 * s)
			mid = c + Vector2(-f * 6.0 * s, side * 2.0 * s)
		draw_colored_polygon(PackedVector2Array([c + Vector2(side * 3.0 * s, -2 * s), tip, mid, c + Vector2(side * 3.0 * s, 3 * s)]), WING)
		draw_line(c + Vector2(side * 3.0 * s, -2 * s), tip, WING_DARK, 1.0)
	# body + ears
	draw_circle(c, 5.5 * s, BODY)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -3) * s, c + Vector2(-2, -9) * s, c + Vector2(0, -4) * s]), BODY)
	draw_colored_polygon(PackedVector2Array([c + Vector2(4, -3) * s, c + Vector2(2, -9) * s, c + Vector2(0, -4) * s]), BODY)
	# eyes look where it faces
	draw_rect(Rect2(c + Vector2(f * 1.5 - 1, -2) * s, Vector2(2, 2) * s), EYE)
	draw_rect(Rect2(c + Vector2(f * 4.0 - 1, -2) * s, Vector2(2, 2) * s), EYE)
	# ice breath charging
	if a and a.spawn_scene and phase == Enemy.AttackPhase.WINDUP:
		draw_circle(c + Vector2(f * 6.0, 3) * s, (2.0 + sin(_t * 30.0)) * s, ICE)
	if leader:
		for i in 3:
			var x := (i - 1) * 3.5
			draw_colored_polygon(PackedVector2Array([c + Vector2(x - 1.5, -8) * s, c + Vector2(x + 1.5, -8) * s, c + Vector2(x, -13 - (i % 2) * 2) * s]), ICE)
