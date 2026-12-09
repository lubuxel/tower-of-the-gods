extends EnemyVisual
## The Frost Giant drawn from the artist's sheets (art/boss/frost_giant/, cut
## by tools/extract_floor10_v2.py).
## On the throne (bar 1, v3_throne): seated idle, roar, cast (leans forward,
## heart flares), bow (staggered: heart open) and slump (bar 1 empty).
## On the floor (bar 2, v2_body): idle, roar, wind-up, kneel, death, the club
## arms over the body while it swings. The Ice Heart glows, flashes while it
## is staggered, cracks as it weakens and shatters when it dies.
## Standing art faces left: mirrored when it faces right.

const DIR := "res://art/boss/frost_giant/"
## Body strips: name, frames, where the feet are (0..1 of the cell height),
## scale.
const IDLE := ["g_idle", 15, 0.89, FrostGiant.SCALE]
const ROAR := ["g_roar", 15, 0.899, FrostGiant.SCALE]
const WINDUP := ["g_windup", 14, 0.887, FrostGiant.SCALE]
const KNEEL := ["g_kneel", 13, 0.877, FrostGiant.SCALE]
const DEATH := ["g_death", 12, 0.848, FrostGiant.SCALE]
const T_IDLE := ["t_idle", 14, 0.933, FrostGiant.THRONE_SCALE]
const T_ROAR := ["t_roar", 14, 0.915, FrostGiant.THRONE_SCALE]
const T_CAST := ["t_cast", 12, 0.923, FrostGiant.THRONE_SCALE]
const T_BOW := ["t_bow", 16, 0.889, FrostGiant.THRONE_SCALE]
const T_SLUMP := ["t_slump", 18, 0.766, FrostGiant.THRONE_SCALE]
const CLUB := ["a_club", 16]
## Kneel strip: frames 0..KNEEL_HOLD bow down to the kneeling pose.
const KNEEL_HOLD := 4
## Bow strip: 0..BOW_HOLD bows the head (held while staggered), then back up.
const BOW_HOLD := 7
## The club arms (both fists on the club, in front of the chest) over the body.
const CLUB_SCALE := 0.55
const CLUB_AT := Vector2(0, -36)
const HEART_SCALE := 0.27
## How long one pose dissolves into the next when the animation changes.
const BLEND := 0.2

var _t := 0.0
var _hurt := 0.0
var _kneel_k := 0.0  # 0 standing .. 1 knelt
var _arms_a := 0.0  # club arms opacity
var _arms_i := 0
var _pose: Array = []  # [spec, frame, flip] drawn last
var _prev_pose: Array = []
var _blend := 0.0
var _key := &""


static func strip(spec: Array) -> FrameStrip:
	return FrameStrip.load_strip(DIR + spec[0] + ".png", spec[1])


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	death_fade_after = FrostGiant.DEATH_END - 0.3
	(func() -> void: enemy.health.damaged.connect(func(_i: DamageInfo, _a: float) -> void: _hurt = 0.15)).call_deferred()


func _process(delta: float) -> void:
	_t += delta
	_hurt = maxf(_hurt - delta, 0.0)
	_blend = maxf(_blend - delta / BLEND, 0.0)
	var g := enemy as FrostGiant
	if g:
		_kneel_k = move_toward(_kneel_k, 1.0 if g.is_kneeling() and g.phase != 1 else 0.0, delta * 2.5)
		_update_arms(g, delta)
	super._process(delta)


## The club arms play one continuous motion: raised during the wind-up
## (frames 0-7), swept during the strike (7-14), back to rest (15) and fade.
func _update_arms(g: FrostGiant, delta: float) -> void:
	var want := 0.0
	if not g.is_kneeling() and not g.health.is_dead and not g.on_throne():
		if g.anim == &"raise":
			want = 1.0
			_arms_i = mini(int(g.anim_t / 0.8 * 7.0), 7)
		elif g.anim == &"swing":
			if g.anim_t < 0.3:
				want = 1.0
				_arms_i = 7 + mini(int(g.anim_t / 0.3 * 7.0), 7)
			else:
				want = 1.0 if g.anim_t < 0.6 else 0.0
				_arms_i = 15
	_arms_a = move_toward(_arms_a, want, delta / 0.15)


## The pose to show now: [body strip, frame].
func _pose_now(g: FrostGiant) -> Array:
	if g.health.is_dead:
		# sink to the ground (the whole kneel strip), then break into ice
		var t := g.dead_time
		if t < FrostGiant.DEATH_FALL:
			return [KNEEL, int(t / FrostGiant.DEATH_FALL * 12.99)]
		return [DEATH, int((t - FrostGiant.DEATH_FALL) / (FrostGiant.DEATH_END - FrostGiant.DEATH_FALL) * 11.99)]
	if g.on_throne():
		return _throne_pose(g)
	if g.is_rising():
		# down from the throne: a roar as bar 2 fills
		return [ROAR, mini(int((g.rise_t - FrostGiant.RISE_BURST) * 12.0), 9)]
	if _kneel_k > 0.0:
		return [KNEEL, roundi(_kneel_k * KNEEL_HOLD)]
	match g.anim:
		&"raise", &"lift":
			# lean back into the blow
			return [WINDUP, mini(int(g.anim_t * 10.0), 6)]
		&"swing", &"stomp", &"throw":
			# come forward through the blow, back upright
			return [WINDUP, maxi(6 - int(g.anim_t * 14.0), 0)]
		&"charge":
			# head down, shoulder first
			return [KNEEL, 2]
		&"roar":
			# rear up, then hold the open-mouthed frames
			var i := int(g.anim_t * 12.0)
			if i > 9:
				i = 6 + (i - 6) % 4
			return [ROAR, i]
		&"walk":
			return [IDLE, int(_t * 12.0) % IDLE[1]]
	return [IDLE, int(_t * 8.0) % IDLE[1]]


func _throne_pose(g: FrostGiant) -> Array:
	if g.is_rising():
		# bar 1 is empty: it slumps into the throne
		return [T_SLUMP, mini(int(g.rise_t / FrostGiant.RISE_SLUMP * 17.99), 17)]
	if g.is_kneeling():
		# staggered: the head bows (heart open), lifts again at the end
		var gone := g.kneel_time - g.kneel_left
		if g.kneel_left > 0.6:
			return [T_BOW, mini(int(gone * 12.0), BOW_HOLD)]
		return [T_BOW, BOW_HOLD + 1 + mini(int((0.6 - g.kneel_left) / 0.6 * 8.0), 7)]
	match g.anim:
		&"roar":
			var i := int(g.anim_t * 12.0)
			if i > 11:
				i = 8 + (i - 8) % 4
			return [T_ROAR, i]
		&"cast":
			return [T_CAST, mini(int(g.anim_t * 12.0), 11)]
	return [T_IDLE, int(_t * 8.0) % T_IDLE[1]]


func draw_body(_f: float) -> void:
	var g := enemy as FrostGiant
	var tint := Color(1.0, 0.7, 0.7) if _hurt > 0.0 else Color.WHITE
	var key: StringName = &"dead" if g.health.is_dead else (&"rise" if g.is_rising() else (&"kneel" if g.is_kneeling() else g.anim))
	key = StringName(("t:" if g.on_throne() else "") + String(key))
	if key != _key:
		# a new animation: the old pose dissolves into the new one
		_key = key
		_prev_pose = _pose
		_blend = 1.0 if not _pose.is_empty() else 0.0
	var flip := g.facing > 0 and not g.on_throne()
	_pose = _pose_now(g) + [flip]
	var at := Vector2.ZERO
	# stomping: the whole body drops a little on impact
	if g.anim == &"stomp" and g.anim_t < 0.25:
		at.y = 3.0 * sin(g.anim_t / 0.25 * PI)
	# walking (until the walk sheet exists): a heavy sway
	if g.anim == &"walk" and not g.on_throne():
		at.y = -absf(sin(_t * 5.0)) * 2.0
	# slumped, about to burst out of the throne: it trembles
	if g.on_throne() and g.rise_t > FrostGiant.RISE_SLUMP:
		at.x = sin(_t * 60.0) * 1.5
	_body(_pose, tint, at)
	if _blend > 0.0 and not _prev_pose.is_empty():
		var c := tint
		c.a = _blend
		_body(_prev_pose, c, Vector2.ZERO)
	if g.health.is_dead:
		if g.dead_time < FrostGiant.DEATH_FALL:
			_draw_heart(g)  # still glowing, cracked, as it goes down
		else:
			_draw_heart_shatter(g, g.dead_time - FrostGiant.DEATH_FALL)
		return
	if g.heart_open() or (g.on_throne() and g.is_rising()):
		_draw_heart(g)
	if _arms_a > 0.0:
		strip(CLUB).draw(self, _arms_i, g.faced(CLUB_AT), CLUB_SCALE, g.facing < 0, Vector2(0.5, 0.75), Color(1, 1, 1, _arms_a))


func _body(pose: Array, tint: Color, at: Vector2) -> void:
	var spec: Array = pose[0]
	strip(spec).draw(self, pose[1], at, spec[3], pose[2], Vector2(0.5, spec[2]), tint)


func _heart_scale(g: FrostGiant) -> float:
	return HEART_SCALE * (FrostGiant.THRONE_SCALE / FrostGiant.SCALE if g.on_throne() else 1.0)


func _draw_heart(g: FrostGiant) -> void:
	var pos := g.heart.position
	var r := g.health.get_ratio() if g.bar() == 2 else 1.0
	var pulse := 1.0 + 0.05 * sin(_t * 8.0)
	draw_circle(pos, 22.0 * pulse, Color(0.5, 0.9, 1.0, 0.16))
	var sc := _heart_scale(g) * pulse
	if g.is_kneeling() or g.is_rising():
		strip(["h_flash", 23]).draw(self, int(_t * 14.0) % 23, pos, sc, false, Vector2(0.5, 0.5))
	elif r > 0.5:
		strip(["h_glow", 22]).draw(self, int(_t * 12.0) % 22, pos, sc, false, Vector2(0.5, 0.5))
	elif r > 0.2:
		# cracks spread as bar 2 goes from 50% to 20%
		strip(["h_crack", 22]).draw(self, int((0.5 - r) / 0.3 * 21.0), pos, sc, false, Vector2(0.5, 0.5))
	else:
		strip(["h_cracked", 21]).draw(self, int(_t * 12.0) % 21, pos, sc, false, Vector2(0.5, 0.5))


func _draw_heart_shatter(g: FrostGiant, t: float) -> void:
	var i := int(t * 12.0)
	if i < 19:
		strip(["h_shatter", 19]).draw(self, i, g.heart.position, HEART_SCALE, false, Vector2(0.5, 0.5))
