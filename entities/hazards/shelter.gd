@tool
class_name Shelter
extends Node2D
## Cover from the blizzard (under a rock roof, behind an ice wall): inside
## `size` the storm can't chill or push the player. Position = top-left.

@export var size: Vector2 = Vector2(80, 60):
	set(v):
		size = v
		queue_redraw()

var _t := 0.0


func _ready() -> void:
	add_to_group(&"shelter")


## True when `p` is sheltered by any shelter.
static func covers(p: Node2D) -> bool:
	for s in p.get_tree().get_nodes_in_group(&"shelter"):
		var sh := s as Shelter
		if sh and sh.is_inside_tree() and Rect2(sh.global_position, sh.size).has_point(p.global_position + Vector2(0, -8)):
			return true
	return false


func _process(delta: float) -> void:
	_t += delta
	if not Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	# a soft warm mark on the ground so you can spot cover in the storm
	var a := 0.18 + 0.06 * sin(_t * 2.0)
	draw_rect(Rect2(4, size.y - 3, size.x - 8, 3), Color(1.0, 0.75, 0.4, a * 2.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.8, 0.5, a * 0.35))
