class_name HitSpark
extends Node2D
## Short burst of lines where a hit lands (bigger and golden on crits).

const LIFE := 0.18

var crit := false
var _t := 0.0
var _angles: Array[float] = []


static func spawn(parent: Node, at: Vector2, is_crit: bool = false) -> void:
	if parent == null:
		return
	var s := HitSpark.new()
	s.crit = is_crit
	s.position = at
	s.z_index = 20
	parent.add_child(s)


func _ready() -> void:
	for i in (8 if crit else 5):
		_angles.append(randf() * TAU)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var col := Color("ffd36b") if crit else Color.WHITE
	col.a = 1.0 - k
	var r0 := 3.0 + 10.0 * k
	var r1 := r0 + (9.0 if crit else 6.0) * (1.0 - k)
	for a in _angles:
		var d := Vector2.from_angle(a)
		draw_line(d * r0, d * r1, col, 2.0 if crit else 1.5)
	if k < 0.4:
		draw_circle(Vector2.ZERO, (6.0 if crit else 4.0) * (1.0 - k / 0.4), Color(col, 0.8))
