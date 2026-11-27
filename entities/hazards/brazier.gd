@tool
class_name Brazier
extends Node2D
## Warm fire on the climb. Within `radius` the player thaws: Chill and Frozen
## melt away, and the rising Frost Mist can't hurt them. Position = its base.

@export var radius: float = 54.0
## Seconds between melting one Chill stack.
@export var thaw_interval: float = 0.5

var _t := 0.0
var _thaw := 0.0


func _ready() -> void:
	add_to_group(&"brazier")


## True when `p` stands in the warmth of any brazier.
static func protects(p: Node2D) -> bool:
	for b in p.get_tree().get_nodes_in_group(&"brazier"):
		var br := b as Brazier
		if br and br.is_inside_tree() and br.global_position.distance_to(p.global_position) <= br.radius:
			return true
	return false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p and global_position.distance_to(p.global_position) <= radius:
		p.status_effects.remove(&"frozen")
		_thaw -= delta
		if _thaw <= 0.0 and p.status_effects.has_effect(&"chill"):
			_thaw = thaw_interval
			p.status_effects.remove(&"chill")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# warm glow
	for i in 5:
		draw_circle(Vector2(0, -10), radius * (0.35 + i * 0.16), Color(1.0, 0.6, 0.25, 0.035))
	# iron bowl on a stand
	draw_rect(Rect2(-2, -8, 4, 8), Color("3a2c2a"))
	draw_rect(Rect2(-8, -1, 16, 2), Color("3a2c2a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -12), Vector2(10, -12), Vector2(6, -7), Vector2(-6, -7)]), Color("5a4038"))
	# flames
	var flick := 0.85 + 0.15 * sin(_t * 11.0) + 0.08 * sin(_t * 23.0)
	for i in 3:
		var x := (i - 1) * 5.0
		var h := (12.0 + 4.0 * sin(_t * 9.0 + i * 2.1)) * flick
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -12), Vector2(x + 4, -12), Vector2(x + sin(_t * 7.0 + i) * 1.5, -12 - h)]), Color("ff9f40"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, -12), Vector2(x + 2, -12), Vector2(x, -12 - h * 0.55)]), Color("ffe08a"))
