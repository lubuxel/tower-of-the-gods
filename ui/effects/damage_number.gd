class_name DamageNumber
extends Label
## Floating damage text. Usage: DamageNumber.spawn(parent, world_pos, amount, crit)


static func spawn(parent: Node, at: Vector2, amount: float, is_crit: bool = false, color: Color = Color.WHITE) -> void:
	if parent == null or amount <= 0.0:
		return
	var label := DamageNumber.new()
	label.text = str(roundi(amount)) + ("!" if is_crit else "")
	label.add_theme_font_size_override(&"font_size", 12 if is_crit else 9)
	label.add_theme_color_override(&"font_color", Color("ffd36b") if is_crit else color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 3)
	label.z_index = 100
	var pos := at + Vector2(randf_range(-6, 6) - 8, 0)
	label.position = (parent as Node2D).to_local(pos) if parent is Node2D else pos
	parent.add_child(label)


func _ready() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - 18.0, 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tween.chain().tween_callback(queue_free)
