@tool
class_name SlideZone
extends Node2D
## Downhill ice run: inside `size` the player is carried at `speeds`
## (per difficulty, Easy .. Hell) in `direction` - jump and crouch only.
## Position = top-left.

@export var size: Vector2 = Vector2(700, 300):
	set(v):
		size = v
		queue_redraw()
@export_range(-1, 1, 2) var direction: int = 1
@export var speeds: Array[float] = [150.0, 190.0, 220.0, 250.0]

var speed := 190.0
var _t := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"scales_with_difficulty")


func apply_difficulty(d: DifficultyData) -> void:
	if speeds.size() > d.order:
		speed = speeds[d.order]


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p and not p.health.is_dead and Rect2(global_position, size).has_point(p.global_position):
		p.push_slide(direction * speed)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.9, 1.0, 0.12))
