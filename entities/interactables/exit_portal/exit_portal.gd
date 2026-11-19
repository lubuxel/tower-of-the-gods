@tool
class_name ExitPortal
extends Area2D
## Glowing doorway used by ReachExitObjective. Detects the player body.

@export var size: Vector2 = Vector2(24, 44):
	set(v):
		size = v
		_rebuild()

var _t := 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y / 2.0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tex := SpriteAnimator.prop("exit_portal") if not Engine.is_editor_hint() else null
	if tex:
		var pulse := 0.85 + 0.15 * sin(_t * 3.0)
		draw_circle(Vector2(0, -tex.get_height() * 0.45), tex.get_width() * 0.7, Color(0.7, 0.4, 1.0, 0.1 * pulse))
		draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height()), Color(pulse, pulse, 1.0))
		return
	var r := Rect2(Vector2(-size.x / 2.0, -size.y), size)
	draw_rect(r.grow(3), Color("8f7cb8"))
	draw_rect(r, Color(0.45, 0.85, 1.0, 0.35 + 0.15 * sin(_t * 3.0)))
	for i in 4:
		var y := fmod(_t * 20.0 + i * 11.0, size.y)
		draw_line(Vector2(-size.x / 2.0 + 3, -y), Vector2(size.x / 2.0 - 3, -y), Color(1, 1, 1, 0.25), 1)
