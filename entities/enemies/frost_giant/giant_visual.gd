extends EnemyVisual
## The Frost Giant drawn from the artist's sheets (art/boss/frost_giant/):
## body poses, the club sweep, the Ice Heart (glowing, cracking as it weakens).

const BODY_A := "res://art/boss/frost_giant/body_a.png"
const BODY_B := "res://art/boss/frost_giant/body_b.png"
const CLUB_B := "res://art/boss/frost_giant/club_b.png"
const HEART_A := "res://art/boss/frost_giant/heart_a.png"
const HEART_B := "res://art/boss/frost_giant/heart_b.png"
const ANCHOR := Vector2(0.5, 0.957)

var _t := 0.0
var _hurt := 0.0


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	(func() -> void: enemy.health.damaged.connect(func(_i: DamageInfo, _a: float) -> void: _hurt = 0.15)).call_deferred()


func _process(delta: float) -> void:
	_t += delta
	_hurt = maxf(_hurt - delta, 0.0)
	super._process(delta)


func draw_body(_f: float) -> void:
	var g := enemy as FrostGiant
	var a := FrameStrip.load_strip(BODY_A, 4)
	var b := FrameStrip.load_strip(BODY_B, 4)
	var tint := Color(1.0, 0.7, 0.7) if _hurt > 0.0 else Color.WHITE
	var s := FrostGiant.SCALE
	if g.health.is_dead:
		b.draw(self, 2 if _dead_time < 0.5 else 3, Vector2.ZERO, s, true, ANCHOR, tint)
		return
	match g.anim:
		&"raise":
			a.draw(self, 3, Vector2.ZERO, s, true, ANCHOR, tint)
		&"swing":
			b.draw(self, 0, Vector2.ZERO, s, true, ANCHOR, tint)
			var club := FrameStrip.load_strip(CLUB_B, 4)
			var k := mini(int(g.anim_t * 10.0), 2)
			club.draw(self, 1 + k, Vector2(-110, -12), 0.38, true, Vector2(0.5, 0.75), Color(1, 1, 1, 0.95))
		&"roar":
			a.draw(self, 2, Vector2.ZERO, s, true, ANCHOR, tint)
		&"kneel":
			b.draw(self, 1, Vector2.ZERO, s, true, ANCHOR, tint)
		_:
			a.draw(self, int(_t / 0.6) % 2, Vector2(0, sin(_t * 1.6) * 1.0), s, true, ANCHOR, tint)
	if g.heart_open():
		_draw_heart(g)


func _draw_heart(g: FrostGiant) -> void:
	var pos := FrostGiant.HEART_KNEEL if g.is_kneeling() else FrostGiant.HEART_STAND
	var glow := FrameStrip.load_strip(HEART_A, 4)
	var crack := FrameStrip.load_strip(HEART_B, 4)
	var r := g.health.get_ratio()
	var pulse := 1.0 + 0.08 * sin(_t * 8.0)
	draw_circle(pos, 26.0 * pulse, Color(0.5, 0.9, 1.0, 0.18))
	if r > 0.5:
		glow.draw(self, int(_t * 6.0) % 4, pos, 0.1 * pulse, false, Vector2(0.5, 0.5))
	else:
		crack.draw(self, clampi(int((0.5 - r) / 0.5 * 4.0), 0, 3), pos, 0.1 * pulse, false, Vector2(0.5, 0.5))
