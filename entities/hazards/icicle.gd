@tool
class_name Icicle
extends Node2D
## Icicle hanging from a ceiling. Position = where it hangs (its root).
## When the player walks under it (or every `interval` s) it shakes, drops
## dust, then falls: hurts + chills (block works, parry doesn't). It shatters
## on the ground, leaving ice shards for a moment, then grows back.

@export var length: float = 18.0
@export var damage: float = 10.0
## Player within this many px sideways (and below) triggers it. 0 = timer only.
@export var trigger_width: float = 26.0
## > 0: also falls on its own every `interval` seconds (rhythm corridors).
@export var interval: float = 0.0
@export var start_delay: float = 0.0
@export var warn_time: float = 0.6
@export var regrow_time: float = 3.5
@export var shard_time: float = 1.6
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")
## Falls once and is gone (icicles shaken loose by a boss).
@export var one_shot: bool = false

enum Fall { HANGING, SHAKING, FALLING, SHATTERED, GROWING }

var state: Fall = Fall.HANGING
var _t := 0.0
var _timer := 0.0
var _vel := 0.0
var _drop := Vector2.ZERO  # tip offset while falling
var _ground_y := 0.0  # local y of the ground under it
var _hit_done := false
var _grow := 1.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"scales_with_difficulty")
	_timer = start_delay if interval > 0.0 else 0.0
	_ground_y = _find_ground()


func apply_difficulty(d: DifficultyData) -> void:
	damage *= d.enemy_damage_mult
	warn_time /= maxf(d.enemy_speed_mult, 0.5)
	# Easy: only falls when you walk under it; Hard / Hell: faster rhythm
	if interval > 0.0:
		if d.order == 0 and trigger_width > 0.0:
			interval = 0.0
		else:
			interval *= [1.0, 1.0, 0.8, 0.7][clampi(d.order, 0, 3)]


func _find_ground() -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, length + 2), global_position + Vector2(0, 900), 1)
	var hit := space.intersect_ray(q)
	return (hit.position.y - global_position.y) if hit else 900.0


func _player() -> Player:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return p if p and not p.health.is_dead else null


func _active() -> bool:
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return f == null or not f.is_ancestor_of(self) or f.phase == BaseFloor.Phase.CHALLENGE


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	match state:
		Fall.HANGING:
			if not _active():
				return
			var p := _player()
			var triggered := false
			if p and trigger_width > 0.0:
				var d := p.global_position - global_position
				triggered = absf(d.x) < trigger_width and d.y > 0.0 and d.y < _ground_y + 40.0
			if interval > 0.0:
				_timer -= delta
				if _timer <= 0.0:
					triggered = true
			if triggered:
				state = Fall.SHAKING
				_timer = warn_time
				AudioManager.play_sfx(&"warn", -14.0)
		Fall.SHAKING:
			_timer -= delta
			if _timer <= 0.0:
				state = Fall.FALLING
				_vel = 60.0
				_hit_done = false
		Fall.FALLING:
			_vel = minf(_vel + 900.0 * delta, 520.0)
			_drop.y += _vel * delta
			_check_hit()
			if _drop.y + length >= _ground_y:
				_shatter()
		Fall.SHATTERED:
			_timer -= delta
			_check_shards()
			if _timer <= 0.0:
				if one_shot:
					queue_free()
					return
				state = Fall.GROWING
				_grow = 0.0
				_drop = Vector2.ZERO
		Fall.GROWING:
			_grow = minf(_grow + delta / maxf(regrow_time, 0.1), 1.0)
			if _grow >= 1.0:
				state = Fall.HANGING
				_timer = interval
	queue_redraw()


## Starts shaking now (a boss stomp shook the ceiling).
func drop_now() -> void:
	if state == Fall.HANGING:
		state = Fall.SHAKING
		_timer = warn_time


func _shatter() -> void:
	state = Fall.SHATTERED
	_timer = shard_time
	_drop.y = _ground_y - length
	AudioManager.play_sfx(&"hit", -8.0)


func _hit_player(p: Player, amount: float, blockable: bool) -> void:
	var info := DamageInfo.create(amount, self, DamageInfo.Type.PHYSICAL)
	info.can_be_parried = false
	info.can_be_blocked = blockable
	info.knockback = Vector2(0, -60)
	if chill:
		info.status_effects = [chill]
	p.hurtbox.receive_hit(info)


## Falling tip vs the player's body.
func _check_hit() -> void:
	if _hit_done:
		return
	var p := _player()
	if p == null:
		return
	var tip := global_position + _drop + Vector2(0, length)
	var size: Vector2 = Player.CROUCH_SIZE if p.is_crouching else Player.STAND_SIZE
	var body := Rect2(p.global_position + Vector2(-size.x / 2.0, -size.y), size)
	if body.grow(2.0).has_point(tip) or body.grow(2.0).has_point(tip - Vector2(0, length * 0.5)):
		_hit_done = true
		_hit_player(p, damage, true)
		_shatter()


## Shards on the ground: step on them = small hit (jump over).
func _check_shards() -> void:
	var p := _player()
	if p == null or _hit_done or _timer < 0.2:
		return
	var ground := global_position + Vector2(0, _ground_y)
	var d := p.global_position - ground
	if absf(d.x) < 10.0 and absf(d.y) < 4.0:
		_hit_done = true
		_hit_player(p, damage * 0.4, false)


func _draw() -> void:
	var ice := Color("bfe6ff")
	var edge := Color("6fa8d0")
	match state:
		Fall.SHATTERED:
			var g := Vector2(0, _ground_y)
			var a := clampf(_timer / 0.4, 0.0, 1.0)
			for i in 4:
				var x := -9.0 + i * 6.0
				var h := 4.0 + float((i * 7) % 5)
				draw_colored_polygon(PackedVector2Array([g + Vector2(x - 2, 0), g + Vector2(x + 2, 0), g + Vector2(x, -h)]), Color(ice, a))
			return
		Fall.GROWING:
			_draw_spike(Vector2.ZERO, length * _grow, ice, edge)
			return
	var off := _drop
	if state == Fall.SHAKING:
		off.x = sin(_t * 70.0) * 1.2
		# falling dust: the warning
		for i in 3:
			var y := fmod(_t * 60.0 + i * 9.0, 26.0)
			draw_rect(Rect2(Vector2(-3 + i * 3, length + y), Vector2(1.5, 1.5)), Color(1, 1, 1, 0.7))
	_draw_spike(off, length, ice, edge)
	if state == Fall.FALLING:
		draw_line(off + Vector2(0, -6), off + Vector2(0, -16), Color(1, 1, 1, 0.35), 3.0)


func _draw_spike(off: Vector2, l: float, ice: Color, edge: Color) -> void:
	var w := 4.0 + l * 0.12
	draw_colored_polygon(PackedVector2Array([off + Vector2(-w, 0), off + Vector2(w, 0), off + Vector2(0, l)]), ice)
	draw_line(off + Vector2(w, 0), off + Vector2(0, l), edge, 1.0)
	draw_line(off + Vector2(-w * 0.4, 1), off + Vector2(-w * 0.1, l * 0.6), Color(1, 1, 1, 0.7), 1.0)
	draw_rect(Rect2(off + Vector2(-w - 1, -2), Vector2(w * 2 + 2, 3)), Color("e8f4ff"))
