extends EnemyVisual
## Placeholder Frost Shaman: floating hooded caster with an ice staff. A cold
## circle swirls under it while it channels the storm (hit it to break it).

const ROBE := Color("3a4d7a")
const ROBE_LIGHT := Color("5a72a8")
const ICE := Color("bfe6ff")
const GLOW := Color("8ff0ff")

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	super._process(delta)


func draw_body(f: float) -> void:
	var c := Vector2(0, -18 + sin(_t * 2.5) * 3.0)
	var a := enemy.current_attack
	var casting := a and enemy.attack_phase == Enemy.AttackPhase.WINDUP
	# robe tail
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -4), c + Vector2(10, -4), c + Vector2(6, 16), c + Vector2(0, 12), c + Vector2(-6, 16)]), ROBE)
	# body + hood
	draw_rect(Rect2(c + Vector2(-8, -16), Vector2(16, 14)), ROBE_LIGHT)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -16), c + Vector2(0, -28), c + Vector2(8, -16)]), ROBE)
	draw_rect(Rect2(c + Vector2(f * 1 - 4, -18), Vector2(8, 5)), Color("141a2c"))
	draw_rect(Rect2(c + Vector2(f * 2 - 3, -17), Vector2(2, 2)), GLOW)
	draw_rect(Rect2(c + Vector2(f * 2 + 1, -17), Vector2(2, 2)), GLOW)
	# staff with an ice orb (raised while casting)
	var top := c + Vector2(f * 14, -26 if casting else -18)
	draw_line(c + Vector2(f * 12, 10), top, Color("8a6a4a"), 2.0)
	draw_circle(top, 4.0 + (sin(_t * 12.0) if casting else 0.0), ICE)
	if casting:
		var r := 22.0 + sin(_t * 6.0) * 3.0
		for i in 3:
			var ang := _t * 4.0 + i * TAU / 3.0
			draw_arc(c, r, ang, ang + 1.4, 10, Color(GLOW, 0.8), 2.0)
		if a.interruptible:  # the storm: show it can be broken
			draw_string(ThemeDB.fallback_font, c + Vector2(-4, -36), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd36b"))
