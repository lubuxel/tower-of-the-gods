extends EnemyVisual
## Placeholder Frost Sentinel: armoured ice knight with a tall shield in
## front and a spear. The shield flashes when it stops a hit; it is lowered
## while stunned (hit it then!).

const ARMOR := Color("5a6f96")
const ARMOR_DARK := Color("3a4866")
const ICE := Color("bfe6ff")
const VISOR := Color("8ff0ff")

var _flash := 0.0


func _ready() -> void:
	super._ready()
	enemy.shield_blocked.connect(func(_i: DamageInfo) -> void: _flash = 1.0)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta * 4.0, 0.0)
	super._process(delta)


func draw_body(f: float) -> void:
	var a := enemy.current_attack
	var phase := enemy.attack_phase
	var stunned := enemy.status_effects.is_stunned()
	# legs, body, helmet
	draw_rect(Rect2(-7, -10, 5, 10), ARMOR_DARK)
	draw_rect(Rect2(2, -10, 5, 10), ARMOR_DARK)
	draw_rect(Rect2(-9, -30, 18, 21), ARMOR)
	draw_rect(Rect2(-6, -40, 12, 11), ARMOR)
	draw_rect(Rect2(f * 1 - 4, -36, 8, 2), VISOR)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -40), Vector2(0, -46), Vector2(6, -40)]), ICE)
	# spear: pulled back on wind-up, forward on the thrust
	var tip_x := 22.0
	if a and a.lunge_speed > 0.0:
		if phase == Enemy.AttackPhase.WINDUP:
			tip_x = 8.0
		elif phase == Enemy.AttackPhase.ACTIVE:
			tip_x = 34.0
	draw_line(Vector2(-f * 8, -22), Vector2(f * tip_x, -22), Color("8a6a4a"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(f * tip_x, -25), Vector2(f * (tip_x + 7), -22), Vector2(f * tip_x, -19)]), ICE)
	# shield: up in front, lowered when stunned, raised high for the slam
	var sy := -34.0
	if stunned:
		sy = -16.0
	elif a and a.spawn_scene and phase == Enemy.AttackPhase.WINDUP:
		sy = -48.0
	var sx := f * 10.0 - (0.0 if f > 0 else 6.0)
	var shield := ICE.lerp(Color.WHITE, _flash)
	draw_rect(Rect2(sx, sy, 6, 28), shield)
	draw_rect(Rect2(sx, sy, 6, 28), ARMOR_DARK, false, 1.0)
	draw_line(Vector2(sx + 3, sy + 4), Vector2(sx + 3, sy + 24), Color(1, 1, 1, 0.6), 1.0)
