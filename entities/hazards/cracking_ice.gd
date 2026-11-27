@tool
class_name CrackingIce
extends TerrainBlock
## Thin ice platform: cracks while the player stands on it, shatters after
## `break_time` s (per difficulty, Easy .. Hell), grows back after `regrow_time`.

@export var break_times: Array[float] = [1.2, 0.8, 0.6, 0.45]
@export var regrow_time: float = 3.0

var break_time := 0.8
var _crack := 0.0  # 0 .. 1
var _gone := 0.0
var _t := 0.0


func _ready() -> void:
	icy = true
	super._ready()
	if not Engine.is_editor_hint():
		add_to_group(&"scales_with_difficulty")


func apply_difficulty(d: DifficultyData) -> void:
	if break_times.size() > d.order:
		break_time = break_times[d.order]


func is_broken() -> bool:
	return _gone > 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			_set_solid(true)
		queue_redraw()
		return
	if _player_on_me():
		_crack += delta / maxf(break_time, 0.05)
		if _crack >= 1.0:
			_crack = 0.0
			_gone = regrow_time
			_set_solid(false)
			AudioManager.play_sfx(&"hit", -10.0)
		queue_redraw()
	elif _crack > 0.0:
		_crack = maxf(_crack - delta * 0.25, 0.0)  # slowly freezes again
		queue_redraw()


func _player_on_me() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or not p.is_on_floor():
		return false
	for i in p.get_slide_collision_count():
		if p.get_slide_collision(i).get_collider() == self:
			return true
	return false


func _set_solid(on: bool) -> void:
	if _shape:
		_shape.set_deferred("disabled", not on)
	visible = true


func _draw() -> void:
	if _gone > 0.0:
		# shards falling, then a faint outline growing back
		var a := clampf(1.0 - (regrow_time - _gone) / 0.4, 0.0, 1.0)
		for i in int(size.x / 8.0):
			var y := (regrow_time - _gone) * 120.0 + float(i % 3) * 4.0
			draw_rect(Rect2(4 + i * 8, y, 3, 3), Color(0.75, 0.9, 1.0, a))
		var g := clampf(1.0 - _gone / regrow_time, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.9, 1.0, 0.25 * g), false, 1.0)
		return
	var shake := Vector2(sin(_t * 60.0) * _crack * 1.2, 0)
	draw_set_transform(shake)
	_draw_ice()
	# cracks spread as it weakens
	if _crack > 0.05:
		var c := Color(1, 1, 1, 0.85)
		var n := 1 + int(_crack * 4.0)
		for i in n:
			var x := size.x * (0.2 + 0.6 * float(i) / maxf(n, 1))
			draw_line(Vector2(x, 0), Vector2(x + 4, size.y * 0.6), c, 1.0)
			draw_line(Vector2(x + 4, size.y * 0.6), Vector2(x - 2, size.y), c, 1.0)
	draw_set_transform(Vector2.ZERO)
