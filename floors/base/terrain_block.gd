@tool
class_name TerrainBlock
extends StaticBody2D
## Placeholder solid block: set `size` in the inspector and it builds its own
## collision + drawing. Position = top-left corner. Swap for a TileMap later.

@export var size: Vector2 = Vector2(64, 16):
	set(v):
		size = v
		_rebuild()
@export var color: Color = Color("4a4060"):
	set(v):
		color = v
		queue_redraw()
## Platform you can jump through from below.
@export var one_way: bool = false:
	set(v):
		one_way = v
		_rebuild()

var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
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
	_shape.position = size / 2.0
	_shape.one_way_collision = one_way
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), color.lightened(0.25))
