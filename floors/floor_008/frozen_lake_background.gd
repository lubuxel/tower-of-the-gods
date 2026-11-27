@tool
class_name FrozenLakeBackground
extends Node2D
## Night over a frozen lake (placeholder art, drawn once): sky gradient,
## stars, moon, two rows of snowy mountains, falling snow drawn live.

@export var area: Rect2 = Rect2(-200, -200, 5400, 700)

var _t := 0.0


func _ready() -> void:
	z_index = -20


func _process(delta: float) -> void:
	_t += delta
	if not Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	# sky bands
	var bands := [Color("0b1328"), Color("111d3a"), Color("18284a"), Color("1f3358")]
	var h := area.size.y / bands.size()
	for i in bands.size():
		draw_rect(Rect2(area.position.x, area.position.y + i * h, area.size.x, h + 1), bands[i])
	for i in 160:
		var p := Vector2(area.position.x + fposmod(i * 197.0, area.size.x), area.position.y + fposmod(i * 61.0, 260.0))
		draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.4 + 0.3 * float(i % 3) / 2.0))
	draw_circle(Vector2(900, -90), 22.0, Color("e8eeff"))
	draw_circle(Vector2(892, -96), 20.0, Color("0b1328"))
	_mountains(150.0, 0.0011, 90.0, Color("27395e"), Color("c8dcf0"))
	_mountains(230.0, 0.0023, 60.0, Color("31466e"), Color("e0ecf8"))
	# falling snow
	for i in 120:
		var x := area.position.x + fposmod(i * 89.0 + _t * (8.0 + i % 4 * 3.0), area.size.x)
		var y := area.position.y + fposmod(i * 47.0 + _t * (22.0 + i % 5 * 6.0), area.size.y)
		draw_rect(Rect2(x, y, 1.5, 1.5), Color(1, 1, 1, 0.55))


func _mountains(base: float, freq: float, amp: float, rock: Color, snow: Color) -> void:
	var pts := PackedVector2Array()
	var x := area.position.x
	while x <= area.end.x:
		var y := base - absf(sin(x * freq * 3.1) * amp) - absf(sin(x * freq * 7.3)) * amp * 0.35
		pts.append(Vector2(x, y))
		x += 24.0
	var poly := pts.duplicate()
	poly.append(Vector2(area.end.x, area.end.y))
	poly.append(Vector2(area.position.x, area.end.y))
	draw_colored_polygon(poly, rock)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if a.y < base - amp * 0.55:
			draw_line(a, b, snow, 3.0)
