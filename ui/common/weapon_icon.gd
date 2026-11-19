class_name WeaponIcon
## Placeholder weapon pictures drawn with lines (used by racks and menus).
## `canvas` is any CanvasItem currently inside its _draw().

const BLADE := Color("e8e8f0")
const WOOD := Color("a0703c")
const METAL := Color("9aa0b0")
const SHIELD := Color("c08a3e")
const MAGIC := Color("6aa8ff")


static func draw(canvas: CanvasItem, type: WeaponData.WeaponType, at: Vector2, s: float = 1.0) -> void:
	var T := WeaponData.WeaponType
	match type:
		T.LONGSWORD:
			canvas.draw_line(at + Vector2(0, 8) * s, at + Vector2(0, -10) * s, BLADE, 2 * s)
			canvas.draw_line(at + Vector2(-3, 4) * s, at + Vector2(3, 4) * s, WOOD, 2 * s)
		T.SWORD_SHIELD:
			canvas.draw_line(at + Vector2(3, 8) * s, at + Vector2(3, -7) * s, BLADE, 2 * s)
			canvas.draw_rect(Rect2(at + Vector2(-7, -5) * s, Vector2(6, 10) * s), SHIELD)
		T.SPEAR:
			canvas.draw_line(at + Vector2(0, 10) * s, at + Vector2(0, -10) * s, WOOD, 1.5 * s)
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-2, -9) * s, at + Vector2(2, -9) * s, at + Vector2(0, -14) * s]), METAL)
		T.HAMMER:
			canvas.draw_line(at + Vector2(0, 10) * s, at + Vector2(0, -6) * s, WOOD, 2 * s)
			canvas.draw_rect(Rect2(at + Vector2(-6, -11) * s, Vector2(12, 6) * s), METAL)
		T.BOW:
			canvas.draw_arc(at, 9 * s, -PI * 0.4, PI * 0.4, 10, WOOD, 2 * s)
			canvas.draw_line(at + Vector2(cos(-PI * 0.4), sin(-PI * 0.4)) * 9 * s, at + Vector2(cos(PI * 0.4), sin(PI * 0.4)) * 9 * s, BLADE, 1)
		T.STAFF:
			canvas.draw_line(at + Vector2(0, 10) * s, at + Vector2(0, -8) * s, WOOD, 2 * s)
			canvas.draw_circle(at + Vector2(0, -10) * s, 3 * s, MAGIC)
		T.GREAT_SHIELD:
			canvas.draw_rect(Rect2(at + Vector2(-6, -10) * s, Vector2(12, 18) * s), SHIELD)
			canvas.draw_rect(Rect2(at + Vector2(-1, -10) * s, Vector2(2, 18) * s), METAL)
		T.GAUNTLET:
			canvas.draw_rect(Rect2(at + Vector2(-5, -4) * s, Vector2(10, 8) * s), METAL)
			canvas.draw_rect(Rect2(at + Vector2(-5, -6) * s, Vector2(10, 2) * s), BLADE)
