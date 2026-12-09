class_name SpriteJuice
extends RefCounted
## Smooth in-between motion for sprites drawn from few frames: every rendered
## frame (60+ FPS) it bends the sprite a little on top of its animation —
## breathing when idle, bob + lean when running, stretch in the air, squash on
## landing / hits, afterimages for dashes and lunges, shake when hurt.
## The sprite's origin must be at the feet (SpriteAnimator does that).

## Afterimage tint.
var ghost_color := Color(0.78, 0.62, 1.0, 0.55)
## How strong everything is (big bosses use less).
var strength := 1.0

var _sprite: AnimatedSprite2D
var _t := 0.0
var _run_phase := 0.0
var _scale := Vector2.ONE
var _rot := 0.0
var _off := Vector2.ZERO
var _imp := Vector2.ZERO
var _imp_v := Vector2.ZERO
var _shake := 0.0
var _ghost_wait := 0.0
var _base := Vector2.ONE  # the sprite's own scale (hi-res art drawn smaller)


func _init(sprite: AnimatedSprite2D) -> void:
	_sprite = sprite
	_base = sprite.scale


## Quick squash / stretch: (+x, -y) = squash, (-x, +y) = stretch.
func punch(amount: Vector2) -> void:
	_imp = (_imp + amount * strength).clamp(Vector2(-0.4, -0.4), Vector2(0.4, 0.4))


func shake(seconds: float) -> void:
	_shake = maxf(_shake, seconds)


## `state`: idle / run / walk / jump / fall / dash / attack / hurt / other.
## `ghosts`: leave afterimages this frame (into `ghost_parent`).
func update(delta: float, state: StringName, vel: Vector2, facing: int, ghosts: bool = false, ghost_parent: Node = null) -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		return
	# a long frame (loading, a hitch) must not blow the springs up
	delta = minf(delta, 1.0 / 30.0)
	_t += delta
	var ts := Vector2.ONE
	var tr := 0.0
	var to := Vector2.ZERO
	var s := strength
	match state:
		&"idle", &"block", &"crouch", &"stunned":
			var b := sin(_t * 2.6)
			ts = Vector2(1.0 - 0.012 * b * s, 1.0 + 0.024 * b * s)
		&"run", &"walk", &"chase":
			var sp := absf(vel.x)
			_run_phase += delta * (4.0 + sp * 0.06)
			var k := clampf(sp / 140.0, 0.0, 1.0)
			to.y = -absf(sin(_run_phase)) * 1.2 * k * s
			ts = Vector2(1.0 + 0.02 * k * s * cos(_run_phase * 2.0), 1.0 - 0.02 * k * s * cos(_run_phase * 2.0))
			tr = facing * 0.05 * k * s
		&"jump":
			ts = Vector2(1.0 - 0.07 * s, 1.0 + 0.09 * s)
			tr = clampf(vel.x * 0.0004, -0.08, 0.08) * s
		&"fall":
			var k := clampf(vel.y / 380.0, 0.0, 1.0)
			ts = Vector2(1.0 - 0.06 * k * s, 1.0 + 0.08 * k * s)
			tr = clampf(vel.x * 0.0004, -0.08, 0.08) * s
		&"dash":
			ts = Vector2(1.0 + 0.1 * s, 1.0 - 0.08 * s)
			tr = facing * 0.12 * s
	# ease towards the pose, springy impulse on top
	var e := 1.0 - exp(-16.0 * delta)
	_scale = _scale.lerp(ts, e)
	_rot = lerpf(_rot, tr, e)
	_off = _off.lerp(to, e)
	_imp_v += (-_imp * 420.0 - _imp_v * 24.0) * delta
	_imp += _imp_v * delta
	_imp = _imp.clamp(Vector2(-0.4, -0.4), Vector2(0.4, 0.4))
	if not (is_finite(_imp.x) and is_finite(_imp.y)):
		_imp = Vector2.ZERO
		_imp_v = Vector2.ZERO
	var shake_off := Vector2.ZERO
	if _shake > 0.0:
		_shake -= delta
		shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)) * 1.5 * s
	_sprite.scale = (_scale + _imp).max(Vector2(0.6, 0.6)) * _base
	_sprite.rotation = _rot
	_sprite.position = _off + shake_off
	if ghosts and ghost_parent:
		_ghost_wait -= delta
		if _ghost_wait <= 0.0:
			_ghost_wait = 0.035
			_spawn_ghost(ghost_parent)
	else:
		_ghost_wait = 0.0


func _spawn_ghost(parent: Node) -> void:
	if _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(_sprite.animation):
		return
	var tex := _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	if tex == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.centered = _sprite.centered
	g.offset = _sprite.offset
	g.flip_h = _sprite.flip_h
	g.texture_filter = _sprite.texture_filter
	g.modulate = ghost_color
	g.z_index = -1
	parent.add_child(g)
	g.global_transform = _sprite.global_transform
	g.reset_physics_interpolation()
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)
