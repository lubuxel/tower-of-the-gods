class_name IceWallLever
extends Interactable
## Lever by a gate: E raises an ice wall across the gate for `hold_times` s,
## then it needs `cooldowns` s (per difficulty). Enemies pushing against the
## wall crack it faster. Position = the lever; `wall_at` = wall base (local),
## `wall_size` its size.

@export var wall_at: Vector2 = Vector2(40, 0)
@export var wall_size: Vector2 = Vector2(14, 70)
@export var hold_times: Array[float] = [10.0, 8.0, 7.0, 6.0]
@export var cooldowns: Array[float] = [15.0, 20.0, 22.0, 25.0]

var hold_time := 8.0
var cooldown := 20.0
var _up := 0.0  # time left raised
var _cd := 0.0
var _wall: StaticBody2D
var _wall_shape: CollisionShape2D
var _t := 0.0


func _ready() -> void:
	super._ready()
	prompt_key = "PROMPT_ICE_WALL"
	add_to_group(&"scales_with_difficulty")
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 30)
	shape.shape = r
	shape.position = Vector2(0, -15)
	add_child(shape)
	_wall = StaticBody2D.new()
	_wall.collision_layer = 1
	_wall.collision_mask = 0
	_wall_shape = CollisionShape2D.new()
	var wr := RectangleShape2D.new()
	wr.size = wall_size
	_wall_shape.shape = wr
	_wall_shape.position = wall_at + Vector2(0, -wall_size.y / 2.0)
	_wall_shape.disabled = true
	_wall.add_child(_wall_shape)
	add_child(_wall)


func apply_difficulty(d: DifficultyData) -> void:
	var o := clampi(d.order, 0, 3)
	hold_time = hold_times[o]
	cooldown = cooldowns[o]


func is_raised() -> bool:
	return _up > 0.0


func is_ready() -> bool:
	return _up <= 0.0 and _cd <= 0.0


func _on_interact(_player: Node) -> void:
	if not is_ready():
		return
	_up = hold_time
	_wall_shape.set_deferred("disabled", false)
	AudioManager.play_sfx(&"block", 0.0)


func get_prompt() -> String:
	if is_raised():
		return ""
	if _cd > 0.0:
		return tr("PROMPT_ICE_WALL_WAIT") % ceili(_cd)
	return tr(prompt_key)


func _physics_process(delta: float) -> void:
	_t += delta
	if _up > 0.0:
		var pushing := 0
		for e in get_tree().get_nodes_in_group(&"enemy"):
			var en := e as Enemy
			if en and not en.health.is_dead and en.global_position.distance_to(global_position + wall_at) < 26.0:
				pushing += 1
		_up -= delta * (1.0 + 0.5 * pushing)
		if _up <= 0.0:
			_up = 0.0
			_cd = cooldown
			_wall_shape.set_deferred("disabled", true)
			AudioManager.play_sfx(&"hit", -4.0)
	elif _cd > 0.0:
		_cd -= delta
	queue_redraw()


func _draw() -> void:
	# lever
	draw_rect(Rect2(-6, -4, 12, 4), Color("4a5672"))
	var ang := -0.6 if is_raised() else 0.6
	var tip := Vector2(sin(ang) * 14.0, -cos(ang) * 14.0 - 4.0)
	draw_line(Vector2(0, -4), tip, Color("8a6a4a"), 2.0)
	var knob := Color("7ad86a") if is_ready() else (Color("8fd0ff") if is_raised() else Color("ff7a5a"))
	draw_circle(tip, 3.0, knob)
	if _up > 0.0:
		var r := Rect2(wall_at + Vector2(-wall_size.x / 2.0, -wall_size.y), wall_size)
		var crack := 1.0 - _up / maxf(hold_time, 0.1)
		draw_rect(r, Color(0.75, 0.92, 1.0, 0.85))
		draw_rect(r, Color(0.45, 0.7, 0.95), false, 1.0)
		for i in int(crack * 5.0):
			var y := r.position.y + 8.0 + i * 12.0
			draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y + 5), Color(1, 1, 1, 0.8), 1.0)
