extends Node2D
## Placeholder graphics for the training dummy.

const BODY := Color("a0703c")
const WARN := Color("ffd36b")
const DANGER := Color("ff4a4a")
const STUN := Color("b38cff")

@onready var dummy: TrainingDummy = owner


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if dummy.phase == TrainingDummy.Phase.DEAD:
		draw_rect(Rect2(-8, -6, 16, 6), Color(BODY, 0.5))
		return
	var f := float(dummy.facing)
	draw_rect(Rect2(-7, -26, 14, 26), BODY)
	draw_rect(Rect2(-7, -26, 14, 3), BODY.darkened(0.3))
	draw_rect(Rect2(f * 2.0 - 1.0, -22, 3, 3), Color.BLACK)
	draw_rect(Rect2(-1, -2, 2, 2), Color.BLACK)

	# HP bar
	var ratio := dummy.health.get_ratio()
	draw_rect(Rect2(-12, -34, 24, 3), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-12, -34, 24 * ratio, 3), Color("e04848") if ratio >= 0.5 else Color("ff9f40"))
	draw_line(Vector2(0, -35), Vector2(0, -30), Color(1, 1, 1, 0.5))  # 50% mark (parry execute)

	var color := DANGER if dummy.current_unparryable else WARN
	match dummy.phase:
		TrainingDummy.Phase.WINDUP:
			draw_string(font, Vector2(-3, -38), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
			draw_line(Vector2(f * 7, -14), Vector2(f * 4, -24), color, 2.0)
		TrainingDummy.Phase.STRIKE:
			var shape: CollisionShape2D = dummy.hitbox.get_node("Shape")
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			draw_rect(Rect2(shape.position * Vector2(f, 1) - size / 2.0, size), Color(color, 0.5))
	if dummy.status_effects.is_stunned():
		draw_string(font, Vector2(-8, -38), "***", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, STUN)
