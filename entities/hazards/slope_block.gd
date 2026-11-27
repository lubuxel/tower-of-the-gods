@tool
class_name SlopeBlock
extends StaticBody2D
## Solid ramp: from (0, 0) down (or up) to (`length`, `drop`), filled down to
## `depth` below its low end. Position = the top-left start of the slope.

@export var length: float = 600.0:
	set(v):
		length = v
		_rebuild()
@export var drop: float = 160.0:
	set(v):
		drop = v
		_rebuild()
@export var depth: float = 60.0:
	set(v):
		depth = v
		_rebuild()

var _poly: CollisionPolygon2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()


func _points() -> PackedVector2Array:
	var bottom := maxf(0.0, drop) + depth
	return PackedVector2Array([Vector2(0, 0), Vector2(length, drop), Vector2(length, bottom), Vector2(0, bottom)])


## Surface y (local) at local x.
func surface_y(x: float) -> float:
	return drop * clampf(x / maxf(length, 1.0), 0.0, 1.0)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _poly == null:
		_poly = CollisionPolygon2D.new()
		add_child(_poly)
	_poly.polygon = _points()
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(_points(), Color("4d5f86"))
	# packed snow + ice crust along the slope
	var n := int(length / 8.0)
	for i in n:
		var x := i * 8.0
		var y := surface_y(x)
		draw_rect(Rect2(x, y - 1, 8, 4), Color("dff4ff") if i % 5 else Color("b8dcf5"))
		if i % 7 == 0:
			draw_line(Vector2(x, y + 6), Vector2(x + 20, surface_y(x + 20) + 6), Color(1, 1, 1, 0.25), 1.0)
