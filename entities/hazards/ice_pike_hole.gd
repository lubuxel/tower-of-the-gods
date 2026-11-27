@tool
class_name IcePikeHole
extends Node2D
## Hole in the lake ice with an Ice Pike under it. While the player is near,
## every few seconds bubbles rise (`warn_time`), then the pike leaps out in
## an arc and dives back: hit = damage + Chill (block works, parry doesn't).
## Hitting the pike in the air knocks it out (a little gold). On Hell two
## pikes leap one after the other. Position = the hole (water line).

@export var damage: float = 9.0
@export var jump_height: float = 80.0
@export var jump_dx: float = 50.0
@export var flight_time: float = 1.0
@export var warn_time: float = 0.7
@export var wait_min: float = 2.5
@export var wait_max: float = 4.5
@export var trigger_range: float = 260.0
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")

enum PState { WAIT, BUBBLES, LEAP }

var state: PState = PState.WAIT
var double := false
var _timer := 1.5
var _t := 0.0
var _leaps: Array[Dictionary] = []  # { t, dir, hit, dead, delay }
var _hurtbox: HurtboxComponent
var _health: HealthComponent
var _shape: CollisionShape2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"scales_with_difficulty")
	_health = HealthComponent.new()
	_health.max_value = 1.0
	add_child(_health)
	_health.refill()
	_health.died.connect(_knocked_out)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.health = _health
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 8)
	_shape.shape = r
	_shape.disabled = true
	_hurtbox.add_child(_shape)
	add_child(_hurtbox)


func apply_difficulty(d: DifficultyData) -> void:
	damage *= d.enemy_damage_mult
	warn_time /= maxf(d.enemy_speed_mult, 0.5)
	double = d.order >= 3


func _active() -> bool:
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return f == null or not f.is_ancestor_of(self) or f.phase == BaseFloor.Phase.CHALLENGE


func _player() -> Player:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return p if p and not p.health.is_dead else null


## Where leap `l` is now (local).
func _fish_pos(l: Dictionary) -> Vector2:
	var k: float = clampf(l.t / flight_time, 0.0, 1.0)
	return Vector2(l.dir * jump_dx * k, -4.0 * jump_height * k * (1.0 - k))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	var p := _player()
	match state:
		PState.WAIT:
			if not _active() or p == null or p.global_position.distance_to(global_position) > trigger_range:
				return
			_timer -= delta
			if _timer <= 0.0:
				state = PState.BUBBLES
				_timer = warn_time
		PState.BUBBLES:
			_timer -= delta
			if _timer <= 0.0:
				state = PState.LEAP
				var dir := 1.0 if p == null or p.global_position.x >= global_position.x else -1.0
				_leaps = [{"t": 0.0, "dir": dir, "hit": false, "dead": false, "delay": 0.0}]
				if double:
					_leaps.append({"t": 0.0, "dir": -dir, "hit": false, "dead": false, "delay": 0.35})
				_health.revive(1.0)
				_shape.set_deferred("disabled", false)
				AudioManager.play_sfx(&"dash", -10.0)
		PState.LEAP:
			var done := true
			for l in _leaps:
				if l.delay > 0.0:
					l.delay -= delta
					done = false
					continue
				l.t += delta * (1.6 if l.dead else 1.0)
				if l.t < flight_time:
					done = false
				if not l.dead and not l.hit and p:
					var fp := global_position + _fish_pos(l)
					var size: Vector2 = Player.CROUCH_SIZE if p.is_crouching else Player.STAND_SIZE
					if Rect2(p.global_position + Vector2(-size.x / 2.0, -size.y), size).grow(4.0).has_point(fp):
						l.hit = true
						var info := DamageInfo.create(damage, self, DamageInfo.Type.PHYSICAL)
						info.can_be_parried = false
						info.knockback = Vector2(l.dir * 120.0, -80.0)
						info.status_effects = [chill]
						p.hurtbox.receive_hit(info)
			if not _leaps.is_empty():
				_hurtbox.position = _fish_pos(_leaps[0])
			if done:
				state = PState.WAIT
				_timer = randf_range(wait_min, wait_max)
				_shape.set_deferred("disabled", true)
	queue_redraw()


func _knocked_out() -> void:
	if _leaps.is_empty():
		return
	_leaps[0].dead = true
	_shape.set_deferred("disabled", true)
	var c := GameState.character
	if c:
		c.gold += 2
		DamageNumber.spawn(get_parent(), global_position + _fish_pos(_leaps[0]) + Vector2(0, -10), 2, false, Color("ffd36b"))
	AudioManager.play_sfx(&"coin", -6.0)


func _draw() -> void:
	# the hole
	draw_rect(Rect2(-12, -1, 24, 3), Color("0f2a44"))
	draw_rect(Rect2(-13, -2, 26, 1), Color("dff4ff"))
	if state == PState.BUBBLES:
		for i in 4:
			var y := -fposmod(_t * 40.0 + i * 5.0, 16.0)
			draw_circle(Vector2(-6 + i * 4, y), 1.5, Color(0.85, 0.95, 1.0, 0.85))
	elif state == PState.LEAP:
		for l in _leaps:
			if l.delay > 0.0 or l.t >= flight_time:
				continue
			var p := _fish_pos(l)
			var k: float = l.t / flight_time
			var ang := atan2(-4.0 * jump_height * (1.0 - 2.0 * k) / flight_time, l.dir * jump_dx / flight_time)
			draw_set_transform(p, ang)
			var body := Color("6f9ac8") if not l.dead else Color("8a9ab0")
			draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(0, -4), Vector2(9, 0), Vector2(0, 4)]), body)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-13, -4), Vector2(-13, 4)]), body.darkened(0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(3, -3), Vector2(7, -7), Vector2(6, -2)]), Color("bfe6ff"))
			draw_rect(Rect2(5, -1, 2, 2), Color.WHITE if not l.dead else Color.BLACK)
			draw_set_transform(Vector2.ZERO)
