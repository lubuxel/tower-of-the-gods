class_name FxSprite
extends Node2D
## Plays a FrameStrip once (or looped) and frees itself: impact rings,
## breaths, floor breaking... Make with FxSprite.play(...).

var strip: FrameStrip
var fps := 10.0
var loop := false
var lifetime := 0.0  # > 0: lives this long (looping), then fades
var scale_px := 1.0
var flip := false
var anchor := Vector2(0.5, 1.0)
var tint := Color.WHITE
var _t := 0.0


static func play(parent: Node, path: String, frames: int, at: Vector2, p_scale: float, p_fps: float = 10.0, p_flip: bool = false, p_anchor := Vector2(0.5, 1.0)) -> FxSprite:
	var f := FxSprite.new()
	f.strip = FrameStrip.load_strip(path, frames)
	f.scale_px = p_scale
	f.fps = p_fps
	f.flip = p_flip
	f.anchor = p_anchor
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	f.z_index = 20
	parent.add_child(f)
	f.global_position = at
	return f


func _process(delta: float) -> void:
	_t += delta
	var done := (_t * fps >= strip.count) if (not loop and lifetime <= 0.0) else (lifetime > 0.0 and _t >= lifetime)
	if done:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var i := int(_t * fps)
	if loop or lifetime > 0.0:
		i = mini(i, strip.count - 1) if not loop else i % strip.count
	var c := tint
	if lifetime > 0.0:
		c.a *= clampf((lifetime - _t) / 0.3, 0.0, 1.0)
	strip.draw(self, i, Vector2.ZERO, scale_px, flip, anchor, c)
