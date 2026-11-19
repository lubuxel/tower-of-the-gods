@tool
class_name TowerBackground
extends Node2D
## Far wall of the tower, drawn in code (placeholder art): brick wall,
## arched windows with moonlight, pillars with flickering torches.
## Put it under a Parallax2D (repeat_size.x = WIDTH) for depth.

const WIDTH := 640
const HEIGHT := 400
const BRICK_H := 12
const BRICK_W := 28

@export var wall_color: Color = Color("241f38")
@export var torch_color: Color = Color("ff9f40")

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _hash(x: int, y: int) -> float:
	return float(hash(Vector2i(x, y)) % 1000) / 1000.0


func _draw() -> void:
	# wall: bricks with slight colour variation
	draw_rect(Rect2(0, -40, WIDTH, HEIGHT), wall_color.darkened(0.25))
	var rows := HEIGHT / BRICK_H
	for r in rows:
		var y := -40 + r * BRICK_H
		var off := (BRICK_W / 2) if r % 2 else 0
		var x := -off
		while x < WIDTH:
			var v := _hash(x, r) * 0.12 - 0.06
			var c := wall_color.lightened(v) if v > 0 else wall_color.darkened(-v)
			draw_rect(Rect2(x + 1, y + 1, BRICK_W - 2, BRICK_H - 2), c)
			x += BRICK_W
	# darker towards the top
	for i in 8:
		draw_rect(Rect2(0, -40 + i * 12, WIDTH, 12), Color(0, 0, 0, 0.32 - i * 0.04))
	# two arched windows with the night sky
	for wx: int in [170, 490]:
		var rect := Rect2(wx - 22, 70, 44, 90)
		draw_rect(rect, Color("101a38"))
		draw_circle(Vector2(wx, 70), 22, Color("101a38"))
		for s in 6:
			var sx := wx - 18 + int(_hash(wx, s) * 36)
			var sy := 56 + int(_hash(s, wx) * 90)
			var tw := 0.5 + 0.5 * sin(_t * 2.0 + s * 1.7)
			draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 0.9, 0.4 + 0.5 * tw))
		draw_circle(Vector2(wx + 8, 84), 6, Color("e8e6d0"))
		draw_circle(Vector2(wx + 10, 82), 5, Color("101a38"))
		# moonlight falling on the wall
		draw_colored_polygon(PackedVector2Array([Vector2(wx - 22, 160), Vector2(wx + 22, 160), Vector2(wx + 50, 330), Vector2(wx - 6, 330)]), Color(0.6, 0.7, 1.0, 0.05))
		draw_rect(Rect2(wx - 26, 158, 52, 5), wall_color.lightened(0.15))
	# pillars + torches
	for px: int in [10, 330]:
		draw_rect(Rect2(px - 10, -40, 20, HEIGHT), wall_color.lightened(0.08))
		draw_rect(Rect2(px - 10, -40, 3, HEIGHT), wall_color.lightened(0.18))
		draw_rect(Rect2(px + 7, -40, 3, HEIGHT), wall_color.darkened(0.3))
		var ty := 190.0
		draw_rect(Rect2(px - 3, ty, 6, 10), Color("5a3a22"))
		var flick := 0.8 + 0.2 * sin(_t * 11.0 + px) + 0.1 * sin(_t * 23.0 + px * 0.3)
		draw_circle(Vector2(px, ty - 10), 34 * flick, Color(torch_color, 0.07))
		draw_circle(Vector2(px, ty - 10), 16 * flick, Color(torch_color, 0.12))
		draw_colored_polygon(PackedVector2Array([Vector2(px - 4, ty), Vector2(px + 4, ty), Vector2(px + sin(_t * 9.0 + px) * 1.5, ty - 10 * flick)]), torch_color)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 2, ty), Vector2(px + 2, ty), Vector2(px, ty - 6 * flick)]), Color("ffd36b"))
