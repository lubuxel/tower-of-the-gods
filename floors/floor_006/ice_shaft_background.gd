@tool
class_name IceShaftBackground
extends Node2D
## Frozen tower wall behind the climb (placeholder art, drawn once): dark
## blue bricks with frost, frozen windows with moonlight, hanging chains.

@export var area: Rect2 = Rect2(-200, -1700, 1300, 2300):
	set(v):
		area = v
		queue_redraw()

const BRICK := Color("26304f")
const MORTAR := Color("161d33")
const FROST := Color("9fc8e8")


func _ready() -> void:
	z_index = -20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(area, MORTAR)
	var bw := 32.0
	var bh := 16.0
	var y := area.position.y
	var row := 0
	while y < area.end.y:
		var x := area.position.x - (bw / 2.0 if row % 2 else 0.0)
		while x < area.end.x:
			var h := hash(Vector2i(int(x), int(y))) % 100
			var c := BRICK.lightened((h % 12) / 100.0) if h % 2 else BRICK.darkened((h % 10) / 100.0)
			draw_rect(Rect2(x + 1, y + 1, bw - 2, bh - 2), c)
			draw_rect(Rect2(x + 1, y + 1, bw - 2, 2), c.lightened(0.08))
			if h < 9:  # frost on a brick
				draw_rect(Rect2(x + 3, y + 2, 8 + h, 2), Color(FROST, 0.5))
			x += bw
		y += bh
		row += 1
	# frozen windows with moonlight
	var wy := area.position.y + 140.0
	var i := 0
	while wy < area.end.y - 200.0:
		var wx := 330.0 if i % 2 == 0 else 690.0
		_window(Vector2(wx, wy))
		wy += 380.0
		i += 1
	# chains hanging down the shaft
	for cx in [300.0, 820.0]:
		var cy := area.position.y
		while cy < area.end.y:
			draw_rect(Rect2(cx, cy, 3, 6), Color("3a4560"))
			draw_rect(Rect2(cx + 1, cy + 6, 1, 4), Color("2a3248"))
			cy += 10.0


func _window(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-26, -4), Vector2(52, 92)), MORTAR.darkened(0.3))
	draw_rect(Rect2(p + Vector2(-22, 0), Vector2(44, 84)), Color("101a36"))
	draw_circle(p + Vector2(-22, 0) + Vector2(22, 0), 22.0, Color("101a36"))
	draw_circle(p + Vector2(8, 22), 7.0, Color("dfe8ff"))
	draw_circle(p + Vector2(11, 20), 6.0, Color("101a36"))
	for s in 8:
		var sp := p + Vector2(-18 + (s * 13) % 36, 8 + (s * 29) % 70)
		draw_rect(Rect2(sp, Vector2(1, 1)), Color(1, 1, 1, 0.7))
	draw_rect(Rect2(p + Vector2(-1, -20), Vector2(2, 104)), MORTAR.darkened(0.3))
	draw_rect(Rect2(p + Vector2(-22, 40), Vector2(44, 2)), MORTAR.darkened(0.3))
	# snow on the sill
	draw_rect(Rect2(p + Vector2(-28, 86), Vector2(56, 4)), Color("dff0ff"))
