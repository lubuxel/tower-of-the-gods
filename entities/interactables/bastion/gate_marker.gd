class_name GateMarker
extends Node2D
## Banner over a bastion gate: glows red and the horn sounds when the next
## wave is coming through it (WaveObjective.wave_incoming).

@export var side: WaveEntry.SpawnSide = WaveEntry.SpawnSide.LEFT
@export var waves: NodePath

var _warn := 0.0
var _t := 0.0


func _ready() -> void:
	var w := get_node_or_null(waves) as WaveObjective
	if w:
		w.wave_incoming.connect(_on_incoming)


func _on_incoming(_i: int, sides: Array) -> void:
	if side in sides:
		_warn = 3.0
		AudioManager.play_sfx(&"warn", -4.0)


func is_warning() -> bool:
	return _warn > 0.0


func _process(delta: float) -> void:
	_t += delta
	_warn = maxf(_warn - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-14, -4, 28, 4), Color("4a5672"))
	var on := _warn > 0.0 and int(_t * 6.0) % 2 == 0
	var c := Color("ff4a3a") if on else Color("3a4866")
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(10, 18), Vector2(0, 13), Vector2(-10, 18)]), c)
	if on:
		draw_circle(Vector2(0, 8), 26.0, Color(1.0, 0.3, 0.2, 0.15))
