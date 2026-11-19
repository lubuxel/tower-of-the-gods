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
	if one_way:
		_draw_planks()
		return
	# stone bricks
	draw_rect(Rect2(Vector2.ZERO, size), color.darkened(0.35))
	var bh := 8.0
	var bw := 16.0
	var r := 0
	var y := 0.0
	while y < size.y:
		var h := minf(bh, size.y - y)
		var x := -bw / 2.0 if r % 2 else 0.0
		while x < size.x:
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + bw, size.x)
			if x1 - x0 > 1.0:
				var v := float(hash(Vector2i(int(x + position.x), r)) % 100) / 100.0 * 0.12 - 0.06
				var c := color.lightened(v) if v > 0.0 else color.darkened(-v)
				draw_rect(Rect2(x0 + 0.5, y + 0.5, x1 - x0 - 1.0, h - 1.0), c.darkened(minf(y / 60.0, 0.4)))
			x += bw
		y += bh
		r += 1
	# lit top edge + a little moss
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), color.lightened(0.3))
	var mx := 3.0
	while mx < size.x - 3.0:
		if hash(Vector2i(int(mx + position.x), 7)) % 3 == 0:
			draw_rect(Rect2(mx, 0, 4, 2), Color("5f8a4e"))
			draw_rect(Rect2(mx + 1, -1, 2, 1), Color("7ab060"))
		mx += 7.0


func _draw_planks() -> void:
	var wood := Color("7a5636")
	draw_rect(Rect2(Vector2.ZERO, size), wood)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 1.5)), wood.lightened(0.3))
	draw_rect(Rect2(0, size.y - 1.5, size.x, 1.5), wood.darkened(0.4))
	var x := 14.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), wood.darkened(0.35), 1.0)
		x += 14.0
	# little supports at both ends
	draw_rect(Rect2(1, size.y, 3, 4), wood.darkened(0.3))
	draw_rect(Rect2(size.x - 4, size.y, 3, 4), wood.darkened(0.3))
