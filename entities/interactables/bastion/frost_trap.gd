class_name FrostTrap
extends Node2D
## Glowing ice plate in front of a gate. Hit it (any attack): it bursts -
## enemies within `radius` take damage and `chill_stacks` Chill (3 = Frozen,
## enemies freeze too). Recharges in `recharge` s. Position = plate centre.

@export var radius: float = 56.0
@export var damage: float = 10.0
@export var chill_stacks: int = 2
@export var recharge: float = 12.0
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")

var _cd := 0.0
var _burst := 0.0
var _t := 0.0
var _health: HealthComponent
var _hurtbox: HurtboxComponent


func _ready() -> void:
	_health = HealthComponent.new()
	_health.max_value = 1.0
	add_child(_health)
	_health.refill()
	_health.died.connect(_trigger)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.collision_layer = 16  # the player's attacks hit it
	_hurtbox.collision_mask = 0
	_hurtbox.health = _health
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 14)
	shape.shape = r
	shape.position = Vector2(0, -7)
	_hurtbox.add_child(shape)
	add_child(_hurtbox)


func is_ready() -> bool:
	return _cd <= 0.0


func _trigger() -> void:
	if not is_ready():
		_health.revive(1.0)
		return
	_cd = recharge
	_burst = 0.5
	AudioManager.play_sfx(&"slam", -4.0)
	for e in get_tree().get_nodes_in_group(&"enemy"):
		var en := e as Enemy
		if en == null or en.health.is_dead or en.global_position.distance_to(global_position) > radius:
			continue
		en.health.take_damage(DamageInfo.create(damage, self, DamageInfo.Type.MAGIC))
		for i in chill_stacks:
			en.status_effects.apply(chill, self)
	_health.revive(1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_cd = maxf(_cd - delta, 0.0)
	_burst = maxf(_burst - delta, 0.0)
	_hurtbox.monitorable = is_ready()
	queue_redraw()


func _draw() -> void:
	var ready := is_ready()
	var glow := 0.5 + 0.3 * sin(_t * 4.0) if ready else 0.15
	draw_rect(Rect2(-16, -3, 32, 3), Color(0.55, 0.8, 1.0, 0.4 + glow * 0.5))
	draw_rect(Rect2(-16, -3, 32, 3), Color(0.85, 0.95, 1.0, glow), false, 1.0)
	if ready:
		for i in 3:
			draw_rect(Rect2(-10 + i * 9, -6 - fposmod(_t * 8.0 + i * 3.0, 6.0), 2, 2), Color(1, 1, 1, 0.7))
	if _burst > 0.0:
		var k := 1.0 - _burst / 0.5
		draw_arc(Vector2(0, -6), radius * k, PI, TAU, 24, Color(0.85, 0.95, 1.0, 1.0 - k), 3.0)
		for i in 6:
			var x := -radius * k + i * radius * k * 0.4
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 0), Vector2(x + 3, 0), Vector2(x, -10 * (1.0 - k))]), Color(0.8, 0.94, 1.0, 1.0 - k))
