@tool
class_name TerrainBlock
extends StaticBody2D
## Placeholder solid block: set `size` in the inspector and it builds its own
## collision + drawing. Position = top-left corner. Swap for a TileMap later.

@export var size: Vector2 = Vector2(64, 16):
	set(v):
		size = v
		_rebuild()
@export var color: Color = Color("54406e"):
	set(v):
		color = v
		queue_redraw()
## Platform you can jump through from below.
@export var one_way: bool = false:
	set(v):
		one_way = v
		_rebuild()
## Slippery ice: the player slides on it (drawn as clear blue ice).
@export var icy: bool = false:
	set(v):
		icy = v
		queue_redraw()
## Frozen stone: snow on top instead of moss and grass.
@export var frosty: bool = false:
	set(v):
		frosty = v
		queue_redraw()
## Collision only (the floor's painted background shows the ground).
@export var invisible: bool = false:
	set(v):
		invisible = v
		queue_redraw()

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
	if invisible:
		if Engine.is_editor_hint():
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 1.0, 0.6, 0.3))
		return
	if icy:
		_draw_ice()
		return
	if one_way:
		_draw_planks()
		return
	# Stone bricks drawn with 2x2 "art pixels" to match the hall background.
	var base := color.darkened(0.35)
	draw_rect(Rect2(Vector2.ZERO, size), base)
	var bh := 12.0
	var bw := 24.0
	var r := 0
	var y := 0.0
	while y < size.y:
		var h := minf(bh, size.y - y)
		var x := -bw / 2.0 if r % 2 else 0.0
		while x < size.x:
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + bw, size.x)
			if x1 - x0 > 2.0:
				var v := float(hash(Vector2i(int(x + position.x), r)) % 100) / 100.0 * 0.14 - 0.07
				var c := color.lightened(v) if v > 0.0 else color.darkened(-v)
				c = c.darkened(minf(y / 50.0, 0.45))
				draw_rect(Rect2(x0 + 1, y + 1, x1 - x0 - 2, h - 2), c)
				if h > 6:
					draw_rect(Rect2(x0 + 1, y + 1, x1 - x0 - 2, 2), c.lightened(0.12))
			x += bw
		y += bh
		r += 1
	if frosty:
		_draw_snow_cap()
		return
	# lit top edge, moss and grass tufts (2px pixels)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), color.lightened(0.35))
	var mx := 0.0
	while mx < size.x:
		var hsh := hash(Vector2i(int(mx + position.x), 11)) % 100
		if hsh < 55:
			draw_rect(Rect2(mx, 0, 2, 2), Color("5c7a3a"))
		if hsh < 22:
			var tall := 2.0 + float(hsh % 3) * 2.0
			draw_rect(Rect2(mx, -tall, 2, tall), Color("9cb848") if hsh % 2 else Color("7a9a3e"))
			draw_rect(Rect2(mx + 2, -tall + 2, 2, tall - 2), Color("6a8a36"))
		if hsh > 94 and size.y > 20:  # vine hanging over the edge
			var vl := 6.0 + float(hsh % 4) * 3.0
			draw_rect(Rect2(mx, 2, 2, vl), Color("4e7a3a"))
			draw_rect(Rect2(mx + 2, vl - 2, 2, 2), Color("78a84e"))
		mx += 2.0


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


func _draw_snow_cap() -> void:
	draw_rect(Rect2(Vector2(0, -2), Vector2(size.x, 4)), Color("e8f4ff"))
	var x := 0.0
	while x < size.x:
		var hsh := hash(Vector2i(int(x + position.x), 7)) % 100
		if hsh < 30:
			draw_rect(Rect2(x, -4, 4, 2), Color("f4faff"))
		if hsh > 85 and size.y > 12:  # little icicle under the edge
			draw_colored_polygon(PackedVector2Array([Vector2(x, size.y), Vector2(x + 4, size.y), Vector2(x + 2, size.y + 5 + hsh % 4)]), Color("bfe6ff"))
		x += 4.0


func _draw_ice() -> void:
	var ice := Color("8fd0f0")
	draw_rect(Rect2(Vector2.ZERO, size), ice.darkened(0.25))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, minf(size.y, 3))), Color("dff4ff"))
	draw_rect(Rect2(0, size.y - 2, size.x, 2), ice.darkened(0.5))
	var x := 6.0
	while x < size.x - 6:  # shiny streaks
		var hsh := hash(Vector2i(int(x + position.x), 3)) % 100
		if hsh < 40 and size.y > 6:
			draw_line(Vector2(x, size.y * 0.6), Vector2(x + 6, size.y * 0.3), Color(1, 1, 1, 0.55), 1.0)
		x += 10.0
	x = 3.0
	while x < size.x - 3:  # icicles hanging under it
		var hsh := hash(Vector2i(int(x + position.x), 9)) % 100
		if hsh < 35:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2, size.y), Vector2(x + 2, size.y), Vector2(x, size.y + 4 + hsh % 6)]), Color("bfe6ff"))
		x += 7.0
