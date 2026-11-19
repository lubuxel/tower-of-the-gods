@tool
class_name Campfire
extends Interactable
## Rest point at the start of every floor. The floor opens the campfire menu
## when the player interacts.

var _t := 0.0


func _ready() -> void:
	super._ready()
	prompt_key = "PROMPT_CAMPFIRE"
	if get_child_count() == 0:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(36, 30)
		shape.shape = rect
		shape.position = Vector2(0, -15)
		add_child(shape)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tex := SpriteAnimator.prop("campfire") if not Engine.is_editor_hint() else null
	if tex:
		var flick := 0.9 + 0.1 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)
		draw_circle(Vector2(0, -12), 30 * flick, Color(1, 0.6, 0.2, 0.08))
		draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height()), Color(flick, flick, flick))
		return
	draw_rect(Rect2(-12, -4, 24, 4), Color("5a3a22"))
	draw_line(Vector2(-10, -1), Vector2(10, -5), Color("7a4e2c"), 3)
	draw_line(Vector2(-10, -5), Vector2(10, -1), Color("7a4e2c"), 3)
	for i in 3:
		var h := 10.0 + 4.0 * sin(_t * 9.0 + i * 2.1)
		var x := (i - 1) * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -4), Vector2(x + 4, -4), Vector2(x + sin(_t * 7 + i), -4 - h)]), Color("ff9f40") if i != 1 else Color("ffd36b"))
	draw_circle(Vector2(0, -8), 26, Color(1, 0.6, 0.2, 0.07))
