class_name HangingLantern
extends Node2D
## Lantern hanging from a chain in a dark crypt. Hit it (attack / skill): it
## falls, shatters and burns on the ground for `burn_time` s — light that
## shows the way and reveals wraiths. A new one is hung after `respawn_time`.
## Position = where the chain hangs from; `drop` = chain length.

@export var drop: float = 24.0
@export var burn_time: float = 10.0
@export var respawn_time: float = 14.0
@export var radius: float = 70.0

enum LState { HANGING, FALLING, BURNING, GONE }

var state: LState = LState.HANGING
var _y := 0.0  # lantern offset under the chain
var _vel := 0.0
var _timer := 0.0
var _ground := 0.0
var _t := 0.0
var _light: PointLight2D
var _hurtbox: HurtboxComponent
var _health: HealthComponent


func _ready() -> void:
	add_to_group(&"light_source")
	_y = drop
	_health = HealthComponent.new()
	_health.max_value = 1.0
	add_child(_health)
	_health.refill()
	_health.died.connect(_fall)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.health = _health
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, 12)
	shape.shape = r
	_hurtbox.add_child(shape)
	add_child(_hurtbox)
	_hurtbox.position = Vector2(0, _y + 4)
	_light = LightSources.make_light(34.0, Color("ffcf7a"), 0.9)
	add_child(_light)
	_light.position = Vector2(0, _y + 4)
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, drop + 12), global_position + Vector2(0, 900), 1)
	_ground = drop + 12.0
	var hit := get_world_2d().direct_space_state.intersect_ray(q) if is_inside_tree() else {}
	if hit:
		_ground = hit.position.y - global_position.y


func get_light_radius() -> float:
	match state:
		LState.HANGING:
			return 34.0
		LState.FALLING, LState.BURNING:
			return radius * (1.0 if state == LState.BURNING else 0.6)
	return 0.0


func is_warm() -> bool:
	return state == LState.BURNING


func _fall() -> void:
	if state != LState.HANGING:
		return
	state = LState.FALLING
	_vel = 0.0
	_hurtbox.set_deferred("monitorable", false)
	AudioManager.play_sfx(&"hit", -8.0)


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		LState.FALLING:
			_vel = minf(_vel + 900.0 * delta, 500.0)
			_y += _vel * delta
			if _y >= _ground - 4.0:
				_y = _ground - 4.0
				state = LState.BURNING
				_timer = burn_time
		LState.BURNING:
			_timer -= delta
			if _timer <= 0.0:
				state = LState.GONE
				_timer = respawn_time
		LState.GONE:
			_timer -= delta
			if _timer <= 0.0:
				state = LState.HANGING
				_y = drop
				_health.revive(1.0)
				_hurtbox.set_deferred("monitorable", true)
	_light.position = Vector2(0, _y + 4)
	_light.enabled = state != LState.GONE
	var target := get_light_radius() / 128.0
	_light.texture_scale = lerpf(_light.texture_scale, maxf(target, 0.01), 0.15)
	queue_redraw()


func _draw() -> void:
	var chain_end := _y if state == LState.HANGING else drop * 0.4
	var y := 0.0
	while y < chain_end:
		draw_rect(Rect2(-1, y, 2, 3), Color("4a5068"))
		y += 5.0
	match state:
		LState.HANGING, LState.FALLING:
			var p := Vector2(0, _y)
			draw_rect(Rect2(p + Vector2(-5, 0), Vector2(10, 2)), Color("3a2c2a"))
			draw_rect(Rect2(p + Vector2(-4, 2), Vector2(8, 9)), Color(1.0, 0.8, 0.45, 0.9))
			draw_rect(Rect2(p + Vector2(-4, 2), Vector2(8, 9)), Color("3a2c2a"), false, 1.0)
			draw_rect(Rect2(p + Vector2(-5, 11), Vector2(10, 2)), Color("3a2c2a"))
		LState.BURNING:
			var g := Vector2(0, _ground)
			var f := clampf(_timer / 2.0, 0.2, 1.0)
			for i in 3:
				var x := (i - 1) * 6.0
				var h := (7.0 + 3.0 * sin(_t * 9.0 + i * 2.0)) * f
				draw_colored_polygon(PackedVector2Array([g + Vector2(x - 3, 0), g + Vector2(x + 3, 0), g + Vector2(x, -h)]), Color("ff9f40"))
			draw_rect(Rect2(g + Vector2(-8, -2), Vector2(16, 2)), Color("3a2c2a"))
