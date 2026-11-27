class_name FrostMist
extends Node2D
## Freezing mist rising from the bottom of a climb. Starts `start_delay` s
## after the challenge begins and rises at `speed` px/s up to `top_y`. Inside
## it the player gets a Chill stack every `chill_interval` s and some damage
## (3 stacks = Frozen). Warm braziers protect from it. Put it at x = 0;
## `width` covers the room.

@export var start_y: float = 360.0
@export var top_y: float = -1400.0
@export var speed: float = 12.0
@export var start_delay: float = 8.0
## Start delay per difficulty (Easy .. Hell), replaces start_delay.
@export var start_delays: Array[float] = [20.0, 10.0, 8.0, 6.0]
@export var width: float = 1000.0
@export var chill_interval: float = 0.9
@export var damage_per_second: float = 4.0
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")

## Current surface (world y). Everything below is mist.
var surface_y: float
var _t := 0.0
var _started := 0.0
var _chill_timer := 0.0
var _dmg := 0.0


func _ready() -> void:
	surface_y = start_y
	z_index = 5
	add_to_group(&"scales_with_difficulty")


func apply_difficulty(d: DifficultyData) -> void:
	if start_delays.size() > d.order:
		start_delay = start_delays[d.order]
	speed *= lerpf(1.0, d.enemy_speed_mult, 0.7)
	damage_per_second *= d.enemy_damage_mult


func _floor() -> BaseFloor:
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return f if f and f.is_ancestor_of(self) else null


func is_rising() -> bool:
	return _started >= start_delay and surface_y > top_y


func _physics_process(delta: float) -> void:
	_t += delta
	var f := _floor()
	if f and f.phase != BaseFloor.Phase.CHALLENGE:
		return
	_started += delta
	if is_rising():
		surface_y = maxf(surface_y - speed * delta, top_y)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or p.health.is_dead:
		return
	if p.global_position.y - 6.0 > surface_y and not Brazier.protects(p):
		_chill_timer -= delta
		_dmg += damage_per_second * delta
		if _chill_timer <= 0.0:
			_chill_timer = chill_interval
			p.status_effects.apply(chill, self)
		if _dmg >= 1.0:
			var info := DamageInfo.create(floorf(_dmg), self, DamageInfo.Type.TRUE)
			info.can_be_parried = false
			info.can_be_blocked = false
			info.ignores_dodge = true
			p.health.take_damage(info)
			_dmg -= floorf(_dmg)
	else:
		_chill_timer = minf(_chill_timer, 0.3)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var y := surface_y - global_position.y
	var bottom := start_y + 600.0 - global_position.y
	draw_rect(Rect2(0, y + 10, width, bottom - y), Color(0.62, 0.82, 0.95, 0.42))
	# wavy surface layers
	for layer in 3:
		var pts := PackedVector2Array()
		var amp := 4.0 + layer * 2.0
		var yy := y + layer * 5.0
		var x := 0.0
		while x <= width:
			pts.append(Vector2(x, yy + sin(x * 0.03 + _t * (1.2 + layer * 0.5)) * amp))
			x += 16.0
		pts.append(Vector2(width, yy + 14.0))
		pts.append(Vector2(0, yy + 14.0))
		draw_colored_polygon(pts, Color(0.78, 0.9, 1.0, 0.22 + layer * 0.08))
	# drifting specks
	for i in 30:
		var px := fposmod(i * 97.0 + _t * (10.0 + i % 5 * 4.0), width)
		var py := y + 6.0 + fposmod(i * 37.0 - _t * 6.0, 60.0)
		draw_rect(Rect2(px, py, 2, 2), Color(1, 1, 1, 0.5))
