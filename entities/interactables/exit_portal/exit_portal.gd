@tool
class_name ExitPortal
extends Area2D
## Glowing doorway used by ReachExitObjective. Detects the player body.
## Can stay sealed (ice bars) while anything in `lock_group` lives, from
## difficulty `lock_min_difficulty` up (e.g. a guardian on Hard / Hell).

signal opened

@export var size: Vector2 = Vector2(24, 44):
	set(v):
		size = v
		_rebuild()
@export var lock_group: StringName = &""
@export_range(0, 4) var lock_min_difficulty: int = 4

var _was_open := true

var _t := 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y / 2.0)


func _process(delta: float) -> void:
	_t += delta
	var o := is_open()
	if o and not _was_open:
		opened.emit()
	_was_open = o
	queue_redraw()


## False while sealed by a living guardian.
func is_open() -> bool:
	if Engine.is_editor_hint() or lock_group == &"":
		return true
	var d := GameState.difficulty
	if (d.order if d else 1) < lock_min_difficulty:
		return true
	for n in get_tree().get_nodes_in_group(lock_group):
		var hp := Components.find(n, HealthComponent) as HealthComponent
		if hp and not hp.is_dead and owner and owner.is_ancestor_of(n):
			return false
	return true


func _draw() -> void:
	_draw_portal()
	if not is_open():  # ice bars across the doorway
		for i in 4:
			var x := -size.x / 2.0 + 3 + i * (size.x - 6) / 3.0
			draw_rect(Rect2(x - 1.5, -size.y - 4, 3, size.y + 4), Color("bfe6ff"))
		draw_rect(Rect2(-size.x / 2.0 - 2, -size.y * 0.55, size.x + 4, 3), Color("8fc4e8"))


func _draw_portal() -> void:
	var tex := SpriteAnimator.prop("exit_portal") if not Engine.is_editor_hint() else null
	if tex:
		var pulse := 0.85 + 0.15 * sin(_t * 3.0)
		draw_circle(Vector2(0, -tex.get_height() * 0.45), tex.get_width() * 0.7, Color(0.7, 0.4, 1.0, 0.1 * pulse))
		draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height()), Color(pulse, pulse, 1.0))
		return
	var r := Rect2(Vector2(-size.x / 2.0, -size.y), size)
	draw_rect(r.grow(3), Color("8f7cb8"))
	draw_rect(r, Color(0.45, 0.85, 1.0, 0.35 + 0.15 * sin(_t * 3.0)))
	for i in 4:
		var y := fmod(_t * 20.0 + i * 11.0, size.y)
		draw_line(Vector2(-size.x / 2.0 + 3, -y), Vector2(size.x / 2.0 - 3, -y), Color(1, 1, 1, 0.25), 1)
