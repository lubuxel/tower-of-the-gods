class_name HudBar
extends Control
## Framed resource bar (art: ui/hud/art/bar_frame.png + fill_<kind>.png).
## Keeps ProgressBar-like `value` / `max_value` and a child Label "Text".

const ART := "res://ui/hud/art/"

var max_value: float = 100.0:
	set(v):
		max_value = v
		queue_redraw()
var value: float = 100.0:
	set(v):
		value = v
		queue_redraw()
var _frame: StyleBoxTexture
var _fill: Texture2D


func setup(kind: String, size_px: Vector2) -> HudBar:
	custom_minimum_size = size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame = StyleBoxTexture.new()
	_frame.texture = load(ART + "bar_frame.png")
	_frame.texture_margin_left = 3
	_frame.texture_margin_right = 8
	_frame.texture_margin_top = 4
	_frame.texture_margin_bottom = 4
	_fill = load(ART + "fill_%s.png" % kind)
	var text := Label.new()
	text.name = "Text"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override(&"font_size", 7)
	text.add_theme_color_override(&"font_outline_color", Color(0.05, 0.02, 0.08))
	text.add_theme_constant_override(&"outline_size", 3)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(text)
	return self


func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	var inner := Rect2(Vector2(3, 3), Vector2(size.x - 10, size.y - 6))
	var ratio := clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
	if ratio > 0.0:
		draw_texture_rect(_fill, Rect2(inner.position, Vector2(maxf(inner.size.x * ratio, 1.0), inner.size.y)), false)
