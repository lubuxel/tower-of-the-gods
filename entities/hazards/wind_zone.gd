@tool
class_name WindZone
extends Node2D
## Icy gusts. Position = top-left; set `size`. Blows `blow_time` s then rests
## `rest_time` s; snow streaks warn `warn_time` s before each gust. While
## blowing, the player inside is pushed sideways (strong in the air).

@export var size: Vector2 = Vector2(200, 120):
	set(v):
		size = v
		queue_redraw()
## +1 blows right, -1 left.
@export_range(-1, 1, 2) var direction: int = 1
## Speed added to the player's movement while inside.
@export var strength: float = 120.0
@export var blow_time: float = 2.0
@export var rest_time: float = 2.0
@export var warn_time: float = 0.6
@export var start_delay: float = 0.0
## Reverse the direction after every gust (alternating shafts).
@export var alternate: bool = false

var _t := 0.0
var _cycle := 0.0
var _dir := 1
var _flakes: Array[Vector2] = []


func _ready() -> void:
	_dir = direction
	_cycle = -start_delay
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	for i in int(size.x * size.y / 900.0) + 6:
		_flakes.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))
	if not Engine.is_editor_hint():
		add_to_group(&"scales_with_difficulty")


func apply_difficulty(d: DifficultyData) -> void:
	strength *= lerpf(1.0, d.enemy_speed_mult, 0.5)


func is_blowing() -> bool:
	return _cycle >= 0.0 and _cycle < blow_time


func is_warning() -> bool:
	return _cycle >= blow_time + rest_time - warn_time or (_cycle < 0.0 and _cycle >= -warn_time)


func _active() -> bool:
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return f == null or not f.is_ancestor_of(self) or f.phase == BaseFloor.Phase.CHALLENGE


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _active():
		_cycle += delta
		if _cycle >= blow_time + rest_time:
			_cycle -= blow_time + rest_time
			if alternate:
				_dir = -_dir
	if is_blowing():
		var p := get_tree().get_first_node_in_group(&"player") as Player
		if p and Rect2(global_position, size).has_point(p.global_position + Vector2(0, -10)):
			p.push_wind(_dir * strength * (1.0 if not p.is_on_floor() else 0.6))
	for i in _flakes.size():
		var speed := 220.0 if is_blowing() else (60.0 if is_warning() else 8.0)
		var f := _flakes[i]
		f.x = fposmod(f.x + _dir * speed * delta, size.x)
		f.y = fposmod(f.y + (20.0 + (i % 3) * 8.0) * delta, size.y)
		_flakes[i] = f
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.8, 1.0, 0.15))
	var blowing := is_blowing()
	var warning := is_warning()
	for f in _flakes:
		if blowing:
			draw_line(f, f - Vector2(_dir * 10.0, 0), Color(0.9, 0.97, 1.0, 0.75), 1.0)
		elif warning:
			draw_line(f, f - Vector2(_dir * 4.0, 0), Color(0.9, 0.97, 1.0, 0.55), 1.0)
		else:
			draw_rect(Rect2(f, Vector2(1.5, 1.5)), Color(0.9, 0.97, 1.0, 0.35))
	if warning and not blowing:
		# arrow on the side the gust comes from
		var x := 6.0 if _dir > 0 else size.x - 6.0
		var y := size.y / 2.0
		var a := 0.4 + 0.4 * sin(_t * 12.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 6), Vector2(x, y + 6), Vector2(x + _dir * 9.0, y)]), Color(0.9, 0.97, 1.0, a))
