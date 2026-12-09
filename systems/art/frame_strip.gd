class_name FrameStrip
extends RefCounted
## A horizontal strip of equal square-ish frames (art/boss/...): draw any
## frame anywhere, scaled and mirrored. Cached per path.

static var _cache: Dictionary = {}

var texture: Texture2D
var count := 1
var size := Vector2.ONE


static func load_strip(path: String, frames: int) -> FrameStrip:
	var key := path + "#" + str(frames)
	if _cache.has(key):
		return _cache[key]
	var s := FrameStrip.new()
	s.texture = SpriteAnimator.load_texture(path)
	s.count = frames
	if s.texture:
		s.size = Vector2(s.texture.get_width() / float(frames), s.texture.get_height())
	_cache[key] = s
	return s


## Draws frame `i` on `ci` so that the frame's point `anchor` (0..1 of the
## frame, e.g. (0.5, 1) = bottom centre) lands on `at`.
func draw(ci: CanvasItem, i: int, at: Vector2, scale: float, flip: bool = false, anchor := Vector2(0.5, 1.0), modulate := Color.WHITE) -> void:
	if texture == null:
		return
	i = clampi(i, 0, count - 1)
	var src := Rect2(Vector2(i * size.x, 0), size)
	var dst_size := size * scale
	ci.draw_set_transform(at, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	ci.draw_texture_rect_region(texture, Rect2(-dst_size * anchor, dst_size), src, modulate)
	ci.draw_set_transform(Vector2.ZERO)
