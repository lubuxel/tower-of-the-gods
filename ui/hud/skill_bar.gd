class_name SkillBar
extends Control
## 4 skill slots (U I O P) with cooldown sweep. Bound to a SkillComponent.

const KEYS := ["U", "I", "O", "P"]
const SLOT := 22.0
const GAP := 4.0

var skills: SkillComponent


func _ready() -> void:
	custom_minimum_size = Vector2(KEYS.size() * (SLOT + GAP), SLOT + 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if skills == null or not is_instance_valid(skills):
		return
	var font := ThemeDB.fallback_font
	for i in KEYS.size():
		var r := Rect2(Vector2(i * (SLOT + GAP), 0), Vector2(SLOT, SLOT))
		draw_rect(r, Color(0, 0, 0, 0.6))
		var s := skills.slots[i]
		var border := Color("ffd36b") if i == SkillComponent.ULTIMATE_SLOT else Color(1, 1, 1, 0.35)
		if s:
			var ready := skills.can_cast(i)
			draw_rect(r.grow(-3), Color(s.color, 1.0 if ready else 0.45))
			var ratio := skills.get_cooldown_ratio(i)
			if ratio > 0.0:
				draw_rect(Rect2(r.position, Vector2(SLOT, SLOT * ratio)), Color(0, 0, 0, 0.6))
				draw_string(font, r.position + Vector2(0, 15), str(ceili(skills.get_cooldown(i))), HORIZONTAL_ALIGNMENT_CENTER, SLOT, 9, Color.WHITE)
		if skills.is_sealed(i):
			draw_line(r.position, r.end, Color("ff5a5a"), 2)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color("ff5a5a"), 2)
		draw_rect(r, border, false, 1.0)
		draw_string(font, r.position + Vector2(0, SLOT + 9), KEYS[i], HORIZONTAL_ALIGNMENT_CENTER, SLOT, 8, Color(1, 1, 1, 0.7))
