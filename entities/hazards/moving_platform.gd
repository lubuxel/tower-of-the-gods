@tool
class_name MovingPlatform
extends AnimatableBody2D
## Solid platform moving back and forth along `travel`. Position = start
## (top-left). Speed scales with the difficulty.

@export var size: Vector2 = Vector2(56, 8):
	set(v):
		size = v
		_rebuild()
@export var travel: Vector2 = Vector2(120, 0)
@export var speed: float = 50.0
@export var pause: float = 0.4
@export var color: Color = Color("8f7cb8")

var _start: Vector2
var _t: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	_start = position
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group(&"scales_with_difficulty")


func apply_difficulty(d: DifficultyData) -> void:
	speed *= d.enemy_speed_mult


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size / 2.0
	queue_redraw()


## Extra offset on top of the travel (sinking floes...).
func _extra_offset(_delta: float) -> Vector2:
	return Vector2.ZERO


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var extra := _extra_offset(delta)
	if travel == Vector2.ZERO:
		position = _start + extra
		return
	var leg := travel.length() / maxf(speed, 1.0)
	var cycle := 2.0 * (leg + pause)
	_t = fmod(_t + delta, cycle)
	var k: float
	if _t < leg:
		k = _t / leg
	elif _t < leg + pause:
		k = 1.0
	elif _t < 2.0 * leg + pause:
		k = 1.0 - (_t - leg - pause) / leg
	else:
		k = 0.0
	position = _start + travel * smoothstep(0.0, 1.0, k) + extra


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), color.lightened(0.3))
	if Engine.is_editor_hint():
		draw_line(size / 2.0, size / 2.0 + travel, Color(1, 1, 1, 0.4), 1.0)
