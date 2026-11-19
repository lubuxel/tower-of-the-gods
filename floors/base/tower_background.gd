@tool
class_name TowerBackground
extends Node2D
## Castle hall wall behind the floors: a pixel-art tile (tools/gen_ingame_art.py
## -> floors/base/art/hall.png, 320x180 shown 2x) plus animated torch flames
## on the pillars. Put it under a Parallax2D with repeat_size.x = WIDTH.

const WIDTH := 640
const TILE := preload("res://floors/base/art/hall.png")
## Torch flame positions (640-pixel space, matching the tile's pillars).
const TORCHES := [Vector2(0, 178), Vector2(320, 178)]
## The tile's floor line (art y 162) sits on the game's ground (y 320).
const OFFSET_Y := -4.0

@export var torch_color: Color = Color("ff9f40")

var _t := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(TILE, Rect2(0, OFFSET_Y, WIDTH, 360), false)
	draw_rect(Rect2(0, OFFSET_Y - 400, WIDTH, 400), Color("1a1128"))
	draw_rect(Rect2(0, OFFSET_Y + 360, WIDTH, 120), Color("1e142e"))
	for p: Vector2 in TORCHES:
		var flick := 0.85 + 0.15 * sin(_t * 11.0 + p.x) + 0.08 * sin(_t * 23.0 + p.x * 0.3)
		for i in 5:
			draw_circle(p + Vector2(0, -6), (6.0 + i * 6.0) * flick, Color(torch_color, 0.045))
		var top := p + Vector2(sin(_t * 9.0 + p.x) * 1.5, -16 * flick)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(5, 0), top]), torch_color)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(3, 0), p + Vector2(0, -9 * flick)]), Color("ffe08a"))
		draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 4)), Color("5a3a22"))
