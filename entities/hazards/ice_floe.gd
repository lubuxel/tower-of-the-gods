@tool
class_name IceFloe
extends MovingPlatform
## Floating ice on freezing water: drifts along `travel` like a moving
## platform and sinks while the player stands on it (fully under after
## `sink_time` s, per difficulty Easy .. Hell); floats back up when left.
## Small floes sink faster.

@export var sink_times: Array[float] = [4.0, 2.5, 1.8, 1.3]
## How far it goes down when fully sunk (below the water line).
@export var sink_depth: float = 18.0
## Over a painted lake: draw it faint (the painting shows the ice).
@export_range(0.0, 1.0) var opacity: float = 1.0
## Painted floe (a strip of floe frames, e.g. art/boss/frost_giant/s_floe.png):
## drawn stretched over the collision box instead of the plain blocks.
@export_file("*.png") var art_strip: String = ""
@export var art_frames: int = 15

var sink_time := 2.5
var _sink := 0.0  # 0 .. 1
var _t2 := 0.0


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		sink_time = sink_times[1]


func apply_difficulty(d: DifficultyData) -> void:
	super.apply_difficulty(d)
	if sink_times.size() > d.order:
		sink_time = sink_times[d.order]


func sink_ratio() -> float:
	return _sink


func _extra_offset(delta: float) -> Vector2:
	_t2 += delta
	var t := sink_time * clampf(size.x / 70.0, 0.6, 1.4)  # small floes go down faster
	if _player_on_me():
		_sink = minf(_sink + delta / maxf(t, 0.1), 1.0)
	else:
		_sink = maxf(_sink - delta / 1.5, 0.0)
	queue_redraw()
	return Vector2(0, _sink * sink_depth + sin(_t2 * 2.0 + _start.x) * 1.0)


func _player_on_me() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or not p.is_on_floor():
		return false
	for i in p.get_slide_collision_count():
		if p.get_slide_collision(i).get_collider() == self:
			return true
	return false


func _draw() -> void:
	modulate.a = opacity
	if art_strip != "":
		_draw_art()
		return
	var ice := Color("cfeeff").lerp(Color("6fa8d0"), _sink * 0.6)
	draw_rect(Rect2(Vector2(0, 2), Vector2(size.x, size.y)), Color("5f9cc8"))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y - 2)), ice)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), Color.WHITE)
	if _sink > 0.3:  # cracks and water seeping on top
		var n := int(_sink * 4.0)
		for i in n:
			var x := size.x * (0.2 + 0.2 * i)
			draw_line(Vector2(x, 0), Vector2(x + 3, size.y - 2), Color(0.35, 0.55, 0.75, 0.8), 1.0)
	if Engine.is_editor_hint():
		draw_line(size / 2.0, size / 2.0 + travel, Color(1, 1, 1, 0.4), 1.0)


func _draw_art() -> void:
	var s := FrameStrip.load_strip(art_strip, art_frames)
	# the floe's top face sits ~40% down its cell; its width ~62% of the cell
	var k := size.x * 1.2 / (s.size.x * 0.62)
	var i := int(absf(_start.x) / 37.0 + _t2 * 3.0) % art_frames
	var tint := Color.WHITE.lerp(Color(0.55, 0.75, 0.95), _sink * 0.7)
	s.draw(self, i, Vector2(size.x * 0.5, -1), k, false, Vector2(0.5, 0.4), tint)
