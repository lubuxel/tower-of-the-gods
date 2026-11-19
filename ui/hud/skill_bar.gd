class_name SkillBar
extends Control
## 4 skill slots (U I O P) with cooldown sweep. Bound to a SkillComponent.

const KEYS := ["U", "I", "O", "P"]
const SLOT := 24.0
const GAP := 5.0
const ART := "res://ui/hud/art/"
var _slot_tex: Texture2D = load(ART + "slot.png")
var _ult_tex: Texture2D = load(ART + "slot_ult.png")

var skills: SkillComponent


func _ready() -> void:
	custom_minimum_size = Vector2(KEYS.size() * (SLOT + GAP), SLOT + 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if skills == null or not is_instance_valid(skills):
		return
	var font := ThemeDB.fallback_font
	for i in KEYS.size():
		var r := Rect2(Vector2(i * (SLOT + GAP), 0), Vector2(SLOT, SLOT))
		draw_texture(_ult_tex if i == SkillComponent.ULTIMATE_SLOT else _slot_tex, r.position)
		var s := skills.slots[i]
		if s:
			var ready := skills.can_cast(i)
			var icon := ItemUI.art_icon("skills", s.id)
			if icon:
				draw_texture_rect(icon, r.grow(-3), false, Color(1, 1, 1, 1.0 if ready else 0.45))
			else:
				draw_rect(r.grow(-4), Color(s.color, 1.0 if ready else 0.45))
			draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(SLOT - 8, 2)), Color(1, 1, 1, 0.25 if ready else 0.1))
			var ratio := skills.get_cooldown_ratio(i)
			if ratio > 0.0:
				draw_rect(Rect2(r.position, Vector2(SLOT, SLOT * ratio)), Color(0, 0, 0, 0.6))
				draw_string(font, r.position + Vector2(0, 15), str(ceili(skills.get_cooldown(i))), HORIZONTAL_ALIGNMENT_CENTER, SLOT, 9, Color.WHITE)
		if skills.is_sealed(i):
			draw_line(r.position, r.end, Color("ff5a5a"), 2)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color("ff5a5a"), 2)
		draw_string_outline(font, r.position + Vector2(0, SLOT + 9), KEYS[i], HORIZONTAL_ALIGNMENT_CENTER, SLOT, 8, 3, Color(0.04, 0.02, 0.08))
		draw_string(font, r.position + Vector2(0, SLOT + 9), KEYS[i], HORIZONTAL_ALIGNMENT_CENTER, SLOT, 8, Color("f2e6cf"))
